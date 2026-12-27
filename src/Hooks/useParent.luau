const fluid = require("@pkg/fluid")

--[=[
	@class useParent
]=]

--[=[
	@within useParent

	Tells which GuiObject an instance was dropped in, for a component such as
	`Tooltip` that acts on its parent.

	@return () -> GuiObject?
	@return fluid.Action
]=]
local function useParent(): (() -> GuiObject?, fluid.Action)
	local parent = fluid.source(nil :: GuiObject?)

	local bindParent = fluid.action(function(instance: Instance)
		local function refresh()
			local current = instance.Parent
			parent(if current and current:IsA("GuiObject") then current else nil)
		end

		fluid.cleanup(instance.AncestryChanged:Connect(refresh))
		refresh()
	end)

	return parent, bindParent
end

return useParent
