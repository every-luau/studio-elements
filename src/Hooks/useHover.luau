const Fluid = require("@pkg/fluid")

const overlayStack = require("@utils/overlayStack")

--[=[
	@class useHover
]=]

--[=[
	@within useHover

	Tracks hover state for whichever GuiObject the returned action is
	attached to. An object under an open popup or dialog does not count as
	hovered.

	```lua
	local hovering, bindHover = useHover()
	Fluid.create("Frame")({ bindHover, ... })
	```

	@return () -> boolean
	@return Fluid.Action
]=]
local function useHover(): (() -> boolean, Fluid.Action)
	local entered = Fluid.source(false)
	local target: Instance? = nil

	local function hovering(): boolean
		return entered() and target ~= nil and not overlayStack.isCovered(target)
	end

	local bindHover = Fluid.action(function(inst: Instance)
		local guiObject = inst :: GuiObject
		target = inst

		Fluid.cleanup(
			guiObject.MouseEnter:Connect(function()
				entered(true)
			end)
		)

		Fluid.cleanup(
			guiObject.MouseLeave:Connect(function()
				entered(false)
			end)
		)
	end)

	return hovering, bindHover
end

return useHover
