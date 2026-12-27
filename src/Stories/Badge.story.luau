const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Badge = require("@components/Badge")
const Button = require("@components/Button")

const previewStory = require("@utils/previewStory")

const create = fluid.create

const VARIANTS = { "Default", "Accent", "Success", "Warning", "Danger" }
const APPEARANCES = { "Soft", "Solid", "Outline" }

local function Row(order: number, children: { any }): Frame
	return create("Frame")({
		Name = "Row",
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
		children,
	})
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local count = fluid.source(3)
				local tagged = fluid.source(true)
				local rows = {}

				for order, appearance in APPEARANCES do
					local badges = {}
					for index, variant in VARIANTS do
						table.insert(
							badges,
							Badge(
								{ LayoutOrder = index, Text = variant, Variant = variant, Appearance = appearance } :: any
							)
						)
					end

					table.insert(rows, Row(order, badges))
				end

				return create("Frame")({
					Name = "Stack",
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 12),
					}),
					rows,
					Row(
						4,
						{
							Badge({ LayoutOrder = 1, Text = "Live", Variant = "Success", Dot = true, Pulse = true }),
							Badge({ LayoutOrder = 2, Text = "Beta", Variant = "Warning", Icon = "triangle-exclamation" }),
							Badge({
								LayoutOrder = 3,
								Text = "Tag",
								Visible = tagged,
								Removed = function()
									tagged(false)
								end,
							}),
							Badge({ LayoutOrder = 4, Text = count, Variant = "Danger", Appearance = "Solid" }),
							Button({
								LayoutOrder = 5,
								Text = "Count",
								Activated = function()
									count(count() + 1)
								end,
							}),
						}
					),
				})
			end
		)
	end,
})
