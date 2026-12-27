const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Badge = require("@components/Badge")
const Button = require("@components/Button")
const HoverCard = require("@components/HoverCard")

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
				return Button({
					Text = "ReplicatedStorage",
					Disabled = disabled,
					HoverCard({
						Title = "ReplicatedStorage",
						Description = "Replicated to every client. Move the pointer in here, the card stays open.",
						Render = function()
							return Badge({ Text = "Service", Variant = "Accent" })
						end,
					}),
				})
			end
		)
	end,
})
