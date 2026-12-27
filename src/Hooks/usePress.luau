local Fluid = require("@pkg/fluid")

local UserInputService = game:GetService("UserInputService")

--[=[
	@class usePress
]=]

local function isPressInput(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

--[=[
	@within usePress

	Tracks pressed (mouse button down) state via InputBegan (so it only
	starts once input actually begins on this button), and releases via
	*both* this GuiButton's own InputEnded and the *global*
	`UserInputService.InputEnded` - not one or the other. Inside a plugin
	`DockWidgetPluginGui` (this whole library's target use case), the
	global UIS signal isn't reliably delivered, so relying on it alone left
	`pressed` stuck `true` forever after an ordinary click - the button
	never rose back up or changed color back. The per-object signal alone
	isn't enough either: it only fires reliably while the pointer is still
	over (or was continuously tracked by) that exact object, so with another
	interactive control nested inside it (e.g. a `Button` sitting inside a
	`Property`'s content area) it can get swallowed and leave `pressed`
	stuck instead. Keeping both means either one releases it, and dragging
	off the control before releasing still reads as pressed the whole time
	(matching native press-and-drag behavior instead of canceling on
	hover-out) as long as either signal reaches it. It also falls back to
	`WindowFocusReleased` to force a release when the window loses focus
	mid-press (alt-tab, etc.) - the one case where neither InputEnded ever
	arrives.

	```lua
	local pressed, bindPress = usePress()
	Fluid.create("TextButton")({ bindPress, ... })
	```

	@return Fluid.Source<boolean>
	@return Fluid.Action
]=]
local function usePress(): (Fluid.Source<boolean>, Fluid.Action)
	local pressed = Fluid.source(false)

	local bindPress = Fluid.action(
		function(inst: Instance)
			local guiButton = inst :: GuiButton

			Fluid.cleanup(
				guiButton.InputBegan:Connect(function(input: InputObject)
					if isPressInput(input) then
						pressed(true)
					end
				end)
			)

			Fluid.cleanup(
				guiButton.InputEnded:Connect(function(input: InputObject)
					if isPressInput(input) then
						pressed(false)
					end
				end)
			)

			Fluid.cleanup(
				UserInputService.InputEnded:Connect(function(input: InputObject)
					if isPressInput(input) then
						pressed(false)
					end
				end)
			)

			-- InputEnded never fires if the window loses focus while held (e.g.
			-- alt-tabbing, or clicking into another Studio panel) since the
			-- engine stops tracking the physical mouse-up entirely - without
			-- this, `pressed` would stay true forever with no release event
			-- left to catch it.
			Fluid.cleanup(
				UserInputService.WindowFocusReleased:Connect(function()
					pressed(false)
				end)
			)
		end
	)

	return pressed, bindPress
end

return usePress
