--[=[
	@class MenuButton

	Full-width row that leads somewhere: an icon, a title over a description, a
	count and an arrow. A menu made of these is the home page of ScriptingPlus.

	```luau
	MenuButton({
		Icon = "gear",
		Text = "Auto-complete",
		Description = "Customize basic settings for auto-complete",
		Count = "9 settings",
		Activated = openAutocomplete,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const usePress = require("@hooks/usePress")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const HEIGHT = 48
const COMPACT_HEIGHT = 30
const ICON_SIZE = 20
const ARROW_SIZE = 16
const RIGHT_ROOM = 110
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within MenuButton
	.Text CommonProps.UsedAs<string>
	.Description CommonProps.UsedAs<string>?
	.Icon resolveIcon.IconLike?
	.Count CommonProps.UsedAs<string>?
	.Arrow boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated (() -> ())?
	.Theme Theme.Palette?

	48 pixels tall with a `Description`, 30 without. `Arrow` defaults to `true`.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>,
	Description: CommonProps.UsedAs<string>?,
	Icon: resolveIcon.IconLike?,
	Count: CommonProps.UsedAs<string>?,
	Arrow: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: (() -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within MenuButton

	@param props MenuButton.Props
	@return TextButton
]=]
local function MenuButton(props: Props)
	local palette = usePalette(props.Theme)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local pressed, bindPress = usePress()
	local setCursor = useCursor()

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isHovered(): boolean
		return hovering() and not isDisabled()
	end

	local fill = useAnimation(function()
		return if isHovered() and pressed() then palette().SurfacePressed
			elseif isHovered() then palette().SurfaceHover
			else palette().Surface
	end)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	local arrowColor = useAnimation(function()
		return if isHovered() then palette().Text else palette().TextMuted
	end)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	local left = if props.Icon then 46 else 12
	local hasArrow = props.Arrow ~= false
	local right = if props.Count then RIGHT_ROOM else 40

	return create("TextButton")({
		layoutProps(props, "MenuButton", UDim2.new(1, 0, 0, if props.Description then HEIGHT else COMPACT_HEIGHT)),
		BackgroundColor3 = fill,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Active = function()
			return not isDisabled()
		end,
		Activated = function()
			if props.Activated and not isDisabled() then
				props.Activated()
			end
		end,
		bindHover,
		bindPress,
		corner(),
		create("UIStroke")({
			Color = function()
				return palette().Border
			end,
			Transparency = transparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("Frame")({
			Name = "Content",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			if props.Icon then Icon({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, 14 + ICON_SIZE / 2, 0.5, 0),
					Icon = props.Icon,
					IconSize = ICON_SIZE,
					Transparency = transparency,
					Theme = props.Theme,
				})
				else nil,
			Label({
				Name = "Title",
				Position = if props.Description then UDim2.fromOffset(left, 7) else UDim2.fromOffset(left, 0),
				Size = if props.Description then UDim2.new(1, -left - right, 0, 17)
					else UDim2.new(1, -left - right, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = props.Text,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextTransparency = transparency,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			if props.Description then Label({
					Name = "Description",
					Position = UDim2.fromOffset(left, 24),
					Size = UDim2.new(1, -left - right, 0, 17),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = props.Description,
					TextColor = "Muted",
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextTransparency = transparency,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				})
				else nil,
			if props.Count then Label({
					Name = "Count",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, if hasArrow then -32 else -12, 0, 0),
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					Text = props.Count,
					TextColor = "Muted",
					TextTransparency = transparency,
					Theme = props.Theme,
				})
				else nil,
			if hasArrow then create("ImageLabel")({
					Name = "Arrow",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
					BackgroundTransparency = 1,
					Image = Icons.ChevronRight,
					ImageColor3 = arrowColor,
					ImageTransparency = transparency,
				})
				else nil,
		}),
		childrenOf(props),
	})
end

return MenuButton
