const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")
const uiLabs = require("@pkg/ui-labs")

const Button = require("@components/Button")
const Card = require("@components/Card")
const Dropdown = require("@components/Dropdown")
const Input = require("@components/Input")
const NumericInput = require("@components/NumericInput")
const Property = require("@components/Property")
const Section = require("@components/Section")
const Switch = require("@components/Switch")
const Constants = require("@config/Constants")
const previewStory = require("@utils/previewStory")

const create = fluid.create

const PANEL_WIDTH = 300

-- any icon goes in the `Icon` slot - a star, a lock, a revert arrow. These
-- two are Studio's own, so they are guaranteed to be there.
const PINNED_ICON = "pin-filled"
const UNPINNED_ICON = "pin"

return liquid.createFluidStory({
	controls = {
		Disabled = uiLabs.Boolean(false),
		Info = uiLabs.Boolean(true),
	},
	render = function(props)
		return previewStory(
			nil,
			function()
				-- only one row is ever selected at a time, matching Roblox's own
				-- Properties panel - Property itself has no notion of this, the
				-- list owns and compares against a single shared value
				local selected = fluid.source(nil :: string?)
				local split = fluid.source(0.5)

				local name = fluid.source("Baseplate")
				local anchored = fluid.source(true)
				local canCollide = fluid.source(true)
				local pinned = fluid.source(false)
				local material = fluid.source("Plastic")
				local position = fluid.source(Vector3.new(0, -8, 0))

				local partOpen = fluid.source(true)
				local transformOpen = fluid.source(true)
				local advancedOpen = fluid.source(false)

				local function disabled(): boolean
					return fluid.read(props.controls.Disabled) == true
				end

				local function info(): string?
					return if fluid.read(props.controls.Info) then Constants.InfoIcon else nil
				end

				--- Every row shares the same selection, hover and disabled wiring;
				--- `options` carries whatever that one row adds on top. Handing it
				--- the row's editor as `focus` makes clicking the *name* start
				--- editing it, the way Roblox's own Properties panel behaves.
				local function row(rowName: string, order: number, options: { [any]: any }?, focus: TextBox?): Instance
					local rowProps: { [any]: any } = {
						Text = rowName,
						LayoutOrder = order,
						Split = split,
						SplitChanged = split,
						Disabled = disabled,
						Selected = function()
							return selected() == rowName
						end,
						Activated = function()
							selected(rowName)

							if focus and not disabled() then
								focus:CaptureFocus()
							end
						end,
					}

					local extra: { [any]: any } = options or {}
					for key, value in extra do
						rowProps[key] = value
					end

					return Property(rowProps)
				end

				--- True while the selected row is one of `names`, which is what
				--- puts the Accent marker down the side of a section.
				local function holds(names: { string })
					return function()
						local current = selected()
						return current ~= nil and table.find(names, current) ~= nil
					end
				end

				local nameBox: TextBox? = nil

				local nameInput = Input(
					{
						Bare = true,
						Value = name,
						Disabled = disabled,
						Changed = name,
						Ref = function(box: TextBox)
							nameBox = box
						end,
					} :: any
				)

				local function axis(axisName: "X" | "Y" | "Z")
					return NumericInput(
						{
							Bare = true,
							Step = 0.5,
							Disabled = disabled,
							Value = function()
								return (position() :: any)[axisName]
							end,
							Changed = function(amount: number)
								local current = position()

								position(
									Vector3.new(
										if axisName == "X" then amount else current.X,
										if axisName == "Y" then amount else current.Y,
										if axisName == "Z" then amount else current.Z
									)
								)
							end,
						} :: any
					)
				end

				return Card({
					Size = UDim2.fromOffset(PANEL_WIDTH, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					create("UIPadding")({
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 4),
					}),
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					Section({
						LayoutOrder = 1,
						Text = "Part",
						Expanded = partOpen,
						Selected = holds({ "Name", "Anchored", "CanCollide", "Material" }),
						Activated = function(next: boolean)
							partOpen(next)
						end,
						-- an editable text row, the shape of ScriptingPlus's Text
						-- template; clicking "Name" focuses the box on the right
						row("Name", 1, { Info = info, nameInput }, nameBox),
						row(
							"Material",
							4,
							{
								Dropdown(
									{
										Bare = true,
										Value = material,
										Options = { "Plastic", "Metal", "Wood", "Neon", "Glass" },
										Disabled = disabled,
										Changed = material,
									} :: any
								),
							}
						),
						-- a clickable icon in the indent: this one toggles, but it
						-- takes any image and any callback
						row(
							"Anchored",
							2,
							{
								Info = info,
								Icon = function()
									return if pinned() then PINNED_ICON else UNPINNED_ICON
								end,
								IconActivated = function()
									pinned(not pinned())
								end,
								Switch({
									Value = anchored,
									Disabled = disabled,
									Activated = function(next: boolean)
										anchored(next)
										selected("Anchored")
									end,
								}),
							}
						),
						-- the value cell insets its child 12px, so a Switch lands
						-- exactly where ScriptingPlus puts its Mark
						row(
							"CanCollide",
							3,
							{
								Switch({
									Value = canCollide,
									Disabled = disabled,
									Activated = function(next: boolean)
										canCollide(next)
										selected("CanCollide")
									end,
								}),
							}
						),
					}),
					Section({
						LayoutOrder = 2,
						Text = "Transform",
						Expanded = transformOpen,
						Selected = holds({ "Position", "X", "Y", "Z" }),
						Activated = function(next: boolean)
							transformOpen(next)
						end,
						-- a composite value: the parent row names it, the tinted
						-- rows under it carry the editors, still lined up with
						-- every other name
						row("Position", 1, { Info = info }),
						row("X", 2, { Nested = true, axis("X") }),
						row("Y", 3, { Nested = true, axis("Y") }),
						row("Z", 4, { Nested = true, axis("Z") }),
					}),
					Section({
						LayoutOrder = 3,
						Text = "Advanced",
						Expanded = advancedOpen,
						Selected = holds({ "A Much Longer Property Name That Truncates", "Locked", "Archivable" }),
						Activated = function(next: boolean)
							advancedOpen(next)
						end,
						-- the name truncates rather than widening the cell, and the
						-- value cell takes any component at all
						row(
							"A Much Longer Property Name That Truncates",
							1,
							{
								Button({ Text = "Edit", Disabled = disabled }),
							}
						),
						-- a row that is off limits whatever the control says: muted
						-- name, no hover tint, no pointer cursor
						row("Locked", 2, { Disabled = true, Switch({ Value = false, Disabled = true }) }),
						-- and one with an empty value cell
						row("Archivable", 3, { Info = info }),
					}),
				})
			end
		)
	end,
})
