const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Card = require("@components/Card")
const CardContent = require("@components/CardContent")
const CardDescription = require("@components/CardDescription")
const CardFooter = require("@components/CardFooter")
const CardHeader = require("@components/CardHeader")
const CardTitle = require("@components/CardTitle")
const Label = require("@components/Label")
const Separator = require("@components/Separator")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const CARD_WIDTH = 280

return liquid.createFluidStory({
	controls = {
		Title = uiLabs.String("Create project"),
		Description = uiLabs.String("Deploy your new project in one click."),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				return create("Frame")({
					Size = UDim2.fromOffset(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 16),
					}),
					Card({
						Name = "Full",
						LayoutOrder = 1,
						Size = UDim2.fromOffset(CARD_WIDTH, 0),
						CardHeader({
							CardTitle({ Text = props.controls.Title }),
							CardDescription({ Text = props.controls.Description }),
						}),
						CardContent({
							Label({ Text = "Card body content goes here." }),
						}),
						CardFooter({
							Button({ Text = "Cancel" }),
							Button({ Text = "Deploy" }),
						}),
					}),
					Card({
						Name = "HeaderOnly",
						LayoutOrder = 2,
						Size = UDim2.fromOffset(CARD_WIDTH, 0),
						CardHeader({
							CardTitle({ Text = "Notifications" }),
							CardDescription({ Text = "Choose what you want to be notified about." }),
						}),
					}),
					Card({
						Name = "NoHeader",
						LayoutOrder = 3,
						Size = UDim2.fromOffset(CARD_WIDTH, 0),
						CardContent({
							Label({ Text = "No header here - just a body...", TextWrapped = true }),
							Separator({}),
							Label({ Text = "...and a divider above this line.", TextWrapped = true }),
						}),
						CardFooter({
							Button({ Text = "Got it", Arrow = true }),
						}),
					}),
				})
			end
		)
	end,
})
