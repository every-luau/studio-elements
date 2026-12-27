const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const ColorSequencePicker = require("@components/ColorSequencePicker")
const previewStory = require("@utils/previewStory")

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
				local gradient = fluid.source(
					ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 155)),
						ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 122, 60)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 20, 90)),
					})
				)

				return ColorSequencePicker({
					Size = UDim2.fromOffset(280, 74),
					Value = gradient,
					Disabled = disabled,
					Changed = gradient,
				})
			end
		)
	end,
})
