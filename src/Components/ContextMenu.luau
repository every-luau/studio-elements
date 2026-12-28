--[=[
	@class ContextMenu

	The menu of a right click: a list of actions that opens at the pointer. Rows with
	another `Group` have a line between them, and a row with `Options` opens a submenu.

	```lua
	local open = fluid.source(false)
	local point = fluid.source(Vector2.zero)

	ContextMenu({
		Open = open,
		Point = point,
		Options = {
			{ Text = "Rename", Shortcut = "F2" },
			{ Text = "Insert", Options = { "Folder", "Part" } },
			{ Text = "Delete", Group = "Danger" },
		},
		Dismissed = function()
			open(false)
		end,
		Activated = run,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const normalizeOptions = require("@utils/normalizeOptions")
const resolveProp = require("@utils/resolveProp")

const MenuList = require("@components/MenuList")
const Popover = require("@components/Popover")

const WIDTH = 190
const SUBMENU_WIDTH = 170
const EDGE = 4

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
	`Activated`. `Options` is read each time the menu opens.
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
	local optionsProp = resolveProp(props.Options) :: any
	local options = fluid.source({} :: { normalizeOptions.Option })

	fluid.effect(function()
		if props.Open() then
			options(normalizeOptions(fluid.read(optionsProp)))
		end
	end)

	local function getReserve(): number
		for _, option in options() do
			if option.Options then
				return SUBMENU_WIDTH
			end
		end

		return 0
	end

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
			Reserve = getReserve,
			Render = function(getBounds: () -> Vector2)
				return MenuList({
					Options = options,
					Shown = props.Open,
					Active = props.Open,
					MaxHeight = function()
						return getBounds().Y - EDGE * 2
					end,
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
