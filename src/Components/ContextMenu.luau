--[=[
	@class ContextMenu

	The menu of a right click: a list of actions that opens at the pointer.

	```lua
	local open = fluid.source(false)
	local point = fluid.source(Vector2.zero)

	ContextMenu({
		Open = open,
		Point = point,
		Options = { { Text = "Rename", Shortcut = "F2" }, "Delete" },
		Dismissed = function()
			open(false)
		end,
		Activated = run,
	})
	```
]=]

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const normalizeOptions = require("@utils/normalizeOptions")

const OptionList = require("@components/OptionList")
const Popover = require("@components/Popover")

const WIDTH = 190
const MAX_HEIGHT = 320

--[=[
	@interface Props
	@within ContextMenu
	.Open () -> boolean
	.Point () -> Vector2
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Activated (value: any) -> ()
	.Dismissed () -> ()
	.Width number?
	.Theme Theme.Palette?

	`Point` is in the same space as `AbsolutePosition`, like the X and Y of
	`MouseButton2Up`. The menu closes itself through `Dismissed`, before
	`Activated`.
]=]
export type Props = {
	Open: () -> boolean,
	Point: () -> Vector2,
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Activated: (value: any) -> (),
	Dismissed: () -> (),
	Width: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within ContextMenu

	@param props ContextMenu.Props
	@return Folder
]=]
local function ContextMenu(props: Props): Folder
	return Popover(
		{
			Name = "ContextMenu",
			Open = props.Open,
			Point = props.Point,
			Gap = 0,
			Fill = "Background",
			Width = props.Width or WIDTH,
			Theme = props.Theme,
			Dismissed = props.Dismissed,
			Render = function()
				return OptionList({
					Options = props.Options,
					Value = nil :: any,
					Active = props.Open,
					MaxHeight = MAX_HEIGHT,
					Theme = props.Theme,
					Activated = function(option)
						props.Dismissed()
						props.Activated(option.Value)
					end,
				})
			end,
		} :: any
	)
end

return ContextMenu
