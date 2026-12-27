const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const IconGrid = require("@components/IconGrid")
const Input = require("@components/Input")
const Separator = require("@components/Separator")
const Toolbar = require("@components/Toolbar")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			{ Padding = 0 } :: any,
			function()
				local query = fluid.source("")
				local filled = fluid.source(false)
				local picked = fluid.source("robux")

				return create("Frame")({
					Name = "Gallery",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Toolbar(
						{
							Input(
								{
									LayoutOrder = 1,
									Size = UDim2.fromOffset(0, 24),
									Icon = "magnifying-glass",
									Placeholder = "Search an icon...",
									Clearable = true,
									Value = query,
									Changed = query,
									create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
								} :: any
							),
							IconButton({
								LayoutOrder = 2,
								Icon = "star-filled",
								Tooltip = "Filled icons",
								Selected = filled,
								Activated = function()
									filled(not filled())
								end,
							}),
						} :: any
					),
					IconGrid({
						Position = UDim2.fromOffset(4, 36),
						Size = UDim2.new(1, -8, 1, -36 - 64),
						Value = picked,
						Changed = picked,
						Query = query,
						Filled = filled,
					}),
					Separator({ Position = UDim2.new(0, 0, 1, -60), Size = UDim2.new(1, 0, 0, 1) } :: any),
					Icon({
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 12, 1, -30),
						Icon = picked,
						IconSize = 36,
					}),
					Input(
						{
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(0, 60, 1, -30),
							Size = UDim2.new(1, -72, 0, 24),
							Value = picked,
							Changed = picked,
							SelectOnFocus = true,
						} :: any
					),
				})
			end
		)
	end,
})
