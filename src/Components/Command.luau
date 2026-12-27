--[=[
	@class Command

	Command palette: a search box over the page and a list of everything that can
	be done, sorted in groups. Type a few letters, then Enter runs the first match.

	```luau
	Command({
		Open = searching,
		Dismissed = function()
			searching(false)
		end,
		Options = {
			{ Value = "NewScript", Text = "New script", Group = "Create", Shortcut = "Ctrl+N" },
			{ Value = "OpenSettings", Text = "Open settings", Group = "Window" },
		},
		Activated = run,
	})
	```
]=]

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const useOverlay = require("@hooks/useOverlay")
const normalizeOptions = require("@utils/normalizeOptions")

const Backdrop = require("@components/Backdrop")
const Panel = require("@components/Panel")
const SearchList = require("@components/SearchList")

const WIDTH = 360
const MARGIN = 16
const TOP_SHARE = 0.16
const SEARCH_HEIGHT = 34
const MAX_HEIGHT = 260
const BACKDROP_OPACITY = 0.5
const CLOSED_SCALE = 0.96
const DROP = 16

--[=[
	@interface Props
	@within Command
	.Open () -> boolean
	.Dismissed () -> ()
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Activated (value: any) -> ()
	.Placeholder CommonProps.UsedAs<string>?
	.EmptyText string?
	.Width number?
	.MaxHeight number?
	.Theme Theme.Palette?

	Same options as `Dropdown`, plus a `Shortcut` shown at the right of the row.
	The shortcut is only a reminder: binding it is up to a `PluginAction`.
	`Activated` is called with the value of the option, once the palette was
	dismissed.
]=]
export type Props = {
	Open: () -> boolean,
	Dismissed: () -> (),
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Activated: (value: any) -> (),
	Placeholder: CommonProps.UsedAs<string>?,
	EmptyText: string?,
	Width: number?,
	MaxHeight: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within Command

	@param props Command.Props
	@return Folder
]=]
local function Command(props: Props): Folder
	return useOverlay({
		Name = "Command",
		Open = props.Open,
		Escape = props.Dismissed,
		Build = function(overlay)
			return {
				Backdrop({ Alpha = overlay.Alpha, Opacity = BACKDROP_OPACITY, Activated = props.Dismissed }),
				Panel({
					Alpha = overlay.Alpha,
					Fill = "Background",
					Spacing = 0,
					Theme = props.Theme,
					AnchorPoint = function()
						return Vector2.new(0.5, 0)
					end,
					Position = function()
						return UDim2.new(0.5, 0, TOP_SHARE, -DROP * (1 - overlay.Alpha()))
					end,
					Scale = function()
						return CLOSED_SCALE + (1 - CLOSED_SCALE) * overlay.Alpha()
					end,
					Width = function()
						return math.max(math.min(props.Width or WIDTH, overlay.Size().X - MARGIN * 2), 0)
					end,
					Render = function()
						return SearchList({
							Options = props.Options,
							Value = nil,
							Active = props.Open,
							Placeholder = props.Placeholder or "Type a command...",
							EmptyText = props.EmptyText,
							MaxHeight = props.MaxHeight or MAX_HEIGHT,
							SearchHeight = SEARCH_HEIGHT,
							Theme = props.Theme,
							Activated = function(option)
								props.Dismissed()
								props.Activated(option.Value)
							end,
						})
					end,
				}),
			}
		end,
	})
end

return Command
