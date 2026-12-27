const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const AttributeEditor = require("@components/AttributeEditor")
const useInstanceAttributes = require("@hooks/useInstanceAttributes")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local sword = Instance.new("Folder")
				sword:SetAttribute("Rarity", "Epic")
				sword:SetAttribute("Damage", 25)
				sword:SetAttribute("Glow", Color3.fromRGB(80, 170, 255))
				sword:SetAttribute("Finish", Enum.Material.Neon)

				local attributes = useInstanceAttributes(
					function()
						return { sword }
					end,
					{ Enums = { Rarity = { "Common", "Rare", "Epic", "Legendary" } } }
				)

				return create("Frame")({
					Size = UDim2.fromOffset(300, 240),
					BackgroundTransparency = 1,
					AttributeEditor({
						Attributes = attributes.Items,
						Saved = attributes.Save,
						Removed = attributes.Remove,
					}),
				})
			end
		)
	end,
})
