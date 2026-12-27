--[=[
	@class Badge

	Small label for a status, a count or a tag. A pill with a soft tint and no
	border, so that it never looks like something to press.

	```luau
	Badge({ Text = "New", Variant = "Accent" })
	Badge({ Text = "Live", Variant = "Success", Dot = true, Pulse = true })
	Badge({ Text = 3, Variant = "Danger", Appearance = "Solid" })
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useFrame = require("@hooks/useFrame")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const HEIGHT = 18
const PADDING = 7
const GAP = 4
const DOT_SIZE = 6
const ICON_SIZE = 12
const REMOVE_SIZE = 12
const PULSE_DURATION = 1.4
const SOFT_TINT = 0.2
const BORDER_TINT = 0.5
const BRIGHT = 0.6

export type Variant = "Default" | "Accent" | "Success" | "Warning" | "Danger"
export type Appearance = "Soft" | "Solid" | "Outline"

const TINTS: { [Variant]: string } = {
	Accent = "Accent",
	Success = "Success",
	Warning = "Warning",
	Danger = "Error",
}

--[=[
	@interface Props
	@within Badge
	.Text CommonProps.UsedAs<string | number>
	.Variant CommonProps.UsedAs<Variant>?
	.Appearance CommonProps.UsedAs<Appearance>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.Dot boolean?
	.Pulse CommonProps.UsedAs<boolean>?
	.Removed (() -> ())?
	.Theme Theme.Palette?

	`Variant` is the color: "Default", "Accent", "Success", "Warning" or "Danger".
	`Appearance` is how loud it is: "Soft" (the default), "Solid" for what has to be
	seen first, "Outline" for what can be missed.

	`Dot` puts a dot of that color before the text, and `Pulse` makes it beat, for
	something live. With `Removed`, the badge ends with a cross that calls it.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string | number>,
	Variant: CommonProps.UsedAs<Variant>?,
	Appearance: CommonProps.UsedAs<Appearance>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	Dot: boolean?,
	Pulse: CommonProps.UsedAs<boolean>?,
	Removed: (() -> ())?,
	Theme: Theme.Palette?,
}

local function getBrightness(color: Color3): number
	return color.R * 0.299 + color.G * 0.587 + color.B * 0.114
end

--[=[
	@within Badge

	@param props Badge.Props
	@return Frame
]=]
local function Badge(props: Props)
	local palette = usePalette(props.Theme)

	local text = resolveProp(props.Text)
	local variant = resolveProp(props.Variant)
	local appearance = resolveProp(props.Appearance)
	local pulse = resolveProp(props.Pulse)
	local clock = fluid.source(0)

	local function getTint(): Color3?
		local field = TINTS[fluid.read(variant) or "Default"]
		return if field then (palette() :: any)[field] else nil
	end

	local function is(name: Appearance): boolean
		return (fluid.read(appearance) or "Soft") == name
	end

	local fill = useAnimation(
		function()
			local tint = getTint()

			if is("Solid") then
				return tint or palette().Text
			end

			return if tint then palette().Background:Lerp(tint, SOFT_TINT) else palette().SurfacePressed
		end,
		Motion.Smooth
	)

	local border = useAnimation(
		function()
			local tint = getTint()
			return if tint then palette().Background:Lerp(tint, BORDER_TINT) else palette().SurfacePressed
		end,
		Motion.Smooth
	)

	local textColor = useAnimation(
		function()
			local tint = getTint()

			if is("Solid") then
				local isBright = getBrightness(tint or palette().Text) > BRIGHT
				return if isBright then Theme.Dark.Background else Color3.new(1, 1, 1)
			end

			return if tint then tint:Lerp(palette().Text, 0.3) else palette().Text
		end,
		Motion.Smooth
	)

	local function getDotColor(): Color3
		return if is("Solid") then textColor() else getTint() or palette().TextMuted
	end

	useFrame(
		function()
			return fluid.read(pulse) == true
		end,
		function(deltaTime)
			clock((clock() + deltaTime / PULSE_DURATION) % 1)
		end
	)

	local function Dot()
		return create("Frame")({
			Name = "Dot",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(DOT_SIZE, DOT_SIZE),
			BackgroundColor3 = getDotColor,
			BorderSizePixel = 0,
			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("Frame")({
				Name = "Pulse",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = function()
					return UDim2.fromScale(1 + clock() * 1.4, 1 + clock() * 1.4)
				end,
				BackgroundColor3 = getDotColor,
				BackgroundTransparency = function()
					return 0.4 + clock() * 0.6
				end,
				BorderSizePixel = 0,
				Visible = function()
					return fluid.read(pulse) == true
				end,
				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			}),
		})
	end

	local function RemoveButton(removed: () -> ())
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local fade = useAnimation(function()
			return if hovering() then 0 else 0.4
		end)

		fluid.effect(function()
			setCursor(if hovering() then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = "Remove",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(REMOVE_SIZE, REMOVE_SIZE),
			BackgroundTransparency = 1,
			Text = "",
			Activated = removed,
			bindHover,
			Icon({
				Icon = "x",
				IconSize = REMOVE_SIZE,
				Color = textColor,
				Transparency = fade,
				Theme = props.Theme,
			}),
		})
	end

	return create("Frame")({
		layoutProps(props, "Badge", UDim2.fromOffset(HEIGHT, HEIGHT)),
		AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		BackgroundColor3 = fill,
		BackgroundTransparency = function()
			return if is("Outline") then 1 else 0
		end,
		BorderSizePixel = 0,
		create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
		create("UIStroke")({
			Color = border,
			Transparency = function()
				return if is("Outline") then 0 else 1
			end,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
		}),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, if props.Icon then PADDING - 2 else PADDING),
			PaddingRight = UDim.new(0, if props.Removed then PADDING - 3 else PADDING),
		}),
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, GAP),
		}),
		if props.Dot then Dot() else nil,
		if props.Icon then Icon({
				LayoutOrder = 1,
				Icon = props.Icon,
				IconSize = ICON_SIZE,
				Color = textColor,
				Theme = props.Theme,
			})
			else nil,
		create("Frame")({
			Name = "TextSlot",
			LayoutOrder = 2,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Label({
				Name = "Text",
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = function()
					return tostring(fluid.read(text) or "")
				end,
				TextSize = Constants.TextSize - 1,
				FontWeight = Enum.FontWeight.SemiBold,
				TextColor = textColor,
				Theme = props.Theme,
			}),
		}),
		if props.Removed then RemoveButton(props.Removed) else nil,
		childrenOf(props),
	})
end

return Badge
