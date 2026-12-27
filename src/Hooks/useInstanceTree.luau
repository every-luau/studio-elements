const StudioService = game:GetService("StudioService")

const fluid = require("@pkg/fluid")

const TreeView = require("@components/TreeView")
const matchInstance = require("@utils/matchInstance")

--[=[
	@class useInstanceTree
]=]

--[=[
	@interface InstanceTree
	@within useInstanceTree
	.GetChildren (instance: Instance) -> { Instance }
	.GetText (instance: Instance) -> string
	.GetIcon (instance: Instance) -> TreeView.Icon?
	.Matches (instance: Instance, query: string) -> boolean

	`Matches` reads a search the way the Explorer of Studio does, see
	`matchInstance`. It follows the names, and looks at the classes, the tags and the
	values again when the search or the tree changes.
]=]
export type InstanceTree = {
	GetChildren: (instance: any) -> { any },
	GetText: (instance: any) -> string,
	GetIcon: (instance: any) -> TreeView.Icon?,
	Matches: (instance: any, query: string) -> boolean,
}

type Watched = {
	Version: fluid.Source<number>,
	Name: fluid.Source<string>,
	Connections: { RBXScriptConnection },
}

local function readName(instance: Instance): string
	local ok, name = pcall(function()
		return instance.Name
	end)

	return if ok then name else "?"
end

local function sortByName(first: Instance, second: Instance): boolean
	return string.lower(readName(first)) < string.lower(readName(second))
end

--[=[
	@within useInstanceTree

	The functions `TreeView` needs to show instances, with the class icons of
	Studio. The tree follows the children and the names that change, and listens
	only to the instances it has shown.

	`filter` hides the instances it returns `false` for, and what is inside them.
	Children are sorted by name; the roots keep the order you give them.

	@param filter ((instance: Instance) -> boolean)?
	@return InstanceTree
]=]
local function useInstanceTree(filter: ((instance: Instance) -> boolean)?): InstanceTree
	local watched: { [Instance]: Watched } = {}
	local icons: { [string]: TreeView.Icon } = {}

	local function forget(instance: Instance)
		local entry = watched[instance]
		if not entry then
			return
		end

		watched[instance] = nil

		for _, connection in entry.Connections do
			connection:Disconnect()
		end
	end

	local function watch(instance: Instance): Watched
		local existing = watched[instance]
		if existing then
			return existing
		end

		local entry: Watched = {
			Version = fluid.source(0),
			Name = fluid.source(readName(instance)),
			Connections = {},
		}

		local function refresh()
			entry.Version(entry.Version() + 1)
		end

		watched[instance] = entry

		local ok, connections = pcall(function()
			return {
				instance.ChildAdded:Connect(refresh),
				instance.ChildRemoved:Connect(refresh),
				instance:GetPropertyChangedSignal("Name"):Connect(function()
					entry.Name(readName(instance))
				end),
				instance.Destroying:Connect(function()
					forget(instance)
				end),
			}
		end)

		if ok then
			entry.Connections = connections
		end

		return entry
	end

	fluid.cleanup(function()
		for instance in table.clone(watched) do
			forget(instance)
		end
	end)

	return {
		GetChildren = function(instance)
			watch(instance).Version()

			local ok, children = pcall(function()
				return instance:GetChildren()
			end)

			if not ok then
				return {}
			end

			local shown = {}
			for _, child in children do
				if not filter or filter(child) then
					table.insert(shown, child)
				end
			end

			table.sort(shown, sortByName)

			return shown
		end,
		GetText = function(instance)
			return watch(instance).Name()
		end,
		GetIcon = function(instance)
			local className = instance.ClassName
			if not icons[className] then
				icons[className] = StudioService:GetClassIcon(className) :: any
			end

			return icons[className]
		end,
		Matches = function(instance, query)
			watch(instance).Name()
			return matchInstance(instance, query)
		end,
	}
end

return useInstanceTree
