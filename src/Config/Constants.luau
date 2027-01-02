--[=[
	@class Constants

	Values read from in various components. These can be used to, for
	example, match the appearance of custom components with components from
	this library.

	The table returned by this module is read-only. It is not a config.
]=]
local Constants = {}

--[=[
	@within Constants
	@prop Font Enum.Font

	The default font for text.
]=]
Constants.Font = Enum.Font.SourceSans

--[=[
	@within Constants
	@prop FontWeight Enum.FontWeight

	The default font weight for text. Enum.Font family members like
	SourceSans don't carry a separate weight axis, so this only takes effect
	where a component builds a `Font` (FontFace) from `Constants.Font` and
	this weight together - see Components/Label.
]=]
Constants.FontWeight = Enum.FontWeight.Regular

--[=[
	@within Constants
	@prop TextSize number

	The default size for text.
]=]
Constants.TextSize = 14

--[=[
	@within Constants
	@prop Padding number

	The default padding around a Background's contents.
]=]
Constants.Padding = 16

--[=[
	@within Constants
	@prop Spacing number

	The default spacing between a Background's direct children.
]=]
Constants.Spacing = 8

--[=[
	@within Constants
	@prop CornerRadius number

	The corner radius of cards, buttons, fields and popups.
]=]
Constants.CornerRadius = 3

--[=[
	@within Constants
	@prop MonoFont Enum.Font

	The font for values that line up in columns: numbers, hex codes, shortcuts.
]=]
Constants.MonoFont = Enum.Font.RobotoMono

--[=[
	@within Constants
	@prop RowHeight number

	The height of a property row: a 24px cell and the 1px line under it.
]=]
Constants.RowHeight = 25

--[=[
	@within Constants
	@prop MixedText string

	What a field shows when the things it edits do not have the same value.
]=]
Constants.MixedText = "\u{2014}"

--[=[
	@within Constants
	@prop ControlHeight number

	The height of a field: text box, dropdown, tab.
]=]
Constants.ControlHeight = 24

--[=[
	@within Constants
	@prop ToolbarHeight number

	The height of a `Toolbar`, to place what goes under it.
]=]
Constants.ToolbarHeight = 35

--[=[
	@prop KeepsPress string
	@within Constants

	The attribute of a button that uses the press itself, such as a stepper held down.
	A list does not follow the pointer from it.
]=]
Constants.KeepsPress = "KeepsPress"

--[=[
	@within Constants
	@prop InfoIcon string

	The info glyph ScriptingPlus pins to the right of a property name, and
	the image `Property` expects for its `Info` prop. A white Studio SVG, so
	it takes whatever `ImageColor3` the component tints it with and reads
	correctly in both themes.
]=]
Constants.InfoIcon = "rbxasset://studio_svg_textures/Lua/FileSync/Dark/Standard/Info.png"

--[=[
	@within Constants
	@prop ChevronIcon string

	The navigation chevron ScriptingPlus points at a section header, and the
	image `Section` rotates a quarter turn when its group folds away. Also a
	white Studio SVG, so it takes the tint the component gives it.
]=]
Constants.ChevronIcon = "rbxasset://studio_svg_textures/Shared/Navigation/Dark/Standard/ArrowDown.png"

return table.freeze(Constants)
