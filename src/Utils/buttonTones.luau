--[=[
	@class buttonTones
	@ignore

	The colors of the palette that `Button` and `ButtonGroup` paint with.
]=]
export type Variant = "Default" | "Primary" | "Danger"

export type Tones = {
	Fill: string,
	Hover: string,
	Pressed: string,
	Border: string,
}

const VARIANTS: { [Variant]: Tones } = {
	Default = { Fill = "Surface", Hover = "SurfaceHover", Pressed = "SurfacePressed", Border = "Border" },
	Primary = { Fill = "Accent", Hover = "AccentHover", Pressed = "AccentPressed", Border = "AccentPressed" },
	Danger = { Fill = "Surface", Hover = "SurfaceHover", Pressed = "SurfacePressed", Border = "Border" },
}

return table.freeze(VARIANTS)
