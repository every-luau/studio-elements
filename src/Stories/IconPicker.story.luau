const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const IconPicker = require("@components/IconPicker")
const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = { Disabled = uiLabs.Boolean(false) },
	render = function(props)
		return previewStory(
			nil,
			function()
				local icon = fluid.source("gear-filled")
				return {
					IconPicker({
						LayoutOrder = 1,
						Size = UDim2.fromOffset(220, 24),
						Value = icon,
						Changed = icon,
						Disabled = props.controls.Disabled,
					}),
					Button({ LayoutOrder = 2, Text = "A button with it", Icon = icon }),
				} :: any
			end
		)
	end,
})
