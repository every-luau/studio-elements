const liquid = require("@pkg/liquid")

const Label = require("@components/Label")
const Resizable = require("@components/Resizable")

const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			{ Padding = 0 } :: any,
			function()
				local function page(text: string)
					return function()
						return Label({
							Size = UDim2.fromScale(1, 1),
							AutomaticSize = Enum.AutomaticSize.None,
							Text = text,
							TextColor = "Muted",
						})
					end
				end

				return Resizable({
					Panels = {
						{ Size = 0.35, MinSize = 110, Render = page("Explorer") },
						{
							MinSize = 140,
							Render = function()
								return Resizable({
									Orientation = "Vertical",
									Panels = {
										{ Size = 0.65, MinSize = 100, Render = page("Preview") },
										{ MinSize = 100, Render = page("Output") },
									},
								})
							end,
						},
					},
				})
			end
		)
	end,
})
