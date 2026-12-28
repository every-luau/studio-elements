const RunService = game:GetService("RunService")

const fluid = require("@pkg/fluid")

const Theme = require("@config/Theme")

const useKeys = require("@hooks/useKeys")
const tabStops = require("@utils/tabStops")

const RING_ZINDEX = 1000
const RING_RADIUS = 3

--[=[
	@class useTabNavigation
]=]

--[=[
	@within useTabNavigation

	The keyboard for a whole window, like on a web page: Tab and Shift + Tab go from one
	control to the next, Enter or Space uses it, and Escape lets it go. Put it once, on the
	frame that fills the window. Studio only sends the keys while the mouse is over it.

	```lua
	create("Frame")({
		Size = UDim2.fromScale(1, 1),
		useTabNavigation(),
	})
	```

	@return { Action }
]=]
local function useTabNavigation(): { fluid.Action }
	local root: GuiObject = nil :: any

	local bindKeys = useKeys(function(key, input)
		tabStops.sendKey(root, key, input)
	end)

	local bindRoot = fluid.action(function(instance: Instance)
		root = instance :: GuiObject

		fluid.cleanup(tabStops.addRoot(root))

		fluid.cleanup(
			root.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					tabStops.press(root, Vector2.new(input.Position.X, input.Position.Y))
				end
			end)
		)

		local ring = fluid.create("Frame")({
			Name = "FocusRing",
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = RING_ZINDEX,
			fluid.create("UICorner")({ CornerRadius = UDim.new(0, RING_RADIUS) }),
			fluid.create("UIStroke")({
				Color = Theme.Dark.Selected,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			}),
		}) :: Frame

		ring.Parent = root
		fluid.cleanup(ring)

		fluid.effect(function()
			local object, isShown = tabStops.getFocused(root)
			ring.Visible = isShown and object ~= nil

			if not isShown or not object then
				return
			end

			local function follow()
				local position = object.AbsolutePosition - root.AbsolutePosition
				ring.Position = UDim2.fromOffset(position.X, position.Y)
				ring.Size = UDim2.fromOffset(object.AbsoluteSize.X, object.AbsoluteSize.Y)
			end

			follow()
			fluid.cleanup(RunService.PreRender:Connect(follow))
		end)
	end)

	return { bindKeys, bindRoot }
end

return useTabNavigation
