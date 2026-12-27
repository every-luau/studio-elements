const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const NumberSequencePicker = require("@components/NumberSequencePicker")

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
				local size = fluid.source(
					NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.2, 8),
						NumberSequenceKeypoint.new(0.7, 5),
						NumberSequenceKeypoint.new(1, 0),
					})
				)

				return NumberSequencePicker({
					Size = UDim2.fromOffset(280, 190),
					Max = 10,
					Value = size,
					Disabled = disabled,
					Changed = size,
				})
			end
		)
	end,
})
