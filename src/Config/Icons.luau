--[=[
	@class Icons

	Glyphs shipped with Studio, the same ones ScriptingPlus uses. They are all
	white, so they take whatever `ImageColor3` a component gives them.
]=]

const STUDIO = "rbxasset://studio_svg_textures"

--[=[
	@interface Icons
	@within Icons
	.Check string
	.Close string
	.Plus string
	.Search string
	.Filter string
	.Clock string
	.Copy string
	.Refresh string
	.More string
	.Error string
	.Info string
	.Warning string
	.Settings string
	.Delete string
	.CaretDown string
	.ChevronRight string
	.ChevronUp string
	.ChevronDown string

	`CaretDown` is the filled triangle of sections and dropdowns. The `Chevron`
	ones are outlined arrows.
]=]
return table.freeze({
	Check = `{STUDIO}/Shared/Ribbon/Dark/Standard/Checkmark@2x.png`,
	Close = `{STUDIO}/Shared/Navigation/Dark/Standard/CloseWidget@2x.png`,
	Plus = `{STUDIO}/Shared/Navigation/Dark/Standard/AddNoBorder@2x.png`,
	Filter = `{STUDIO}/Shared/Utility/Dark/Standard/Filter@2x.png`,
	Clock = `{STUDIO}/Shared/Utility/Dark/Standard/Recent@2x.png`,
	Copy = `{STUDIO}/Shared/Clipboard/Dark/Standard/Copy@2x.png`,
	Refresh = `{STUDIO}/Lua/FileSync/Dark/Standard/Refresh@2x.png`,
	More = `{STUDIO}/Shared/Navigation/Dark/Standard/More@2x.png`,
	Error = `{STUDIO}/Shared/Alerts/Dark/Standard/Error@2x.png`,
	Search = "rbxasset://textures/ui/SearchIcon.png",
	Info = `{STUDIO}/Lua/FileSync/Dark/Standard/Info.png`,
	Warning = `{STUDIO}/Shared/Alerts/Dark/Standard/Warning@2x.png`,
	Settings = `{STUDIO}/Shared/Navigation/Dark/Standard/Settings@2x.png`,
	Delete = `{STUDIO}/Shared/Ribbon/Dark/Standard/RibbonDeleteSmall@2x.png`,
	CaretDown = `{STUDIO}/Shared/Navigation/Dark/Standard/ArrowDown@2x.png`,
	ChevronRight = `{STUDIO}/Shared/Ribbon/Dark/Standard/ArrowRightOutline@2x.png`,
	ChevronUp = `{STUDIO}/Shared/Ribbon/Dark/Standard/ArrowUpOutline@2x.png`,
	ChevronDown = `{STUDIO}/Shared/Ribbon/Dark/Standard/ArrowDownOutline@2x.png`,
})
