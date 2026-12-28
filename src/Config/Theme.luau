--[=[
	@class Theme

	Color tokens shared by every studio-elements component. Dark values are
	the exact tokens ScriptingPlus uses for its own controls
	(Interface.Constants + inspected instances); Light values mirror the
	same dark/light background+text pair ScriptingPlus itself uses for
	theme previews, with the remaining tokens derived by inverting the same
	deltas.
]=]

--[=[
	@interface Palette
	@within Theme
	.Background Color3
	.Surface Color3
	.SurfaceHover Color3
	.SurfacePressed Color3
	.Border Color3
	.RowLine Color3
	.Text Color3
	.TextMuted Color3
	.Accent Color3
	.AccentHover Color3
	.AccentPressed Color3
	.Success Color3
	.Warning Color3
	.Error Color3
	.Selected Color3
	.Selection Color3
	.RowHover Color3
	.TrackOff Color3
	.TrackOffHover Color3
	.TrackOffPressed Color3
	.ScrollbarTrack Color3
	.ScrollbarThumb Color3
	.ScrollbarThumbHover Color3
	.CodeKeyword Color3
	.CodeString Color3
	.CodeNumber Color3
	.CodeComment Color3
	.CodeFunction Color3
	.CodeProperty Color3
	.CodeBuiltin Color3

	`SurfacePressed`, `Warning`, and `Error` have no ScriptingPlus equivalent
	and are approximated rather than inspected, unlike the rest of this
	palette: `SurfacePressed` follows the same hover-lighter/pressed-darker
	pattern as `Accent`/`AccentHover`/`AccentPressed`; `Warning`/`Error` sit
	alongside `Accent`/`Selected`. `Selected` is a distinct cyan used only
	for focus rings / active-tab strokes (Interface.Text.Box.Stroke,
	Interface.Frame.Tabs.Settings.Stroke) - ScriptingPlus never reuses the
	blue `Accent` for this. `Selection` fills the selected rows: `Accent` mixed into the
	background, so that a long selection stays easy on the eyes. `RowLine` is the hairline between property rows,
	fainter than `Border` because a panel holds dozens of them. `RowHover` is the property-row hover tint
	(Interface.Autocomplete's HoverColor). `TrackOff`/`TrackOffHover`/
	`TrackOffPressed` are the Switch/Bool "off" track colors
	(Interface.Autocomplete's BooleanDisabledColor/Hover/Pressed), distinct
	from `Border`/`SurfaceHover`. `Text` uses the same dimmed off-white
	ScriptingPlus uses for Interface.Text.Title / Interface.Boolean.Title /
	Interface.Section.Header.Title, never pure white. `ScrollbarTrack` is
	`Interface.Frame.Advanced.Menu.Sidebar`'s own `BackgroundColor3`
	(inspected directly, solid - not tweened/hovered, unlike the thumb).
	`ScrollbarThumb`/`ScrollbarThumbHover` are lifted directly from
	`Interface.Scrollbar`'s own `ScrollerDefaultColor`/`ScrollerHoverColor`
	constants - that module only has the two states, dragging reuses the
	hover color rather than getting a third shade of its own. The Light
	values for all three aren't sourced from ScriptingPlus (that module is
	dark-only, no theme-aware equivalent) and instead follow the same
	darken-on-hover-instead-of-lighten inversion every other Light/Dark
	pair in this palette uses. The `Code` colors are the ones of `CodeEditor`.
]=]
export type Palette = {
	Background: Color3,
	Surface: Color3,
	SurfaceHover: Color3,
	SurfacePressed: Color3,
	Border: Color3,
	RowLine: Color3,
	Text: Color3,
	TextMuted: Color3,
	Accent: Color3,
	AccentHover: Color3,
	AccentPressed: Color3,
	Success: Color3,
	Warning: Color3,
	Error: Color3,
	Selected: Color3,
	Selection: Color3,
	RowHover: Color3,
	TrackOff: Color3,
	TrackOffHover: Color3,
	TrackOffPressed: Color3,
	ScrollbarTrack: Color3,
	ScrollbarThumb: Color3,
	ScrollbarThumbHover: Color3,
	CodeKeyword: Color3,
	CodeString: Color3,
	CodeNumber: Color3,
	CodeComment: Color3,
	CodeFunction: Color3,
	CodeProperty: Color3,
	CodeBuiltin: Color3,
}

--[=[
	@within Theme
	@prop Dark Palette
]=]
local Dark: Palette = {
	Background = Color3.fromRGB(25, 26, 31),
	Surface = Color3.fromRGB(32, 34, 39),
	SurfaceHover = Color3.fromRGB(40, 42, 48),
	SurfacePressed = Color3.fromRGB(48, 50, 56),
	Border = Color3.fromRGB(48, 50, 56),
	RowLine = Color3.fromRGB(35, 37, 42),
	Text = Color3.fromRGB(222, 222, 222),
	TextMuted = Color3.fromRGB(150, 150, 150),
	Accent = Color3.fromRGB(71, 129, 255),
	AccentHover = Color3.fromRGB(86, 143, 255),
	AccentPressed = Color3.fromRGB(58, 109, 218),
	Success = Color3.fromRGB(80, 190, 120),
	Warning = Color3.fromRGB(230, 165, 40),
	Error = Color3.fromRGB(235, 85, 85),
	Selected = Color3.fromRGB(41, 180, 255),
	Selection = Color3.fromRGB(42, 62, 106),
	RowHover = Color3.fromRGB(32, 34, 40),
	TrackOff = Color3.fromRGB(40, 41, 49),
	TrackOffHover = Color3.fromRGB(55, 57, 66),
	TrackOffPressed = Color3.fromRGB(31, 32, 39),
	ScrollbarTrack = Color3.fromRGB(39, 41, 48),
	ScrollbarThumb = Color3.fromRGB(106, 111, 129),
	ScrollbarThumbHover = Color3.fromRGB(122, 128, 148),
	CodeKeyword = Color3.fromRGB(249, 117, 131),
	CodeString = Color3.fromRGB(158, 203, 255),
	CodeNumber = Color3.fromRGB(128, 194, 255),
	CodeComment = Color3.fromRGB(106, 115, 125),
	CodeFunction = Color3.fromRGB(121, 184, 255),
	CodeProperty = Color3.fromRGB(179, 146, 240),
	CodeBuiltin = Color3.fromRGB(255, 171, 112),
}

--[=[
	@within Theme
	@prop Light Palette
]=]
local Light: Palette = {
	Background = Color3.fromRGB(238, 239, 242),
	Surface = Color3.fromRGB(231, 231, 234),
	SurfaceHover = Color3.fromRGB(223, 224, 227),
	SurfacePressed = Color3.fromRGB(210, 211, 215),
	Border = Color3.fromRGB(210, 211, 215),
	RowLine = Color3.fromRGB(226, 227, 231),
	Text = Color3.fromRGB(32, 34, 39),
	TextMuted = Color3.fromRGB(120, 122, 128),
	Accent = Color3.fromRGB(71, 129, 255),
	AccentHover = Color3.fromRGB(86, 143, 255),
	AccentPressed = Color3.fromRGB(58, 109, 218),
	Success = Color3.fromRGB(30, 135, 75),
	Warning = Color3.fromRGB(175, 115, 10),
	Error = Color3.fromRGB(200, 45, 45),
	Selected = Color3.fromRGB(41, 180, 255),
	Selection = Color3.fromRGB(196, 211, 246),
	RowHover = Color3.fromRGB(231, 231, 233),
	TrackOff = Color3.fromRGB(223, 224, 224),
	TrackOffHover = Color3.fromRGB(208, 208, 207),
	TrackOffPressed = Color3.fromRGB(232, 233, 234),
	ScrollbarTrack = Color3.fromRGB(220, 221, 224),
	ScrollbarThumb = Color3.fromRGB(180, 183, 196),
	ScrollbarThumbHover = Color3.fromRGB(150, 153, 168),
	CodeKeyword = Color3.fromRGB(207, 34, 46),
	CodeString = Color3.fromRGB(10, 48, 105),
	CodeNumber = Color3.fromRGB(5, 80, 174),
	CodeComment = Color3.fromRGB(110, 119, 129),
	CodeFunction = Color3.fromRGB(130, 80, 223),
	CodeProperty = Color3.fromRGB(17, 99, 41),
	CodeBuiltin = Color3.fromRGB(149, 56, 0),
}

return {
	Dark = Dark,
	Light = Light,
}
