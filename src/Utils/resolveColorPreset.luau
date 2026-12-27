const Theme = require("@config/Theme")

export type ColorPreset = "Title" | "Muted" | "Accent" | "Success" | "Warning" | "Error" | "Border"

-- The preset every unrecognized/absent `color` falls back to.
const DEFAULT_PRESET: ColorPreset = "Title"

const COLOR_PRESETS: { [ColorPreset]: string } = {
	Title = "Text",
	Muted = "TextMuted",
	Accent = "Accent",
	Success = "Success",
	Warning = "Warning",
	Error = "Error",
	Border = "Border",
}

--[=[
	@class resolveColorPreset
]=]

--[=[
	@within resolveColorPreset

	Resolves a `ColorPreset` name against a `Theme.Palette`; a raw `Color3`
	passes through unchanged. Falls back to "Title" when `color` is nil or
	an unrecognized preset name. "Title" is this library's (and
	ScriptingPlus's) name for the primary text color, mapped to
	`Theme.Palette.Text`.

	@param palette Theme.Palette
	@param color Color3 | ColorPreset | nil
	@return Color3
]=]
local function resolveColorPreset(palette: Theme.Palette, color: (Color3 | ColorPreset)?): Color3
	if typeof(color) == "Color3" then
		return color
	end

	local field = COLOR_PRESETS[color :: ColorPreset] or COLOR_PRESETS[DEFAULT_PRESET]
	return (palette :: any)[field]
end

return resolveColorPreset
