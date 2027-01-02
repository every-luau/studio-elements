const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const ShortcutField = require("@components/ShortcutField")

const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local keys = fluid.source("Ctrl+D")
				return ShortcutField({ Size = UDim2.fromOffset(140, 24), Value = keys, Changed = keys })
			end
		)
	end,
})
