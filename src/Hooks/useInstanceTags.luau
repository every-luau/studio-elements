const CollectionService = game:GetService("CollectionService")

const fluid = require("@pkg/fluid")

const TagEditor = require("@components/TagEditor")
const useUndo = require("@hooks/useUndo")

--[=[
	@class useInstanceTags
]=]

--[=[
	@interface InstanceTags
	@within useInstanceTags
	.Items () -> { TagEditor.Tag }
	.Suggestions () -> { string }
	.Add (name: string) -> ()
	.Remove (name: string) -> ()

	`Suggestions` are all the tags used in the place.
]=]
export type InstanceTags = {
	Items: () -> { TagEditor.Tag },
	Suggestions: () -> { string },
	Add: (name: string) -> (),
	Remove: (name: string) -> (),
}

--[=[
	@interface Options
	@within useInstanceTags
	.UndoName string?
]=]
export type Options = { UndoName: string? }

const STUDIO_ROOTS = { CoreGui = true, PluginGuiService = true, RobloxPluginGuiService = true }

local function isInPlace(instance: Instance): boolean
	local ok, root = pcall(function()
		local current = instance
		while current.Parent and current.Parent ~= game do
			current = current.Parent
		end

		return current.ClassName
	end)

	return ok and not STUDIO_ROOTS[root]
end

local function getPlaceTags(): { string }
	local tags: { string } = {}
	for _, tag in CollectionService:GetAllTags() do
		for _, instance in CollectionService:GetTagged(tag) do
			if isInPlace(instance) then
				table.insert(tags, tag)
				break
			end
		end
	end

	table.sort(tags)

	return tags
end

--[=[
	@within useInstanceTags

	The tags of a selection, for `TagEditor`. A tag that only some of the instances
	have is marked as mixed, and adding it gives it to the others.

	:::caution
	Tags changed by something else are followed for the instances of the place only,
	as `CollectionService` does.
	:::

	@param instances () -> { Instance }
	@param options Options?
	@return InstanceTags
]=]
local function useInstanceTags(instances: () -> { Instance }, options: Options?): InstanceTags
	local version = fluid.source(0)
	local record = useUndo(if options then options.UndoName else nil)
	local watched: { [string]: true } = {}

	local function refresh()
		version(fluid.untrack(version) + 1)
	end

	local function onChanged(instance: Instance)
		if table.find(fluid.untrack(instances), instance) then
			refresh()
		end
	end

	local function watch(tag: string)
		if watched[tag] then
			return
		end

		watched[tag] = true
		fluid.cleanup(CollectionService:GetInstanceAddedSignal(tag):Connect(onChanged))
		fluid.cleanup(CollectionService:GetInstanceRemovedSignal(tag):Connect(onChanged))
	end

	const known = fluid.source(CollectionService:GetAllTags())

	fluid.effect(function()
		watched = {}

		for _, tag in known() do
			watch(tag)
		end
	end)

	fluid.cleanup(
		CollectionService.TagAdded:Connect(function()
			known(CollectionService:GetAllTags())
			refresh()
		end)
	)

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

	return {
		Items = fluid.derive(function()
			version()

			local list = instances()
			local counts: { [string]: number } = {}

			for _, instance in list do
				for _, tag in instance:GetTags() do
					counts[tag] = (counts[tag] or 0) + 1
				end
			end

			local items: { TagEditor.Tag } = {}
			for tag, count in counts do
				table.insert(items, { Name = tag, IsMixed = count < #list })
			end

			return items
		end),
		Suggestions = fluid.derive(function()
			version()
			known()

			return getPlaceTags()
		end),
		Add = function(name)
			change(function(instance)
				instance:AddTag(name)
			end)
		end,
		Remove = function(name)
			change(function(instance)
				instance:RemoveTag(name)
			end)
		end,
	}
end

return useInstanceTags
