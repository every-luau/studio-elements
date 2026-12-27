const liquid = require("@pkg/liquid")

const Carousel = require("@components/Carousel")
const Label = require("@components/Label")

const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local function slide(text: string)
					return function()
						return Label({
							Size = UDim2.fromScale(1, 1),
							AutomaticSize = Enum.AutomaticSize.None,
							Text = text,
							TextSize = 18,
						})
					end
				end

				return Carousel({
					Size = UDim2.fromOffset(260, 150),
					Slides = { slide("Welcome"), slide("Shortcuts"), slide("Themes"), slide("Ready") },
				})
			end
		)
	end,
})
