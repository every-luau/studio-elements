const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Slider = require("@components/Slider")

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
				local volume = fluid.source(40)
				local alpha = fluid.source(0.25)

				return Stack(
					240,
					{
						Slider({
							LayoutOrder = 1,
							Value = volume,
							Min = 0,
							Max = 100,
							Step = 5,
							ShowValue = true,
							Disabled = disabled,
							Changed = volume,
						}),
						Slider({ LayoutOrder = 2, Value = alpha, Disabled = disabled, Changed = alpha }),
					}
				)
			end
		)
	end,
})
