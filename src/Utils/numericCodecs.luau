--[=[
	@class numericCodecs

	How each kind of value a `NumericInput` edits splits into numbers, by its
	`typeof`.
]=]

export type NumericValue = number | Vector2 | Vector3 | UDim | UDim2

--[=[
	@interface Codec
	@within numericCodecs
	.Labels { string }
	.Names { string }
	.Format string
	.Whole { [number]: true }
	.Unpack (value: any) -> { number }
	.Pack (parts: { number }) -> NumericValue

	`Labels` are the letters inside the fields and `Names` the ones of the rows
	when a property is unfolded. `Format` writes the whole value on one line, as
	Studio does. `Whole` marks the parts that have no decimals.
]=]
export type Codec = {
	Labels: { string },
	Names: { string },
	Format: string,
	Whole: { [number]: true },
	Unpack: (value: any) -> { number },
	Pack: (parts: { number }) -> NumericValue,
}

const numericCodecs: { [string]: Codec } = {
	number = {
		Labels = { "" },
		Names = { "" },
		Format = "%s",
		Whole = {},
		Unpack = function(value: number)
			return { value }
		end,
		Pack = function(parts)
			return parts[1]
		end,
	},
	Vector2 = {
		Labels = { "X", "Y" },
		Names = { "X", "Y" },
		Format = "%s, %s",
		Whole = {},
		Unpack = function(value: Vector2)
			return { value.X, value.Y }
		end,
		Pack = function(parts)
			return Vector2.new(parts[1], parts[2])
		end,
	},
	Vector3 = {
		Labels = { "X", "Y", "Z" },
		Names = { "X", "Y", "Z" },
		Format = "%s, %s, %s",
		Whole = {},
		Unpack = function(value: Vector3)
			return { value.X, value.Y, value.Z }
		end,
		Pack = function(parts)
			return Vector3.new(parts[1], parts[2], parts[3])
		end,
	},
	UDim = {
		Labels = { "", "" },
		Names = { "Scale", "Offset" },
		Format = "%s, %s",
		Whole = { [2] = true },
		Unpack = function(value: UDim)
			return { value.Scale, value.Offset }
		end,
		Pack = function(parts)
			return UDim.new(parts[1], parts[2])
		end,
	},
	UDim2 = {
		Labels = { "X", "", "Y", "" },
		Names = { "X Scale", "X Offset", "Y Scale", "Y Offset" },
		Format = "{%s, %s}, {%s, %s}",
		Whole = { [2] = true, [4] = true },
		Unpack = function(value: UDim2)
			return { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset }
		end,
		Pack = function(parts)
			return UDim2.new(parts[1], parts[2], parts[3], parts[4])
		end,
	},
}

return table.freeze(numericCodecs)
