--[=[
	@class Icon

	One of the icons Studio ships with, by its name, or any image. The `Icon` prop
	of the other components takes the same values.

	```lua
	Icon({ Icon = "trash-can" })
	Icon({ Icon = "star-filled", Color = "Accent", IconSize = 24 })
	Icon({ Icon = "rbxassetid://18786011824" })
	```

	The `Icon` story shows every name.
]=]

const fluid = require("@pkg/fluid")

const BuilderIcons = require("@config/BuilderIcons")
const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const create = fluid.create

const ICON_SIZE = 16

--[=[
	@interface Props
	@within Icon
	.Icon CommonProps.UsedAs<resolveIcon.IconLike?>
	.IconSize CommonProps.UsedAs<number>?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Transparency CommonProps.UsedAs<number>?
	.Rotation CommonProps.UsedAs<number>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`, without `Size`: `IconSize` (defaults to 16)
	is the side of the square, in pixels. `Color` has no effect on an image that
	keeps its own colors.
]=]
export type Props = CommonProps.CommonProps & {
	Icon: CommonProps.UsedAs<resolveIcon.IconLike?>,
	IconSize: CommonProps.UsedAs<number>?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Transparency: CommonProps.UsedAs<number>?,
	Rotation: CommonProps.UsedAs<number>?,
	Theme: Theme.Palette?,
}

--[=[
	@within Icon

	@param props Icon.Props
	@return Frame
]=]
local function Icon(props: Props)
	local palette = usePalette(props.Theme)

	local iconProp = resolveProp(props.Icon) :: any
	local iconSize = resolveProp(props.IconSize)
	local color = resolveProp(props.Color)
	local transparency = resolveProp(props.Transparency)

	local dynamic = type(iconProp) == "function"
	local initial = if dynamic then nil else resolveIcon(iconProp)

	local icon = if dynamic then fluid.derive(function()
			return resolveIcon(fluid.read(iconProp))
		end)
		else function()
			return initial
		end

	local function getSize(): number
		return fluid.read(iconSize) or ICON_SIZE
	end

	local function getColor(): Color3
		return resolveColorPreset(palette(), fluid.read(color) :: any)
	end

	local function getTransparency(): number
		return fluid.read(transparency) or 0
	end

	local function Glyph()
		return create("TextLabel")({
			Name = "Glyph",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = function()
				local current = icon()
				return if current and current.Filled then BuilderIcons.Filled else BuilderIcons.Regular
			end,
			Text = function()
				local current = icon()
				return current and current.Glyph or ""
			end,
			TextSize = getSize,
			TextColor3 = getColor,
			TextTransparency = getTransparency,
		})
	end

	local function Picture()
		return create("ImageLabel")({
			Name = "Image",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = function()
				local current = icon()
				return if current then current.Image else ""
			end,
			ImageRectOffset = function()
				local current = icon()
				return if current then current.ImageRectOffset else Vector2.zero
			end,
			ImageRectSize = function()
				local current = icon()
				return if current then current.ImageRectSize else Vector2.zero
			end,
			ImageColor3 = function()
				local current = icon()
				return if current and not current.Tinted then Color3.new(1, 1, 1) else getColor()
			end,
			ImageTransparency = getTransparency,
		})
	end

	return create("Frame")({
		layoutProps(props, "Icon"),
		Size = function()
			return UDim2.fromOffset(getSize(), getSize())
		end,
		Rotation = resolveProp(props.Rotation),
		BackgroundTransparency = 1,
		if dynamic or (initial and initial.Glyph) then Glyph() else nil,
		if dynamic or (initial and not initial.Glyph) then Picture() else nil,
		childrenOf(props),
	})
end

return Icon
