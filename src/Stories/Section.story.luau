const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Card = require("@components/Card")
const Label = require("@components/Label")
const Property = require("@components/Property")
const Section = require("@components/Section")
const Switch = require("@components/Switch")
const Constants = require("@config/Constants")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const PANEL_WIDTH = 300

const SECTIONS = {
	{ name = "Miscellaneous", rows = { "Auto-indent", "Trim whitespace" } },
	{ name = "Services", rows = { "Auto-import", "Sort services" } },
	{ name = "Module", rows = { "Require style", "Path aliases" } },
}

return liquid.createFluidStory({
	controls = {
		Disabled = uiLabs.Boolean(false),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				-- one section open at a time, an accordion: Section never flips
				-- itself, so the list decides what "open" means. Holding a set of
				-- open names here instead would let them all open at once.
				local open = fluid.source("Services" :: string?)
				local values: { [string]: (boolean?) -> boolean } = {}

				local function disabled(): boolean
					return fluid.read(props.controls.Disabled) == true
				end

				local function section(spec: { name: string, rows: { string } }, order: number)
					local rows = {}
					for index, rowName in spec.rows do
						values[rowName] = values[rowName] or fluid.source(index % 2 == 1)

						table.insert(
							rows,
							Property({
								LayoutOrder = index,
								Text = rowName,
								Info = Constants.InfoIcon,
								Disabled = disabled,
								Switch({
									Value = values[rowName],
									Disabled = disabled,
									Activated = function(next: boolean)
										values[rowName](next)
									end,
								}),
							})
						)
					end

					return Section({
						LayoutOrder = order,
						Text = spec.name,
						Disabled = disabled,
						Expanded = function()
							return open() == spec.name
						end,
						-- the Accent marker down the left edge marks the section
						-- you are in, the way ScriptingPlus marks its own
						Selected = function()
							return open() == spec.name
						end,
						Activated = function(next: boolean)
							open(if next then spec.name else nil)
						end,
						table.unpack(rows),
					})
				end

				local children = {}
				for order, spec in SECTIONS do
					table.insert(children, section(spec, order))
				end

				-- a section takes any child, not just Property rows
				table.insert(
					children,
					Section({
						LayoutOrder = #SECTIONS + 1,
						Text = "About",
						Disabled = disabled,
						Expanded = function()
							return open() == "About"
						end,
						Selected = function()
							return open() == "About"
						end,
						Activated = function(next: boolean)
							open(if next then "About" else nil)
						end,
						Label({
							Size = UDim2.new(1, 0, 0, 52),
							AutomaticSize = Enum.AutomaticSize.None,
							TextWrapped = true,
							Text = "Collapsing hides the children rather than unmounting them, so anything they hold survives being folded away.",
							TextColor = "Muted",
							TextXAlignment = Enum.TextXAlignment.Left,
						}),
					})
				)

				return Card({
					Size = UDim2.fromOffset(PANEL_WIDTH, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					create("UIPadding")({
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 4),
					}),
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 4),
					}),
					table.unpack(children),
				})
			end
		)
	end,
})
