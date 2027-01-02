--[=[
	@class Panel

	The floating surface behind `Popover`, `Dialog` and `Command`: a bordered,
	shadowed box that hugs its content and fades as one piece. It has no position
	logic of its own.
]=]

const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const clickBlocker = require("@utils/clickBlocker")
const corner = require("@utils/corner")

const create = fluid.create

const SHADOW_OPACITY = 0.4
const SHADOW_FADE = 3

--[=[
	@interface Props
	@within Panel
	.Alpha () -> number
	.Position () -> UDim2
	.AnchorPoint () -> Vector2
	.Render () -> any
	.Width (() -> number?)?
	.Fill ("Surface" | "Background")?
	.Padding number?
	.Spacing number?
	.Active boolean?
	.Hovering ((hovering: boolean) -> ())?
	.Measured ((size: Vector2) -> ())?
	.Theme Theme.Palette?

	`Alpha` fades the panel. `Measured` is told the size of the content.
]=]
export type Props = {
	Alpha: () -> number,
	Position: () -> UDim2,
	AnchorPoint: () -> Vector2,
	Render: () -> any,
	Width: (() -> number?)?,
	Fill: ("Surface" | "Background")?,
	Padding: number?,
	Spacing: number?,
	Active: boolean?,
	Hovering: ((hovering: boolean) -> ())?,
	Measured: ((size: Vector2) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Panel

	@param props Panel.Props
	@return Frame
]=]
local function Panel(props: Props)
	local palette = usePalette(props.Theme)

	local contentSize = fluid.source(Vector2.zero)
	local padding = UDim.new(0, props.Padding or 0)

	local function alpha(): number
		return math.clamp(props.Alpha(), 0, 1)
	end

	local function measure(size: Vector2)
		contentSize(size)

		if props.Measured then
			props.Measured(size)
		end
	end

	return create("Frame")({
		Name = "Panel",
		ZIndex = 2,
		Active = props.Active ~= false,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = function()
			local size = contentSize()
			return UDim2.fromOffset(size.X, size.Y)
		end,
		BackgroundTransparency = 1,
		MouseEnter = function()
			if props.Hovering then
				props.Hovering(true)
			end
		end,
		MouseLeave = function()
			if props.Hovering then
				props.Hovering(false)
			end
		end,
		corner(),
		if props.Active ~= false then clickBlocker() else nil,
		create("UIShadow")({
			BlurRadius = UDim.new(0, 16),
			Offset = UDim2.fromOffset(0, 6),
			Color = Color3.new(),
			Transparency = function()
				return 1 - SHADOW_OPACITY * alpha() ^ SHADOW_FADE
			end,
		}),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = function()
				return palette().Border
			end,
			Transparency = function()
				return 1 - alpha()
			end,
		}),
		create("CanvasGroup")({
			Name = "Clip",
			Size = UDim2.fromScale(1, 1),
			BorderSizePixel = 0,
			BackgroundColor3 = function()
				return if props.Fill == "Background" then palette().Background else palette().Surface
			end,
			GroupTransparency = function()
				return 1 - alpha()
			end,
			corner(),
			create("Frame")({
				Name = "Content",
				BackgroundTransparency = 1,
				AutomaticSize = if props.Width then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY,
				Size = function()
					return UDim2.fromOffset(if props.Width then props.Width() or 0 else 0, 0)
				end,
				fluid.changed("AbsoluteSize", measure),
				create("UIPadding")({
					PaddingTop = padding,
					PaddingBottom = padding,
					PaddingLeft = padding,
					PaddingRight = padding,
				}),
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, props.Spacing or Constants.Spacing),
				}),
				props.Render(),
			}),
		}),
	})
end

return Panel
