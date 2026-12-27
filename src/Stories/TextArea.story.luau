const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const TextArea = require("@components/TextArea")
const previewStory = require("@utils/previewStory")

const create = fluid.create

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
				local notes = fluid.source("")
				local code = fluid.source("local part = Instance.new(\"Part\")\npart.Anchored = true\npart.Parent = workspace")

				return create("Frame")({
					Name = "Stack",
					Size = UDim2.fromOffset(280, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 12),
					}),
					TextArea({
						LayoutOrder = 1,
						Value = notes,
						Placeholder = "Release notes",
						MaxRows = 6,
						Disabled = disabled,
						Changed = notes,
					}),
					TextArea({
						LayoutOrder = 2,
						Value = code,
						Mono = true,
						MinRows = 4,
						Disabled = disabled,
						Changed = code,
					}),
				})
			end
		)
	end,
})
