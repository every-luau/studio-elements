const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const ButtonGroup = require("@components/ButtonGroup")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const function log(text: string): () -> ()
	return function()
		print(`{text} activated`)
	end
end

return liquid.createFluidStory({
	controls = {
		Disabled = uiLabs.Boolean(false),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Size = UDim2.fromOffset(260, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
					}),
					ButtonGroup({
						LayoutOrder = 1,
						Variant = "Primary",
						Disabled = props.controls.Disabled,
						Buttons = {
							{ Text = "Scale", Activated = log("Scale") },
							{ Text = "Offset", Activated = log("Offset") },
						},
					}),
					ButtonGroup({
						LayoutOrder = 2,
						Disabled = props.controls.Disabled,
						Buttons = {
							{ Text = "Left", Activated = log("Left") },
							{ Text = "Center", Activated = log("Center") },
							{ Text = "Right", Activated = log("Right") },
						},
					}),
					ButtonGroup({
						LayoutOrder = 3,
						Disabled = props.controls.Disabled,
						Buttons = {
							{ Text = "Edit", Icon = "pencil", Activated = log("Edit") },
							{ Text = "Delete", Icon = "trash-can", Variant = "Danger", Activated = log("Delete") },
						},
					}),
				})
			end
		)
	end,
})
