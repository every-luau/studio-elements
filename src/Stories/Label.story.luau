const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Label = require("@components/Label")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const COLORS = { "Title", "Muted", "Accent", "Warning", "Error" }

return liquid.createFluidStory({
	controls = {
		Text = uiLabs.String(""),
		TextSize = uiLabs.Slider(14, 8, 48, 1),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Size = UDim2.fromOffset(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 8),
					}),
					liquid.forValues(
						COLORS,
						function(color)
							local text = props.controls.Text
							return Label({
								Text = function()
									local value = text()
									return if value == "" then `{color} Color` else value
								end,
								TextColor = color,
								TextSize = props.controls.TextSize,
							})
						end
					),
				})
			end
		)
	end,
})
