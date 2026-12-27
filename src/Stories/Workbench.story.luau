const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const AttributeEditor = require("@components/AttributeEditor")
const ContextMenu = require("@components/ContextMenu")
const CopyButton = require("@components/CopyButton")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const LogView = require("@components/LogView")
const PropertyGrid = require("@components/PropertyGrid")
const Resizable = require("@components/Resizable")
const TagEditor = require("@components/TagEditor")
const Toaster = require("@components/Toaster")
const Toolbar = require("@components/Toolbar")
const TreeView = require("@components/TreeView")
const useInstanceAttributes = require("@hooks/useInstanceAttributes")
const useInstanceProperties = require("@hooks/useInstanceProperties")
const useInstanceTags = require("@hooks/useInstanceTags")
const useInstanceTree = require("@hooks/useInstanceTree")
const usePalette = require("@hooks/usePalette")
const useToasts = require("@hooks/useToasts")
const previewStory = require("@utils/previewStory")

const create = fluid.create

local function part(name: string, color: Color3, parent: Instance): Part
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Color = color
	instance.Anchored = true
	instance.Parent = parent

	return instance
end

--- A house that is never parented to the place, so nothing here can touch it.
local function sandbox(): Model
	local house = Instance.new("Model")
	house.Name = "House"

	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = house

	for _, side in { "Front", "Back", "Left", "Right" } do
		part(side, Color3.fromRGB(196, 164, 132), walls)
	end

	local door = part("Door", Color3.fromRGB(105, 64, 40), house)
	Instance.new("ClickDetector").Parent = door
	Instance.new("Script").Parent = door

	local lamp = part("Lamp", Color3.fromRGB(255, 226, 155), house)
	Instance.new("PointLight").Parent = lamp
	Instance.new("ParticleEmitter").Parent = lamp

	local roof = part("Roof", Color3.fromRGB(151, 0, 0), house)
	roof.Size = Vector3.new(12, 1, 12)
	roof.Position = Vector3.new(0, 10, 0)
	roof.Material = Enum.Material.Brick
	house.PrimaryPart = roof

	local sign = Instance.new("SurfaceGui")
	sign.Name = "Sign"
	sign.Parent = door

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Text = "Welcome"
	title.AnchorPoint = Vector2.new(0.5, 0.3)
	title.Position = UDim2.fromScale(0.5, 0.5)
	title.Size = UDim2.fromOffset(200, 50)
	title:SetAttribute("Rarity", "Epic")
	title:SetAttribute("Price", 250)
	title:SetAttribute("Offset", Vector3.new(0, 4, 0))
	title:SetAttribute("Finish", Enum.Material.Neon)
	title.Parent = sign

	for tag, instance in { Door = door, Light = lamp, Translated = title } do
		instance:AddTag(tag)
	end

	return house
end

local function samples(): { LogView.Message }
	local now = os.time()
	return {
		{ Kind = "Output", Text = "Server started", Time = now },
		{ Kind = "Info", Text = "Loaded 12 modules in 34 ms", Time = now + 0.12 },
		{ Kind = "Output", Text = "Waiting for players", Time = now + 0.5, Count = 6 },
		{ Kind = "Warning", Text = "Infinite yield possible on 'Workspace:WaitForChild(\"Map\")'", Time = now + 5.2 },
		{
			Kind = "Error",
			Text = "ServerScriptService.Round:42: attempt to index nil with 'Position'\nStack Begin\n  Script 'ServerScriptService.Round', Line 42\nStack End",
			Time = now + 6.7,
		},
	}
end

const MENU = {
	{ Text = "Rename", Shortcut = "F2", Icon = "pencil" },
	{ Text = "Duplicate", Icon = "two-stacked-squares" },
	{ Text = "Delete", Icon = "trash-can" },
}

local function SearchField(search: fluid.Source<string>, placeholder: string)
	return Input(
		{
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 24),
			Icon = "magnifying-glass",
			Placeholder = placeholder,
			Clearable = true,
			Value = search,
			Changed = search,
			create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
		} :: any
	)
end

local function Page(toolbar: any, content: any)
	return function()
		return {
			toolbar(),
			create("Frame")({
				Name = "Content",
				Position = UDim2.fromOffset(0, 32),
				Size = UDim2.new(1, 0, 1, -32),
				BackgroundTransparency = 1,
				content(),
			}),
		}
	end
end

