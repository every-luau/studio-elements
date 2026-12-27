const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {
		Pattern = uiLabs.Boolean(false),
		PatternSize = uiLabs.Slider(64, 8, 128, 1),
		Transparency = uiLabs.Slider(0, 0, 1, 0.05),
	},
	render = function(props)
		return previewStory(
			{
				Pattern = props.controls.Pattern,
				PatternSize = props.controls.PatternSize,
				Transparency = props.controls.Transparency,
			},
			function()
				return create("Frame")({
					Size = UDim2.fromScale(1, 0),
					BackgroundTransparency = 1,
				})
			end
		)
	end,
})
