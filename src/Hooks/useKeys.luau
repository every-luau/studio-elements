const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

--[=[
	@class useKeys
]=]

--[=[
	@within useKeys

	Calls `pressed` for the keys typed over a GuiObject. A plugin window never
	sends its keys to `UserInputService`, only to the objects under the pointer,
	so attach it to something that fills the window.

	:::caution
	Studio keeps the arrow keys to itself while a TextBox has the focus. Escape
	still comes through, when it is released.
	:::

	@param pressed (key: Enum.KeyCode, input: InputObject) -> ()
	@return fluid.Action
]=]
local function useKeys(pressed: (key: Enum.KeyCode, input: InputObject) -> ()): fluid.Action
	local function onBegan(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Escape then
			pressed(input.KeyCode, input)
		end
	end

	local function onEnded(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Escape then
			pressed(input.KeyCode, input)
		end
	end

	return fluid.action(function(instance: Instance)
		local object = instance :: GuiObject

		local function isInPlugin(): boolean
			return object:FindFirstAncestorWhichIsA("PluginGui") ~= nil
		end

		fluid.cleanup(object.InputBegan:Connect(onBegan))
		fluid.cleanup(object.InputEnded:Connect(onEnded))

		fluid.cleanup(
			UserInputService.InputBegan:Connect(function(input: InputObject)
				if not isInPlugin() then
					onBegan(input)
				end
			end)
		)

		fluid.cleanup(
			UserInputService.InputEnded:Connect(function(input: InputObject)
				if not isInPlugin() then
					onEnded(input)
				end
			end)
		)
	end)
end

return useKeys
