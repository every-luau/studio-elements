const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const ProgressBar = require("@components/ProgressBar")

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
				local progress = fluid.source(0.35)
				return Stack(
					240,
					{
						ProgressBar({ LayoutOrder = 1, Value = progress, Text = "Indexing modules", ShowPercent = true }),
						ProgressBar({ LayoutOrder = 2 }),
						Button({
							LayoutOrder = 3,
							Text = "Advance",
							Disabled = disabled,
							Activated = function()
								progress(if progress() >= 1 then 0 else math.min(progress() + 0.2, 1))
							end,
						}),
					}
				)
			end
		)
	end,
})
