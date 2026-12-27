--[=[
	@class CopyButton

	Button that copies a text to the clipboard, and turns into a check for a moment.

	```luau
	CopyButton({
		Value = function()
			return `#{color():ToHex()}`
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const clipboard = require("@utils/clipboard")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const IconButton = require("@components/IconButton")

const FEEDBACK_TIME = 1.2

--[=[
	@interface Props
	@within CopyButton
	.Value CommonProps.UsedAs<string>
	.Icon resolveIcon.IconLike?
	.IconSize number?
	.Tooltip string?
	.Disabled CommonProps.UsedAs<boolean>?
	.Copied ((text: string) -> ())?
	.Theme Theme.Palette?

	`Copied` is called once the text is in the clipboard. See `clipboard` for how it
	gets there.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string>,
	Icon: resolveIcon.IconLike?,
	IconSize: number?,
	Tooltip: string?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Copied: ((text: string) -> ())?,
	Theme: Theme.Palette?,
}

type State = "Idle" | "Copied" | "Failed"

--[=[
	@within CopyButton

	@param props CopyButton.Props
	@return TextButton
]=]
local function CopyButton(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local state = fluid.source("Idle" :: State)
	local button: Instance? = nil
	local presses = 0

	local function copy()
		if not button then
			return
		end

		local text = fluid.untrack(function()
			return fluid.read(value)
		end)

		local ok = clipboard.copy(text, button)
		presses += 1
		local press = presses

		state(if ok then "Copied" else "Failed")

		task.delay(
			FEEDBACK_TIME,
			function()
				if press == presses then
					state("Idle")
				end
			end
		)

		if ok and props.Copied then
			props.Copied(text)
		end
	end

	return IconButton(
		{
			Name = props.Name or "CopyButton",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Icon = function()
				local current = state()
				return if current == "Copied" then "check"
					elseif current == "Failed" then "x"
					else props.Icon or "two-stacked-squares"
			end,
			IconSize = props.IconSize,
			IconColor = function(): Color3?
				local current = state()
				return if current == "Copied" then palette().Success
					elseif current == "Failed" then palette().Error
					else nil
			end,
			Tooltip = function()
				local current = state()
				return if current == "Copied" then "Copied"
					elseif current == "Failed" then "Could not copy"
					else props.Tooltip or "Copy"
			end,
			Disabled = props.Disabled,
			Activated = copy,
			Theme = props.Theme,
			fluid.action(function(instance: Instance)
				button = instance
			end),
			childrenOf(props),
		} :: any
	)
end

return CopyButton
