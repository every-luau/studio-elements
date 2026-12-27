const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Checkbox = require("@components/Checkbox")

const previewStory = require("@utils/previewStory")

const create = fluid.create

local function Stack(width: number, children: { any }): Frame
	return create("Frame")({
		Name = "Stack",
		Size = UDim2.fromOffset(width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		}),
		children,
	})
end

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
				local modules = fluid.source(true)
				local events = fluid.source(false)

				local function everything(): boolean | "Mixed"
					return if modules() and events() then true elseif modules() or events() then "Mixed" else false
				end

				return Stack(
					200,
					{
						Checkbox({
							LayoutOrder = 1,
							Text = "Everything",
							Value = everything,
							Disabled = disabled,
							Activated = function(next: boolean)
								modules(next)
								events(next)
							end,
						}),
						Checkbox({
							LayoutOrder = 2,
							Text = "Modules autocomplete",
							Value = modules,
							Disabled = disabled,
							Activated = modules,
						}),
						Checkbox({
							LayoutOrder = 3,
							Text = "Events autocomplete",
							Value = events,
							Disabled = disabled,
							Activated = events,
						}),
					}
				)
			end
		)
	end,
})
