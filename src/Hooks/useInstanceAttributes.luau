const fluid = require("@pkg/fluid")

const AttributeEditor = require("@components/AttributeEditor")
const useUndo = require("@hooks/useUndo")
const attributeTypes = require("@utils/attributeTypes")

--[=[
	@class useInstanceAttributes
]=]

--[=[
	@interface InstanceAttributes
	@within useInstanceAttributes
	.Items () -> { AttributeEditor.Attribute }
	.Save (definition: attributeTypes.Definition, previousName: string?) -> ()
	.Remove (name: string) -> ()
]=]
export type InstanceAttributes = {
	Items: () -> { AttributeEditor.Attribute },
	Save: (definition: attributeTypes.Definition, previousName: string?) -> (),
	Remove: (name: string) -> (),
}

--[=[
	@interface Options
	@within useInstanceAttributes
	.UndoName string?
	.Enums { [string]: { string } }?
	.EnumsChanged ((enums: { [string]: { string } }) -> ())?

	Roblox has no enum of your own, so a custom one is a text attribute and a list
	of the values it can take. `Enums` holds these lists by the name of the
	attribute: the same name has the same values on every instance. Save what
	`EnumsChanged` gives, with `plugin:SetSetting` for instance.
]=]
export type Options = {
	UndoName: string?,
	Enums: { [string]: { string } }?,
	EnumsChanged: ((enums: { [string]: { string } }) -> ())?,
}

--[=[
	@within useInstanceAttributes

	The attributes of a selection, for `AttributeEditor`. With several instances, it
	lists the ones they all have with the same type.

	@param instances () -> { Instance }
	@param options Options?
	@return InstanceAttributes
]=]
local function useInstanceAttributes(instances: () -> { Instance }, options: Options?): InstanceAttributes
	local version = fluid.source(0)
	local enums = fluid.source((options and options.Enums or {}) :: { [string]: { string } })
	local record = useUndo(if options then options.UndoName else nil)
	local cached: { [string]: AttributeEditor.Attribute } = {}

	local function refresh()
		version(fluid.untrack(version) + 1)
	end

	local function setChoices(name: string, choices: { string }?)
		local nextEnums = table.clone(fluid.untrack(enums))
		nextEnums[name] = choices
		enums(nextEnums)

		if options and options.EnumsChanged then
			options.EnumsChanged(nextEnums)
		end
	end

	local function change(callback: (instance: Instance) -> ())
		record()

		for _, instance in fluid.untrack(instances) do
			local ok, message = pcall(callback, instance)
			if not ok then
				warn(message)
			end
		end

		refresh()
	end

	fluid.effect(function()
		for _, instance in instances() do
			fluid.cleanup(instance.AttributeChanged:Connect(refresh))
		end
	end)

	local function build(definition: attributeTypes.Definition, sample: any): AttributeEditor.Attribute
		local name = definition.Name
		local kind = typeof(sample)
		local last = sample

		local function read(instance: Instance): any
			local value = instance:GetAttribute(name)
			return if typeof(value) == kind then value else nil
		end

		local function get(): any
			version()

			local instance = instances()[1]
			local value = if instance then read(instance) else nil

			if value ~= nil then
				last = value
			end

			return last
		end

		return {
			Name = name,
			Definition = definition,
			Options = definition.Choices :: any,
			Get = get,
			Set = function(value: any)
				change(function(instance)
					instance:SetAttribute(name, value)
				end)
			end,
			IsMixed = function(pick)
				version()

				local first: any = nil
				for index, instance in instances() do
					local value = read(instance)
					local picked = if pick and value ~= nil then pick(value) else value

					if index == 1 then
						first = picked
					elseif picked ~= first then
						return true
					end
				end

				return false
			end,
			Update = function(callback)
				change(function(instance)
					instance:SetAttribute(name, callback(instance:GetAttribute(name)))
				end)
			end,
		}
	end

	return {
		Items = fluid.derive(function()
			version()

			local list = instances()
			local items: { AttributeEditor.Attribute } = {}

			if #list == 0 then
				return items
			end

			for name, value in list[1]:GetAttributes() do
				local isShared = true
				for index = 2, #list do
					isShared = isShared and typeof(list[index]:GetAttribute(name)) == typeof(value)
				end

				if not isShared then
					continue
				end

				local definition = attributeTypes.describe(name, value, enums()[name])
				local choices = table.concat(definition.Choices or {}, "\0")
				local key = `{name}\0{definition.Type}\0{definition.EnumType or ""}\0{choices}`

				cached[key] = cached[key] or build(definition, value)
				table.insert(items, cached[key])
			end

			table.sort(
				items,
				function(first, second)
					return string.lower(first.Name) < string.lower(second.Name)
				end
			)

			return items
		end),
		Save = function(definition, previousName)
			if attributeTypes.getNameProblem(definition.Name) then
				return
			end

			if previousName and previousName ~= definition.Name then
				setChoices(previousName, nil)
			end

			local isCustom = definition.Type == attributeTypes.CustomEnum
			setChoices(definition.Name, if isCustom then definition.Choices else nil)

			change(function(instance)
				local value = instance:GetAttribute(previousName or definition.Name)

				if previousName and previousName ~= definition.Name then
					instance:SetAttribute(previousName, nil)
				end

				instance:SetAttribute(definition.Name, attributeTypes.convert(definition, value))
			end)
		end,
		Remove = function(name)
			change(function(instance)
				instance:SetAttribute(name, nil)
			end)
		end,
	}
end

return useInstanceAttributes
