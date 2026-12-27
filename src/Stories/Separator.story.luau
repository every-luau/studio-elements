const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Label = require("@components/Label")
const Separator = require("@components/Separator")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {
		Thickness = uiLabs.Slider(1, 1, 8, 1),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Size = UDim2.fromOffset(200, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 12),
					}),
					Label({ LayoutOrder = 1, Text = "Above" }),
					Separator({ LayoutOrder = 2, Thickness = props.controls.Thickness }),
					Label({ LayoutOrder = 3, Text = "Below" }),
					create("Frame")({
						LayoutOrder = 4,
						Size = UDim2.fromOffset(0, 24),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundTransparency = 1,
						create("UIListLayout")({
							FillDirection = Enum.FillDirection.Horizontal,
							SortOrder = Enum.SortOrder.LayoutOrder,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							Padding = UDim.new(0, 12),
						}),
						Label({ LayoutOrder = 1, Text = "Left" }),
						Separator({
							LayoutOrder = 2,
							Orientation = "Vertical",
							Thickness = props.controls.Thickness,
						}),
						Label({ LayoutOrder = 3, Text = "Right" }),
					}),
				})
			end
		)
	end,
})
