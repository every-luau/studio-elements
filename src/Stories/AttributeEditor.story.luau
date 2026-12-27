const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const AttributeEditor = require("@components/AttributeEditor")
const previewStory = require("@utils/previewStory")

const create = fluid.create

local function attribute(name: string, kind: string, value: any, choices: { string }?): AttributeEditor.Attribute
	local current = fluid.source(value)
	return {
		Name = name,
		Definition = {
			Name = name,
			Type = kind,
			Choices = choices,
			EnumType = if typeof(value) == "EnumItem" then tostring(value.EnumType) else nil,
		},
		Options = choices :: any,
		Get = current,
		Set = current,
	}
end

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local attributes = fluid.source({
					attribute("Damage", "number", 25),
					attribute("Finish", "Roblox enum", Enum.Material.Neon),
					attribute("Glow", "Color3", Color3.fromRGB(80, 170, 255)),
					attribute("Rarity", "Custom enum", "Epic", { "Common", "Rare", "Epic", "Legendary" }),
				})

				return create("Frame")({
					Size = UDim2.fromOffset(300, 240),
					BackgroundTransparency = 1,
					AttributeEditor({
						Attributes = attributes,
						Saved = function()
						end,
						Removed = function(name)
							local kept = {}
							for _, item in attributes() do
								if item.Name ~= name then
									table.insert(kept, item)
								end
							end

							attributes(kept)
						end,
					}),
				})
			end
		)
	end,
})
