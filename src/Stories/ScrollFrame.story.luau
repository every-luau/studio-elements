const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const ScrollFrame = require("@components/ScrollFrame")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const GRID_SIZE = 20
const CELL_WIDTH = 50
const CELL_HEIGHT = 50
const CELL_PADDING = 4

const ROW_HEIGHT = 32
const RESIZE_FRAME_HEIGHT = 200

local function gridExtent(size: number): Vector2
	return Vector2.new(size * CELL_WIDTH + (size - 1) * CELL_PADDING, size * CELL_HEIGHT + (size - 1) * CELL_PADDING)
end

return liquid.createFluidStory({
	controls = {
		GridSize = uiLabs.Slider(GRID_SIZE, 2, 30, 1),
		ScrollBarThickness = uiLabs.Slider(6, 2, 14, 1),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Name = "Examples",
					Size = UDim2.fromOffset(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						Padding = UDim.new(0, 24),
					}),
					create("Frame")({
						Name = "GridExample",
						LayoutOrder = 1,
						Size = UDim2.fromOffset(0, 0),
						AutomaticSize = Enum.AutomaticSize.XY,
						BackgroundTransparency = 1,
						create("UIListLayout")({
							SortOrder = Enum.SortOrder.LayoutOrder,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							Padding = UDim.new(0, 8),
						}),
						ScrollFrame({
							LayoutOrder = 1,
							MaxSize = UDim2.fromOffset(260, 260),
							ScrollingDirection = "XY",
							ScrollBarThickness = props.controls.ScrollBarThickness,
							create("Frame")({
								Name = "Grid",
								BackgroundTransparency = 1,
								Size = function()
									local extent = gridExtent(fluid.read(props.controls.GridSize))
									return UDim2.fromOffset(extent.X, extent.Y)
								end,
								create("UIGridLayout")({
									CellSize = UDim2.fromOffset(CELL_WIDTH, CELL_HEIGHT),
									CellPadding = UDim2.fromOffset(CELL_PADDING, CELL_PADDING),
									SortOrder = Enum.SortOrder.LayoutOrder,
									FillDirectionMaxCells = function()
										return fluid.read(props.controls.GridSize)
									end,
								}),
								liquid.forRange(
									function(index)
										local size = fluid.read(props.controls.GridSize)
										local row = math.floor((index - 1) / size)
										local col = (index - 1) % size
										local hue = ((row + col) % (size * 2)) / (size * 2)

										return create("Frame")({
											Name = `Cell{index}`,
											LayoutOrder = index,
											BorderSizePixel = 0,
											BackgroundColor3 = Color3.fromHSV(hue, 0.75, 0.95),
											create("UICorner")({
												CornerRadius = UDim.new(0, 4),
											}),
										})
									end,
									1,
									function()
										local size = fluid.read(props.controls.GridSize)
										return size * size
									end
								),
							}),
						}),
					}),
					create("Frame")({
						Name = "ResizeExample",
						LayoutOrder = 2,
						Size = UDim2.fromOffset(0, 0),
						AutomaticSize = Enum.AutomaticSize.XY,
						BackgroundTransparency = 1,
						create("UIListLayout")({
							SortOrder = Enum.SortOrder.LayoutOrder,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							Padding = UDim.new(0, 8),
						}),
						ScrollFrame({
							LayoutOrder = 1,
							ScrollingDirection = "Y",
							ScrollBarThickness = props.controls.ScrollBarThickness,
							Size = UDim2.fromOffset(260, RESIZE_FRAME_HEIGHT),
							-- Caller-supplied UIPadding inside the scrollable
							-- content - AutomaticCanvasSize accounts for it, so
							-- it counts toward "how much overflow is there"
							-- like any other content, not just the rows.
							create("UIPadding")({
								PaddingTop = UDim.new(0, 8),
								PaddingBottom = UDim.new(0, 8),
							}),
							liquid.forRange(
								function(index)
									local total = math.max(fluid.read(props.controls.GridSize), 1)
									local hue = (index - 1) / total

									return create("Frame")({
										Name = `Row{index}`,
										LayoutOrder = index,
										Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
										BorderSizePixel = 0,
										BackgroundColor3 = Color3.fromHSV(hue, 0.75, 0.95),
										create("UICorner")({
											CornerRadius = UDim.new(0, 4),
										}),
									})
								end,
								1,
								function()
									return fluid.read(props.controls.GridSize)
								end
							),
						}),
					}),
				})
			end
		)
	end,
})
