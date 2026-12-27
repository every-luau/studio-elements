const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const TagEditor = require("@components/TagEditor")
const previewStory = require("@utils/previewStory")

const create = fluid.create

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local tags = fluid.source({ "Door", { Name = "Light", IsMixed = true } } :: { any })

				local function remove(name: string)
					local nextTags: { any } = {}
					for _, tag in tags() do
						if tag ~= name and (type(tag) == "string" or tag.Name ~= name) then
							table.insert(nextTags, tag)
						end
					end

					tags(nextTags)
				end

				return create("Frame")({
					Size = UDim2.fromOffset(300, 160),
					BackgroundTransparency = 1,
					TagEditor({
						Tags = tags,
						Suggestions = { "Coin", "Door", "Enemy", "Light", "Spawn" },
						Added = function(name)
							remove(name)

							local nextTags = table.clone(tags())
							table.insert(nextTags, name)
							tags(nextTags)
						end,
						Removed = remove,
					}),
				})
			end
		)
	end,
})
