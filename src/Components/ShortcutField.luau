--[=[
	@class ShortcutField

	Shows a key combination, and changes it: click, then press the new one.

	```luau
	local keys = fluid.source("Ctrl+D")

	ShortcutField({ Value = keys, Changed = keys })
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const getShortcut = require("@utils/getShortcut")
const resolveProp = require("@utils/resolveProp")
const tabStops = require("@utils/tabStops")

const FieldButton = require("@components/FieldButton")

const ALONE = { Delete = true, Insert = true }

--[=[
	@interface Props
	@within ShortcutField
	.Value CommonProps.UsedAs<string>
	.Changed (keys: string) -> ()
	.Placeholder string?
	.Theme Theme.Palette?

	`Value` is written like in [useShortcuts], and empty for no shortcut. Backspace empties
	it. A click elsewhere leaves it as it was. A key that writes something needs Ctrl or
	Alt: the others are ignored.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string>,
	Changed: (keys: string) -> (),
	Placeholder: string?,
	Theme: Theme.Palette?,
}

local function isAllowed(keys: string): boolean
	local parts = string.split(keys, "+")
	local key = parts[#parts]

	return ALONE[key] == true
		or string.match(key, "^F%d+$") ~= nil
		or table.find(parts, "Ctrl") ~= nil
		or table.find(parts, "Alt") ~= nil
end

--[=[
	@within ShortcutField

	@param props ShortcutField.Props
	@return TextButton
]=]
local function ShortcutField(props: Props)
	local value = resolveProp(props.Value)
	local listening = fluid.source(false)

	local function hear(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			listening(false)
			return
		elseif input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		local keys = getShortcut(input.KeyCode, input)
		if keys == "Backspace" then
			listening(false)
			props.Changed("")
		elseif keys and isAllowed(keys) then
			listening(false)
			props.Changed(keys)
		end
	end

	return FieldButton(
		{
			Name = props.Name or "ShortcutField",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = listening,
			Caret = false,
			Placeholder = function()
				return if listening() then "Press the keys..." else props.Placeholder or "none"
			end,
			Text = function()
				return if listening() then "" else fluid.read(value) or ""
			end,
			Theme = props.Theme,
			Activated = function()
				listening(not listening())
			end,
			fluid.action(function(instance: Instance)
				fluid.effect(function()
					if listening() then
						local window = tabStops.getRoot(instance) or instance :: GuiObject
						fluid.cleanup(window.InputBegan:Connect(hear))
					end
				end)
			end),
			childrenOf(props),
		} :: any
	)
end

return ShortcutField
