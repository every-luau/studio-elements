const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Label = require("@components/Label")
const NavBar = require("@components/NavBar")
const previewStory = require("@utils/previewStory")

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			{ Padding = 0 } :: any,
			function()
				local tab = fluid.source("Home")

				local function page(text: string)
					return function()
						return Label({
							Size = UDim2.fromScale(1, 1),
							AutomaticSize = Enum.AutomaticSize.None,
							Text = text,
						})
					end
				end

				return NavBar({
					Value = tab,
					Changed = tab,
					Tabs = {
						{ Value = "Home", Render = page("Home page") },
						{ Value = "Settings", Icon = "gear", Render = page("Settings page") },
						{ Value = "Search", Icon = "magnifying-glass", Render = page("Search page") },
					},
				})
			end
		)
	end,
})
