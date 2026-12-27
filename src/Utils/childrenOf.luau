--[=[
	@class childrenOf
]=]

--[=[
	@within childrenOf

	The children and actions of a props table, without its named props. A `nil`
	left by a conditional child is skipped rather than ending the list.

	@param props { [any]: any }
	@return { any }
]=]
local function childrenOf(props: { [any]: any }): { any }
	local keys: { number } = {}
	for key in props do
		if type(key) == "number" then
			table.insert(keys, key)
		end
	end

	table.sort(keys)

	local children = {}
	for _, key in keys do
		table.insert(children, props[key])
	end

	return children
end

return childrenOf
