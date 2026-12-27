const ReflectionService = game:GetService("ReflectionService")

const fluid = require("@pkg/fluid")

const PropertyGrid = require("@components/PropertyGrid")
const useUndo = require("@hooks/useUndo")

--[=[
	@class useInstanceProperties
]=]

--[=[
	@interface Options
	@within useInstanceProperties
	.Filter ((name: string, category: string) -> boolean)?
	.UndoName string?

	`Filter` keeps the properties it returns `true` for. `UndoName` records the
	changes in the undo history of Studio under that name, one step for a whole
	drag. Without it the changes cannot be undone.
]=]
export type Options = {
	Filter: ((name: string, category: string) -> boolean)?,
	UndoName: string?,
}

type Entry = {
	Name: string,
	Info: PropertyGrid.PropertyInfo,
	Version: fluid.Source<number>,
}

const DEFAULT_CATEGORY = "Data"
const HIDDEN = { Parent = true, ClassName = true }
const RATIO_STEP = 0.05
const RATIOS = { "Transparency$", "^Reflectance$" }

local function isRatio(property: any): boolean
	if property.Type.EngineType == "NumberSequence" or property.Type.ScriptType ~= "number" then
		return false
	end

	for _, pattern in RATIOS do
		if string.find(property.Name, pattern) then
			return true
		end
	end

	return false
end

--[=[
	@within useInstanceProperties

	Describes the properties of a selection for `PropertyGrid`, with the names and
	the categories of Studio. With several instances, it lists the properties they
	all have, shows a dash where their values differ and changes all of them.

	@param instances () -> { Instance }
	@param options Options?
	@return () -> { PropertyGrid.PropertyInfo }
]=]
local function useInstanceProperties(instances: () -> { Instance }, options: Options?): () -> { PropertyGrid.PropertyInfo }
	local entries: { [string]: Entry } = {}
	local byClass: { [string]: { Entry } } = {}
	local record = useUndo(if options then options.UndoName else nil)
	local stale: { [Entry]: true } = {}

	local function bump(entry: Entry)
		entry.Version(fluid.untrack(entry.Version) + 1)
	end

	local function markStale(entry: Entry)
		if next(stale) == nil then
			task.defer(function()
				local entriesToRefresh = stale
				stale = {}

				for staleEntry in entriesToRefresh do
					bump(staleEntry)
				end
			end)
		end

		stale[entry] = true
	end

	local function read(instance: Instance, name: string): (boolean, any)
		return pcall(function()
			return (instance :: any)[name]
		end)
	end

	local function getEntry(property: any): Entry
		local name = property.Name
		local category = property.Display.Category or DEFAULT_CATEGORY
		local key = `{property.Owner}.{name}`

		if entries[key] then
			return entries[key]
		end

		local version = fluid.source(0)
		local writable = property.Permits.Write ~= nil
		local ratio = isRatio(property)
		local last: any = nil

		local function update(change: (value: any) -> any)
			record()

			for _, instance in fluid.untrack(instances) do
				local ok, message = pcall(function()
					(instance :: any)[name] = change((instance :: any)[name])
				end)

				if not ok then
					warn(message)
				end
			end

			version(fluid.untrack(version) + 1)
		end

		local entry: Entry = {
			Name = name,
			Version = version,
			Info = {
				Name = name,
				Category = category,
				ClassName = property.Type.InstanceType,
				Min = if ratio then 0 else nil,
				Max = if ratio then 1 else nil,
				Step = if ratio then RATIO_STEP else nil,
				Get = function()
					version()

					local instance = instances()[1]
					if not instance then
						return last
					end

					local ok, value = read(instance, name)
					if ok then
						last = value
					end

					return last
				end,
				IsMixed = function(pick)
					version()

					local list = instances()
					local first: any = nil

					for index, instance in list do
						local _, value = read(instance, name)
						local picked = if pick and value ~= nil then pick(value) else value

						if index == 1 then
							first = picked
						elseif picked ~= first then
							return true
						end
					end

					return false
				end,
				IsModified = function()
					version()

					for _, instance in instances() do
						local ok, modified = pcall(instance.IsPropertyModified, instance, name)
						if ok and modified then
							return true
						end
					end

					return false
				end,
				Reset = if writable then function()
						record()

						for _, instance in fluid.untrack(instances) do
							local ok, message = pcall(instance.ResetPropertyToDefault, instance, name)
							if not ok then
								warn(message)
							end
						end

						version(fluid.untrack(version) + 1)
					end
					else nil,
				Set = if writable then function(value: any)
						update(function()
							return value
						end)
					end
					else nil,
				Update = if writable then update else nil,
			},
		}

		entries[key] = entry

		return entry
	end

	local function getEntries(instance: Instance): { Entry }
		local className = instance.ClassName
		if byClass[className] then
			return byClass[className]
		end

		local list: { Entry } = {}
		for _, property: any in ReflectionService:GetPropertiesOfClass(className) do
			local display = property.Display or {}
			local category = display.Category or DEFAULT_CATEGORY

			if HIDDEN[property.Name] or display.DeprecationMessage or property.Permits.Read == nil then
				continue
			end

			if options and options.Filter and not options.Filter(property.Name, category) then
				continue
			end

			local readable = pcall(function()
				return (instance :: any)[property.Name]
			end)

			if readable then
				table.insert(list, getEntry(property))
			end
		end

		table.sort(
			list,
			function(first, second)
				local firstCategory = first.Info.Category :: string
				local secondCategory = second.Info.Category :: string

				return if firstCategory == secondCategory then first.Name < second.Name
					else firstCategory < secondCategory
			end
		)

		byClass[className] = list

		return list
	end

	local shared = fluid.derive(function()
		local list = instances()
		if #list == 0 then
			return {}
		end

		local common = getEntries(list[1])
		for index = 2, #list do
			local other = getEntries(list[index])
			if other == common then
				continue
			end

			local kept: { Entry } = {}
			for _, entry in common do
				if table.find(other, entry) then
					table.insert(kept, entry)
				end
			end

			common = kept
		end

		return common
	end)

	fluid.effect(function()
		local byName: { [string]: Entry } = {}
		for _, entry in shared() do
			byName[entry.Name] = entry
		end

		for index, instance in instances() do
			if index > 1 and not instance:IsA("ValueBase") then
				fluid.cleanup(
					instance.Changed:Connect(function(name)
						local entry = byName[name]
						if entry then
							markStale(entry)
						end
					end)
				)

				continue
			end

			for name, entry in byName do
				local ok, signal = pcall(instance.GetPropertyChangedSignal, instance, name)
				if ok then
					fluid.cleanup(
						signal:Connect(function()
							markStale(entry)
						end)
					)
				end
			end
		end
	end)

	return fluid.derive(function()
		local list: { PropertyGrid.PropertyInfo } = {}
		for _, entry in shared() do
			table.insert(list, entry.Info)
		end

		return list
	end)
end

return useInstanceProperties
