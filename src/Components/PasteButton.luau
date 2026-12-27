--[=[
	@class PasteButton

	Button that takes a text from the clipboard. Studio never lets a plugin read it,
	so the button opens a small field that is ready to receive: one Ctrl+V fills it,
	closes it and calls `Pasted`.

	```luau
	PasteButton({
		Pasted = function(text)
			source(text)
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const useAutoFocus = require("@hooks/useAutoFocus")
const childrenOf = require("@utils/childrenOf")
const resolveIcon = require("@utils/resolveIcon")

const IconButton = require("@components/IconButton")
const Popover = require("@components/Popover")
const TextArea = require("@components/TextArea")

const POPUP_WIDTH = 170
const POPUP_PADDING = 6

--[=[
	@interface Props
	@within PasteButton
	.Pasted (text: string) -> ()
	.Icon resolveIcon.IconLike?
	.IconSize number?
	.Tooltip string?
	.Placeholder string?
	.Disabled CommonProps.UsedAs<boolean>?
	.Theme Theme.Palette?
]=]
export type Props = CommonProps.CommonProps & {
	Pasted: (text: string) -> (),
	Icon: resolveIcon.IconLike?,
	IconSize: number?,
	Tooltip: string?,
	Placeholder: string?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Theme: Theme.Palette?,
}

--[=[
	@within PasteButton

	@param props PasteButton.Props
	@return TextButton
]=]
local function PasteButton(props: Props)
	local open = fluid.source(false)
	local text = fluid.source("")
	local textBox: TextBox? = nil

	local function receive(pasted: string)
		text(pasted)

		if pasted == "" or not open() then
			return
		end

		task.defer(function()
			if not open() then
				return
			end

			local received = text()
			open(false)
			text("")
			props.Pasted(received)
		end)
	end

	return IconButton(
		{
			Name = props.Name or "PasteButton",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Icon = props.Icon or "clipboard-pencil",
			IconSize = props.IconSize,
			Tooltip = function()
				return if open() then "" else props.Tooltip or "Paste"
			end,
			Selected = open,
			Disabled = props.Disabled,
			Activated = function()
				open(not open())
			end,
			Theme = props.Theme,
			Popover({
				Name = "PastePopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					useAutoFocus(
						open,
						function()
							return textBox
						end
					)

					fluid.effect(function()
						if open() then
							text("")
						end
					end)

					return TextArea(
						{
							MinRows = 1,
							MaxRows = 1,
							Placeholder = props.Placeholder or "Press Ctrl+V to paste",
							Value = text,
							Changed = receive,
							Ref = function(box: TextBox)
								textBox = box
							end,
							Theme = props.Theme,
						} :: any
					)
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return PasteButton
