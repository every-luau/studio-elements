--[=[
	@class IconGrid

	Every icon of the Studio font in a scrolling grid, to pick one or to find its
	name. `IconPicker` opens it from a field.

	```lua
	IconGrid({
		Value = icon,
		Changed = icon,
		Query = search,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const BuilderIcons = require("@config/BuilderIcons")
const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useCursor = require("@hooks/useCursor")
const useFade = require("@hooks/useFade")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Tooltip = require("@components/Tooltip")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const CELL_SIZE = 32
const ICON_SIZE = 20
const CELL_GAP = 2
const SCROLLBAR_ROOM = 12

--[=[
	@interface Props
	@within IconGrid
	.Value CommonProps.UsedAs<string?>?
	.Changed ((name: string) -> ())?
	.Query CommonProps.UsedAs<string>?
	.Filled CommonProps.UsedAs<boolean>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Query` keeps the names that contain every
	word of it. `Filled` shows the filled icons, and `Changed` then gives names that
	end in "-filled".
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string?>?,
	Changed: ((name: string) -> ())?,
	Query: CommonProps.UsedAs<string>?,
	Filled: CommonProps.UsedAs<boolean>?,
	Theme: Theme.Palette?,
}

local function matches(name: string, query: string): boolean
	for word in string.gmatch(query, "[^%s%-]+") do
		if not string.find(name, word, 1, true) then
			return false
		end
	end

	return true
end

--[=[
	@within IconGrid

	@param props IconGrid.Props
	@return Frame
]=]
local function IconGrid(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local query = resolveProp(props.Query)
	local filled = resolveProp(props.Filled)
	local width = fluid.source(0)

	local columns = fluid.derive(function()
		return math.max((width() - SCROLLBAR_ROOM) // CELL_SIZE, 1)
	end)

	local slots = fluid.derive(function()
		local list: { number } = {}
		for column = 1, columns() do
			list[column] = column
		end

		return list
	end)

	local rows = fluid.derive(function()
		local search = string.lower(fluid.read(query) or "")
		local suffix = if fluid.read(filled) then "-filled" else ""
		local count = columns()

		local result: { { string } } = {}
		local row: { string } = {}

		for _, name in BuilderIcons.Names do
			if not matches(name, search) then
				continue
			end

			if #row == 0 then
				table.insert(result, row)
			end

			table.insert(row, name .. suffix)

			if #row == count then
				row = {}
			end
		end

		return result
	end)

	local function Cell(getRow: () -> { string }?, column: number)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local function getName(): string?
			local row = getRow()
			return if row then row[column] else nil
		end

		local function isSelected(): boolean
			local name = getName()
			return name ~= nil and fluid.read(value) == name
		end

		local hoverFade = useFade(hovering, getName)
		local selectedFade = useFade(isSelected, getName)

		fluid.effect(function()
			setCursor(if hovering() and getName() then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = "Cell",
			Position = UDim2.fromOffset((column - 1) * CELL_SIZE + CELL_GAP / 2, CELL_GAP / 2),
			Size = UDim2.fromOffset(CELL_SIZE - CELL_GAP, CELL_SIZE - CELL_GAP),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = function()
				return 1 - math.max(hoverFade(), selectedFade())
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Visible = function()
				return getName() ~= nil
			end,
			Activated = function()
				local name = getName()
				if name and props.Changed then
					props.Changed(name)
				end
			end,
			bindHover,
			corner(),
			create("UIStroke")({
				Color = function()
					return palette().Selected
				end,
				Transparency = function()
					return 1 - selectedFade()
				end,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			}),
			Icon({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Icon = getName,
				IconSize = ICON_SIZE,
				Theme = props.Theme,
			}),
			Tooltip({
				Text = function()
					return getName() or ""
				end,
				Theme = props.Theme,
			}),
		})
	end

	return create("Frame")({
		layoutProps(props, "IconGrid", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				width(size.X)
			end
		),
		VirtualList(
			{
				Items = rows,
				RowHeight = CELL_SIZE,
				EmptyText = "No icon with this name",
				Theme = props.Theme,
				Render = function(getRow)
					return forValues(
						slots,
						function(column)
							return Cell(getRow, column)
						end
					)
				end,
			} :: any
		),
		childrenOf(props),
	})
end

return IconGrid
