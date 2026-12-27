const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Card = require("@components/Card")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const Separator = require("@components/Separator")
const Toolbar = require("@components/Toolbar")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local search = fluid.source("")
				local filtering = fluid.source(true)

				return Card(
					{
						Size = UDim2.fromOffset(320, 33),
						AutomaticSize = Enum.AutomaticSize.None,
						Toolbar(
							{
								Input(
									{
										LayoutOrder = 1,
										Size = UDim2.fromOffset(0, 24),
										Icon = "magnifying-glass",
										Placeholder = "Search...",
										Clearable = true,
										Value = search,
										Changed = search,
										create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
									} :: any
								),
								IconButton({
									LayoutOrder = 2,
									Icon = "three-bars-horizontal-narrowing",
									Tooltip = "Filter",
									Selected = filtering,
									Activated = function()
										filtering(not filtering())
									end,
								}),
								Separator(
									{ LayoutOrder = 3, Orientation = "Vertical", Size = UDim2.fromOffset(1, 16) } :: any
								),
								IconButton({ LayoutOrder = 4, Icon = "arrow-rotate-right", Tooltip = "Refresh" }),
								IconButton({ LayoutOrder = 5, Icon = "trash-can", Tooltip = "Delete", Disabled = true }),
							} :: any
						),
					} :: any
				)
			end
		)
	end,
})
