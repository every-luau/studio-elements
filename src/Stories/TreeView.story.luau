const StudioService = game:GetService("StudioService")

const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const Card = require("@components/Card")
const TreeView = require("@components/TreeView")
const previewStory = require("@utils/previewStory")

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

	part("Roof", Color3.fromRGB(151, 0, 0), house)

	return house
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local house = sandbox()
				local selected = fluid.source({} :: { any })
				local version = fluid.source(0)

				fluid.cleanup(house)

				return Card(
					{
						Size = UDim2.fromOffset(280, 340),
						AutomaticSize = Enum.AutomaticSize.None,
						TreeView({
							Roots = { house },
							Expanded = { house, house:FindFirstChild("Walls") },
							GetChildren = function(item)
								version()
								return item:GetChildren()
							end,
							GetText = function(item)
								version()
								return item.Name
							end,
							GetIcon = function(item)
								return StudioService:GetClassIcon(item.ClassName) :: any
							end,
							Selected = selected,
							SelectionChanged = selected,
							Renamed = function(item, name)
								item.Name = name
								version(version() + 1)
							end,
							Dropped = function(items, target)
								for _, item in items do
									item.Parent = target
								end

								version(version() + 1)
							end,
						}),
					} :: any
				)
			end
		)
	end,
})