local function Workbench()
	local house = sandbox()
	local door = house:FindFirstChild("Door") :: any
	local selected = fluid.source({ door.Sign.Title } :: { any })
	local toasts = useToasts()
	local messages = fluid.source(samples())

	fluid.cleanup(house)

	local function log(text: string)
		local nextMessages = table.clone(messages())
		table.insert(nextMessages, { Kind = "Output", Text = text, Time = os.time() })
		messages(nextMessages)
	end

	local function Explorer()
		local tree = useInstanceTree()
		local search = fluid.source("")
		local menuOpen = fluid.source(false)
		local menuPoint = fluid.source(Vector2.zero)
		local controller: TreeView.Controller = nil :: any

		local function run(action: string)
			local items = selected()
			log(`{action} {#items} instance(s)`)

			if action == "Rename" then
				controller.Rename(items[1])
				return
			end

			for _, item in items do
				if item == house then
					continue
				end

				if action == "Duplicate" then
					item:Clone().Parent = item.Parent
				else
					item:Destroy()
				end
			end

			if action == "Delete" then
				selected({})
			end

			toasts.Show({
				Kind = "Success",
				Text = `{if action == "Delete" then "Deleted" else "Duplicated"} {#items} instance(s)`,
			})
		end

		return Page(
			function()
				return Toolbar(
					{
						SearchField(search, "Search, is:Part, tag:Light..."),
						IconButton({
							LayoutOrder = 2,
							Icon = "chevron-small-up",
							Tooltip = "Collapse all",
							Activated = function()
								controller.CollapseAll()
							end,
						}),
					} :: any
				)
			end,
			function()
				return
					TreeView({
						Roots = { house },
						Expanded = { house, door, door.Sign },
						Query = search,
						GetChildren = tree.GetChildren,
						GetText = tree.GetText,
						GetIcon = tree.GetIcon,
						Matches = tree.Matches,
						Selected = selected,
						SelectionChanged = selected,
						Ref = function(value)
							controller = value
						end,
						Activated = function(item)
							log(`Opened {item.Name}`)
						end,
						MenuRequested = function(_item, point)
							menuPoint(point)
							menuOpen(true)
						end,
						Renamed = function(item, name)
							item.Name = name
						end,
						Dropped = function(items, target)
							for _, item in items do
								item.Parent = target
							end

							log(`Moved {#items} instance(s) to {target.Name}`)
						end,
					}),
					ContextMenu({
						Open = menuOpen,
						Point = menuPoint,
						Options = MENU,
						Activated = run,
						Dismissed = function()
							menuOpen(false)
						end,
					})
			end
		)()
	end

	local function Properties()
		local search = fluid.source("")
		local split = fluid.source(0.45)
		local properties = useInstanceProperties(selected)
		local tags = useInstanceTags(selected)
		local attributes = useInstanceAttributes(
			selected,
			{ Enums = { Rarity = { "Common", "Rare", "Epic", "Legendary" } } }
		)

		local function hasSelection(): boolean
			return #selected() > 0
		end

		return Page(
			function()
				return Toolbar({ SearchField(search, "Search, modified, >10...") } :: any)
			end,
			function()
				return PropertyGrid(
					{
						Properties = properties,
						Query = search,
						EmptyText = "Select an instance",
						Pinned = { "AnchorPoint", "Color", "Material" },
						Split = split,
						SplitChanged = split,
						TagEditor({
							LayoutOrder = 1,
							Visible = hasSelection,
							Tags = tags.Items,
							Suggestions = tags.Suggestions,
							Added = tags.Add,
							Removed = tags.Remove,
						}),
						AttributeEditor({
							LayoutOrder = 2,
							Visible = hasSelection,
							Attributes = attributes.Items,
							Saved = attributes.Save,
							Removed = attributes.Remove,
							Split = split,
							SplitChanged = split,
						}),
					} :: any
				)
			end
		)()
	end

	local function Output()
		local search = fluid.source("")
		local kinds = fluid.source({} :: { [string]: boolean })
		local picked = fluid.source(nil :: LogView.Message?)

		local palette = usePalette()

		local function KindButton(kind: string, icon: string, order: number)
			return IconButton({
				LayoutOrder = order,
				Icon = icon,
				IconColor = if kind == "Info" then nil
					else function()
						return if kind == "Error" then palette().Error else palette().Warning
					end,
				Tooltip = `{kind} messages`,
				Selected = function()
					return kinds()[kind] ~= false
				end,
				Activated = function()
					local nextKinds = table.clone(kinds())
					nextKinds[kind] = nextKinds[kind] == false
					kinds(nextKinds)
				end,
			})
		end

		return Page(
			function()
				return Toolbar(
					{
						SearchField(search, "Filter output..."),
						KindButton("Info", "circle-i", 2),
						KindButton("Warning", "triangle-exclamation", 3),
						KindButton("Error", "circle-x", 4),
						CopyButton({
							LayoutOrder = 5,
							Tooltip = "Copy the output",
							Value = function()
								local texts: { string } = {}
								for _, message in messages() do
									table.insert(texts, message.Text)
								end

								return table.concat(texts, "\n")
							end,
						}),
						IconButton({
							LayoutOrder = 6,
							Icon = "trash-can",
							Tooltip = "Clear",
							Activated = function()
								messages({})
							end,
						}),
					} :: any
				)
			end,
			function()
				return LogView({
					Messages = messages,
					Query = search,
					Kinds = kinds,
					Selected = picked,
					Activated = picked,
				})
			end
		)()
	end

	return Resizable({
		Toaster({ Toasts = toasts }),
		Panels = {
			{ Size = 0.42, MinSize = 120, Render = Explorer },
			{
				MinSize = 160,
				Render = function()
					return Resizable({
						Orientation = "Vertical",
						Panels = {
							{ Size = 0.62, MinSize = 80, Render = Properties },
							{ MinSize = 80, Render = Output },
						},
					})
				end,
			},
		},
	})
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory({ Padding = 0 } :: any, Workbench)
	end,
})
