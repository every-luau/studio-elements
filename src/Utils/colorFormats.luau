--[=[
	@class colorFormats

	The ways a `ColorPanel` writes a color as three numbers.
]=]

--[=[
	@interface HSV
	@within colorFormats
	.H number
	.S number
	.V number
]=]
export type HSV = { H: number, S: number, V: number }

--[=[
	@interface Format
	@within colorFormats
	.Names { string }
	.Max { number }
	.Decimals number
	.Read (hsv: HSV) -> { number }
	.Write (parts: { number }, hsv: HSV) -> HSV

	`Write` gets the color as it was, for the hue of a gray, which its numbers do
	not hold.
]=]
export type Format = {
	Names: { string },
	Max: { number },
	Decimals: number,
	Read: (hsv: HSV) -> { number },
	Write: (parts: { number }, hsv: HSV) -> HSV,
}

local function toColor(hsv: HSV): Color3
	return Color3.fromHSV(hsv.H, hsv.S, hsv.V)
end

local function fromColor(color: Color3, previous: HSV): HSV
	local h, s, v = color:ToHSV()
	return {
		H = if s == 0 then previous.H else h,
		S = if v == 0 then previous.S else s,
		V = v,
	}
end

local function channels(max: number, decimals: number): Format
	return {
		Names = { "R", "G", "B" },
		Max = { max, max, max },
		Decimals = decimals,
		Read = function(hsv)
			local color = toColor(hsv)
			return { color.R * max, color.G * max, color.B * max }
		end,
		Write = function(parts, hsv)
			return fromColor(Color3.new(parts[1] / max, parts[2] / max, parts[3] / max), hsv)
		end,
	}
end

const colorFormats: { [string]: Format } = {
	RGB = channels(255, 0),
	Color3 = channels(1, 3),
	HSV = {
		Names = { "H", "S", "V" },
		Max = { 360, 100, 100 },
		Decimals = 0,
		Read = function(hsv)
			return { hsv.H * 360, hsv.S * 100, hsv.V * 100 }
		end,
		Write = function(parts)
			return { H = parts[1] / 360, S = parts[2] / 100, V = parts[3] / 100 }
		end,
	},
	HSL = {
		Names = { "H", "S", "L" },
		Max = { 360, 100, 100 },
		Decimals = 0,
		Read = function(hsv)
			local lightness = hsv.V * (1 - hsv.S / 2)
			local room = math.min(lightness, 1 - lightness)
			local saturation = if room <= 0 then 0 else (hsv.V - lightness) / room

			return { hsv.H * 360, saturation * 100, lightness * 100 }
		end,
		Write = function(parts, hsv)
			local lightness = parts[3] / 100
			local value = lightness + parts[2] / 100 * math.min(lightness, 1 - lightness)

			return {
				H = parts[1] / 360,
				S = if value == 0 then hsv.S else 2 * (1 - lightness / value),
				V = value,
			}
		end,
	},
}

return table.freeze(colorFormats)
