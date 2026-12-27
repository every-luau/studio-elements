const Selection = game:GetService("Selection")

const fluid = require("@pkg/fluid")

const pickInstance = require("@utils/pickInstance")

--[=[
	@class useSelection
]=]

local function isSameList(first: { Instance }, second: { Instance }): boolean
	if #first ~= #second then
		return false
	end

	for index, instance in first do
		if second[index] ~= instance then
			return false
		end
	end

	return true
end

--[=[
	@within useSelection

	The selection of Studio, and a function to change it. Give both to a
	`TreeView` to keep it in step with the real Explorer. It stays as it was while
	an `InstancePicker` waits for an instance.

	```lua
	local selected, select = useSelection()
	TreeView({ Selected = selected, SelectionChanged = select })
	```

	@return () -> { Instance }
	@return (instances: { Instance }) -> ()
]=]
local function useSelection(): (() -> { Instance }, (instances: { Instance }) -> ())
	local selected = fluid.source(Selection:Get())

	fluid.cleanup(
		Selection.SelectionChanged:Connect(function()
			local current = Selection:Get()
			if not pickInstance.isActive() and not isSameList(current, selected()) then
				selected(current)
			end
		end)
	)

	return
		selected,
		function(instances)
			Selection:Set(instances)
		end
end

return useSelection
