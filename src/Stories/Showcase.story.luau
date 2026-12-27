const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Background = require("@components/Background")
const ColorPicker = require("@components/ColorPicker")
const Combobox = require("@components/Combobox")
const Drawer = require("@components/Drawer")
const Dropdown = require("@components/Dropdown")
const Input = require("@components/Input")
const MenuButton = require("@components/MenuButton")
const NavBar = require("@components/NavBar")
const NumericInput = require("@components/NumericInput")
const Property = require("@components/Property")
const ScrollFrame = require("@components/ScrollFrame")
const Section = require("@components/Section")
const Sheet = require("@components/Sheet")
const Slider = require("@components/Slider")
const Switch = require("@components/Switch")
const Constants = require("@config/Constants")
const previewStory = require("@utils/previewStory")

local function AutocompletePage(explain: (name: string) -> ())
	return function()
		local selected = fluid.source(nil :: string?)
		local split = fluid.source(0.5)
		local opened = { General = fluid.source(true), Style = fluid.source(true), Position = fluid.source(true) }

		local modules = fluid.source(true)
		local events = fluid.source(true)
		local author = fluid.source("Baseplate")
		local quote = fluid.source("Double")
		local service = fluid.source("ReplicatedStorage")
		local delay = fluid.source(0.25)
		local color = fluid.source(Color3.fromRGB(71, 129, 255))
		local offset = fluid.source(Vector3.new(0, 4, 0))

		local function row(name: string, order: number, editor: any, branch: any)
			return Property({
				LayoutOrder = order,
				Text = name,
				Branch = branch,
				Split = split,
				SplitChanged = split,
				Info = Constants.InfoIcon,
				InfoActivated = function()
					explain(name)
				end,
				Selected = function()
					return selected() == name
				end,
				Activated = function()
					selected(name)
				end,
				editor,
			})
		end

		local function section(name: string, order: number, rows: { any })
			return Section({
				LayoutOrder = order,
				Text = name,
				Expanded = opened[name],
				Activated = opened[name],
				rows,
			})
		end

		return ScrollFrame({
			Size = UDim2.fromScale(1, 1),
			Spacing = 0,
			section(
				"General",
				1,
				{
					row("Modules", 1, Switch({ Value = modules, Activated = modules })),
					row("Events", 2, Switch({ Value = events, Activated = events })),
					row("Author", 3, Input({ Bare = true, Value = author, Changed = author })),
					row(
						"Quotes",
						4,
						Dropdown({
							Bare = true,
							Value = quote,
							Options = { "Double", "Single", "Backtick" },
							Changed = quote,
						})
					),
				}
			),
			section(
				"Style",
				2,
				{
					row(
						"Service",
						1,
						Combobox({
							Bare = true,
							Width = 180,
							Value = service,
							Options = { "Workspace", "Players", "ReplicatedStorage", "ServerStorage", "StarterGui" },
							Changed = service,
						})
					),
					row("Delay", 2, Slider({ Value = delay, Changed = delay })),
					row("Color", 3, ColorPicker({ Bare = true, Value = color, Changed = color })),
				}
			),
			section(
				"Position",
				3,
				{
					row(
						"X",
						1,
						NumericInput({
							Bare = true,
							Value = function()
								return offset().X
							end,
							Changed = function(x: number)
								offset(Vector3.new(x, offset().Y, offset().Z))
							end,
						}),
						true
					),
					row(
						"Y",
						2,
						NumericInput({
							Bare = true,
							Value = function()
								return offset().Y
							end,
							Changed = function(y: number)
								offset(Vector3.new(offset().X, y, offset().Z))
							end,
						}),
						"Last"
					),
				}
			),
		})
	end
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			{ Padding = 0 } :: any,
			function()
				local tab = fluid.source("Settings")
				local autocomplete = fluid.source(false)
				local explaining = fluid.source(false)
				local topic = fluid.source("")

				local function explain(name: string)
					topic(name)
					explaining(true)
				end

				local function SettingsPage()
					return Background(
						{
							Padding = 8,
							MenuButton({
								LayoutOrder = 1,
								Icon = "gear",
								Text = "Auto-complete",
								Description = "Customize basic settings for auto-complete",
								Count = "9 settings",
								Activated = function()
									autocomplete(true)
								end,
							}),
							MenuButton({
								LayoutOrder = 2,
								Icon = "plus-large",
								Text = "Custom Snippets",
								Description = "Write your own snippets",
								Count = "12",
							}),
							MenuButton({
								LayoutOrder = 3,
								Icon = "triangle-exclamation",
								Text = "Linter",
								Description = "Not available yet",
								Disabled = true,
							}),
							Sheet({
								Open = autocomplete,
								Title = "Auto-complete",
								Count = function()
									return "9"
								end,
								Dismissed = function()
									autocomplete(false)
									explaining(false)
								end,
								Render = AutocompletePage(explain),
							}),
							Drawer({
								Open = explaining,
								Title = "About this setting",
								Icon = "circle-i",
								Modal = false,
								Dismissed = function()
									explaining(false)
								end,
								Render = function()
									return Input({ Value = topic, Disabled = true })
								end,
							}),
						} :: any
					)
				end

				local function HomePage()
					return Background(
						{
							Padding = 8,
							MenuButton({ Text = "Welcome back", Icon = "circle-i" }),
						} :: any
					)
				end

				return NavBar({
					Value = tab,
					Changed = tab,
					Tabs = {
						{ Value = "Home", Render = HomePage },
						{ Value = "Settings", Icon = "gear", Render = SettingsPage },
					},
				})
			end
		)
	end,
})
