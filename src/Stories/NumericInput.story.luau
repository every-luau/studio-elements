const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const NumericInput = require("@components/NumericInput")
const VectorInput = require("@components/VectorInput")

const previewStory = require("@utils/previewStory")

const create = fluid.create

local function Stack(width: number, children: { any }): Frame
	return create("Frame")({
		Name = "Stack",
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		}),
		children,
	})
end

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
				local number = fluid.source(12)
				local offset = fluid.source(Vector3.new(0, -8, 0.5))
				local size = fluid.source(UDim2.new(1, -16, 0, 24))

				return Stack(
					280,
					{
						NumericInput({
							LayoutOrder = 1,
							Value = number,
							Min = 0,
							Max = 100,
							Disabled = disabled,
							Changed = number,
						}),
						NumericInput({
							LayoutOrder = 2,
							Value = offset,
							Step = 0.5,
							Disabled = disabled,
							Changed = offset,
						}),
						NumericInput({ LayoutOrder = 3, Value = size, Step = 0.05, Disabled = disabled, Changed = size }),
						VectorInput({ LayoutOrder = 4, Value = offset, Disabled = disabled, Changed = offset }),
						VectorInput({ LayoutOrder = 5, Value = size, Disabled = disabled, Changed = size }),
					}
				)
			end
		)
	end,
})
