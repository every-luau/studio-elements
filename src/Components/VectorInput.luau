--[=[
	@class VectorInput

	Editor for a Vector2, a Vector3, a UDim or a UDim2 on one line, written as Studio
	does: `0, 4, 0` or `{1, -16}, {0, 24}`. `PropertyGrid` uses it.

	```luau
	local offset = fluid.source(Vector3.new(0, 4, 0))

	VectorInput({ Value = offset, Changed = offset })
	```

	Each part takes a calculation, such as `0, 16*2, +=5`. On a vector, a single number
	or calculation applies to every axis: `5` or `*=2`. The code of a value can be
	pasted too: `Vector3.new(0, 4, 0)`.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const evaluate = require("@utils/evaluate")
const formatNumber = require("@utils/formatNumber")
const numericCodecs = require("@utils/numericCodecs")
const resolveProp = require("@utils/resolveProp")

const Input = require("@components/Input")

const DEFAULT_DECIMALS = 3

--[=[
	@interface Props
	@within VectorInput
	.Value CommonProps.UsedAs<numericCodecs.NumericValue>
	.Min number?
	.Max number?
	.Decimals number?
	.Mixed ((index: number) -> boolean)?
	.Leading any
	.Trailing any
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.PartsChanged ((change: (parts: { number }) -> { number }) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	The kind of value is read when the component is built and must not change
	afterwards. `Decimals` defaults to 3.

	To edit several values at once, `Mixed` tells which parts differ. They show a
	dash, and a dash that stays leaves the part of each value as it is. Then
	`PartsChanged` replaces `Changed`: apply its `change` to the parts of each value.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<numericCodecs.NumericValue>,
	Min: number?,
	Max: number?,
	Decimals: number?,
	Mixed: ((index: number) -> boolean)?,
	Leading: any,
	Trailing: any,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	PartsChanged: ((change: (parts: { number }) -> { number }) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

local function trim(text: string): string
	return string.match(text, "^%s*(.-)%s*$") :: string
end

local function split(text: string): { string }
	local arguments = string.match(text, "^%s*[%a][%w]*%.new%s*%((.*)%)%s*$")
	local pieces = string.split(string.gsub(arguments or text, "[{}]", ""), ",")

	for index, piece in pieces do
		pieces[index] = trim(piece)
	end

	return pieces
end

--[=[
	@within VectorInput

	@param props VectorInput.Props
	@return Frame
]=]
local function VectorInput(props: Props)
	local value = resolveProp(props.Value) :: any
	local decimals = props.Decimals or DEFAULT_DECIMALS

	local kind = typeof(
		fluid.untrack(function()
			return fluid.read(value)
		end)
	)

	local codec = numericCodecs[kind] or error(`VectorInput cannot edit a {kind}`, 2)
	local count = #codec.Names
	local isVector = kind == "Vector2" or kind == "Vector3"

	local function getTexts(): { string }
		local texts: { string } = {}
		for index, part in codec.Unpack(fluid.read(value)) do
			local isMixed = props.Mixed ~= nil and props.Mixed(index)
			texts[index] = if isMixed then Constants.MixedText else formatNumber(part, decimals)
		end

		return texts
	end

	local function getText(): string
		return string.format(codec.Format, table.unpack(getTexts()))
	end

	local function getPieces(text: string): { string }?
		local pieces = split(text)
		if #pieces == 1 and isVector then
			return table.create(count, pieces[1])
		end

		return if #pieces == count then pieces else nil
	end

	local function apply(pieces: { string }, parts: { number }): { number }?
		local texts = getTexts()
		local nextParts: { number } = {}

		for index, piece in pieces do
			if piece == texts[index] or piece == Constants.MixedText then
				nextParts[index] = parts[index]
				continue
			end

			local result = evaluate(piece, parts[index])
			if not result then
				return nil
			end

			local power = if codec.Whole[index] then 1 else 10 ^ decimals
			nextParts[index] = math.clamp(
				math.round(result * power) / power,
				props.Min or -math.huge,
				props.Max or math.huge
			)
		end

		return nextParts
	end

	return Input(
		{
			Name = props.Name or "VectorInput",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Leading = props.Leading,
			Trailing = props.Trailing,
			Bare = props.Bare,
			Disabled = props.Disabled,
			SelectOnFocus = true,
			Value = getText,
			Validate = function(text: string)
				local pieces = getPieces(text)
				return pieces ~= nil and apply(pieces, codec.Unpack(fluid.read(value))) ~= nil
			end,
			Committed = function(text: string)
				local pieces = getPieces(text)
				if text == getText() or not pieces then
					return
				end

				if props.PartsChanged then
					props.PartsChanged(function(parts)
						return apply(pieces, parts) or parts
					end)
				elseif props.Changed then
					local parts = codec.Unpack(fluid.read(value))
					props.Changed(codec.Pack(apply(pieces, parts) or parts))
				end
			end,
			Ref = props.Ref,
			Theme = props.Theme,
			childrenOf(props),
		} :: any
	)
end

return VectorInput
