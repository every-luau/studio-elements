const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const AnchorPointField = require("@components/AnchorPointField")
const AnchorPointPicker = require("@components/AnchorPointPicker")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {
		Disabled = uiLabs.Boolean(false),
	},
	render = function(props)
		local function disabled(): boolean
			return fluid.read(props.controls.Disabled) == true
		end

		return previewStory(
			nil,
			function()
				local anchor = fluid.source(Vector2.new(0.5, 0.5))
				return create("Frame")({
					Name = "Stack",
					Size = UDim2.fromOffset(140, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 12),
					}),
					AnchorPointPicker({ LayoutOrder = 1, Value = anchor, Disabled = disabled, Changed = anchor }),
					AnchorPointField({ LayoutOrder = 2, Value = anchor, Disabled = disabled, Changed = anchor }),
				})
			end
		)
	end,
})
