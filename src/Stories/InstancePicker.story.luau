const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const InstancePicker = require("@components/InstancePicker")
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
				local target = fluid.source(workspace :: Instance?)
				local part = fluid.source(nil :: Instance?)

				return create("Frame")({
					Name = "Stack",
					Size = UDim2.fromOffset(240, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 12),
					}),
					InstancePicker({ LayoutOrder = 1, Value = target, Disabled = disabled, Changed = target }),
					InstancePicker({
						LayoutOrder = 2,
						Value = part,
						ClassName = "BasePart",
						Placeholder = "Any part",
						Disabled = disabled,
						Changed = part,
					}),
				})
			end
		)
	end,
})
