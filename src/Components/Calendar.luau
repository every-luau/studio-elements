--[=[
	@class Calendar

	One month of days to pick from. `DatePicker` puts it in a popup.

	```luau
	local release = fluid.source({ Year = 2026, Month = 12, Day = 24 })

	Calendar({
		Value = release,
		Changed = release,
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
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")

const create = fluid.create

const CELL = 26
const COLUMNS = 7
const ROWS = 6
const HEADER_HEIGHT = 26
const WEEKDAY_HEIGHT = 20

const TOTAL_HEIGHT = HEADER_HEIGHT + WEEKDAY_HEIGHT + CELL * ROWS

const WEEKDAYS = { "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su" }
const MONTHS = {
	"January",
	"February",
	"March",
	"April",
	"May",
	"June",
	"July",
	"August",
	"September",
	"October",
	"November",
	"December",
}

--[=[
	@interface Date
	@within Calendar
	.Year number
	.Month number
	.Day number
]=]
export type Date = { Year: number, Month: number, Day: number }

--[=[
	@interface Props
	@within Calendar
	.Value CommonProps.UsedAs<Date?>?
	.Min Date?
	.Max Date?
	.Changed ((date: Date) -> ())?
	.Theme Theme.Palette?

	Weeks start on Monday. Days before `Min` or after `Max` cannot be picked.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Date?>?,
	Min: Date?,
	Max: Date?,
	Changed: ((date: Date) -> ())?,
	Theme: Theme.Palette?,
}

local function toOrder(date: Date): number
	return date.Year * 10000 + date.Month * 100 + date.Day
end

local function getToday(): Date
	local now = os.date("*t")
	return { Year = now.year, Month = now.month, Day = now.day }
end

local function getDate(monthIndex: number, slot: number): Date
	local year = math.floor(monthIndex / 12)
	local month = monthIndex % 12 + 1
	local weekday = os.date("*t", os.time({ year = year, month = month, day = 1, hour = 12 })).wday
	local day = slot - (weekday + 5) % 7
	local resolved = os.date("*t", os.time({ year = year, month = month, day = day, hour = 12 }))

	return { Year = resolved.year, Month = resolved.month, Day = resolved.day }
end

--[=[
	@within Calendar

	@param props Calendar.Props
	@return Frame
]=]
local function Calendar(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local today = getToday()

	local function getValue(): Date?
		return fluid.read(value)
	end

	local function toMonthIndex(date: Date): number
		return date.Year * 12 + date.Month - 1
	end

	local monthIndex = fluid.source(toMonthIndex(fluid.untrack(getValue) or today))

	fluid.effect(function()
		local selected = getValue()
		if selected then
			monthIndex(toMonthIndex(selected))
		end
	end)

	local function isAllowed(date: Date): boolean
		local order = toOrder(date)
		return (not props.Min or order >= toOrder(props.Min)) and (not props.Max or order <= toOrder(props.Max))
	end

	local function MonthButton(direction: number)
		local hovering, bindHover = useHover()

		local fill = useAnimation(function()
			return if hovering() then 0 else 1
		end)

		return create("ImageButton")({
			Name = if direction > 0 then "Next" else "Previous",
			AnchorPoint = Vector2.new(if direction > 0 then 1 else 0, 0),
			Position = UDim2.fromScale(if direction > 0 then 1 else 0, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = fill,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Image = "",
			Activated = function()
				monthIndex(monthIndex() + direction)
			end,
			bindHover,
			corner(),
			create("ImageLabel")({
				Name = "Icon",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				Rotation = if direction > 0 then 0 else 180,
				BackgroundTransparency = 1,
				Image = Icons.ChevronRight,
				ImageColor3 = function()
					return palette().Text
				end,
			}),
		})
	end

	local function DayCell(slot: number)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local date = fluid.derive(function()
			return getDate(monthIndex(), slot)
		end)

		local function isSelected(): boolean
			local selected = getValue()
			return selected ~= nil and toOrder(selected) == toOrder(date())
		end

		local hover = useAnimation(function()
			return if hovering() and isAllowed(date()) then 1 else 0
		end)

		fluid.effect(function()
			setCursor(if hovering() and isAllowed(date()) then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = `Day{slot}`,
			Position = UDim2.new((slot - 1) % COLUMNS / COLUMNS, 0, 0, (slot - 1) // COLUMNS * CELL),
			Size = UDim2.new(1 / COLUMNS, 0, 0, CELL),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				if props.Changed and isAllowed(date()) then
					props.Changed(date())
				end
			end,
			bindHover,
			create("Frame")({
				Name = "Hover",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(CELL - 4, CELL - 4),
				BackgroundColor3 = function()
					return palette().SurfaceHover
				end,
				BackgroundTransparency = function()
					return 1 - hover()
				end,
				BorderSizePixel = 0,
				corner(),
				create("UIStroke")({
					Color = function()
						return palette().Selected
					end,
					Transparency = function()
						return if toOrder(date()) == toOrder(today) then 0 else 1
					end,
				}),
			}),
			create("Frame")({
				Name = "Selection",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(CELL - 4, CELL - 4),
				BackgroundColor3 = function()
					return palette().Accent
				end,
				BorderSizePixel = 0,
				Visible = isSelected,
				corner(),
			}),
			Label({
				Name = "Number",
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					return tostring(date().Day)
				end,
				TextColor = function()
					if isSelected() then
						return Color3.new(1, 1, 1)
					end

					return if toMonthIndex(date()) == monthIndex() then palette().Text else palette().TextMuted
				end,
				TextTransparency = function()
					return if not isAllowed(date()) then 0.7
						elseif toMonthIndex(date()) == monthIndex() then 0
						else 0.45
				end,
				Theme = props.Theme,
			}),
		})
	end

	local weekdays = {}
	for index, weekday in WEEKDAYS do
		table.insert(
			weekdays,
			Label({
				Name = weekday,
				Position = UDim2.new((index - 1) / COLUMNS, 0, 0, HEADER_HEIGHT),
				Size = UDim2.new(1 / COLUMNS, 0, 0, WEEKDAY_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = weekday,
				TextColor = "Muted",
				TextSize = 12,
				Theme = props.Theme,
			})
		)
	end

	local days = {}
	for slot = 1, COLUMNS * ROWS do
		table.insert(days, DayCell(slot))
	end

	return create("Frame")({
		layoutProps(props, "Calendar", UDim2.new(1, 0, 0, TOTAL_HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Label({
				Name = "Month",
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				FontWeight = Enum.FontWeight.SemiBold,
				Text = function()
					local index = monthIndex()
					return `{MONTHS[index % 12 + 1]} {index // 12}`
				end,
				Theme = props.Theme,
			}),
			MonthButton(-1),
			MonthButton(1),
		}),
		weekdays,
		create("Frame")({
			Name = "Days",
			Position = UDim2.fromOffset(0, HEADER_HEIGHT + WEEKDAY_HEIGHT),
			Size = UDim2.new(1, 0, 0, CELL * ROWS),
			BackgroundTransparency = 1,
			days,
		}),
		childrenOf(props),
	})
end

return Calendar
