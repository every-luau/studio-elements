const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const SearchInput = require("@components/SearchInput")

const previewStory = require("@utils/previewStory")

const FRUITS = { "Apple", "Apricot", "Banana", "Cherry", "Peach", "Pear" }

return liquid.createFluidStory({
	controls = {},
	render = function()
		return previewStory(
			nil,
			function()
				local search = fluid.source("")
				return SearchInput(
					{
						Size = UDim2.fromOffset(240, 24),
						Icon = "magnifying-glass",
						Placeholder = "Search a fruit...",
						Clearable = true,
						Value = search,
						Changed = search,
						Suggest = function(text: string)
							local found = {}
							for _, fruit in FRUITS do
								local starts = string.sub(string.lower(fruit), 1, #text) == string.lower(text)
								if text ~= "" and text ~= fruit and starts then
									table.insert(found, { Text = fruit, Result = fruit, IsLikely = true })
								end
							end

							return found
						end,
					} :: any
				)
			end
		)
	end,
})
