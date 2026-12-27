const parseQuery = require("@utils/parseQuery")

--[=[
	@class matchQuery
]=]

--[=[
	@within matchQuery

	Combines the answers of `test`, called for each name, filter and comparison of
	the query. No query matches everything.

	@param query parseQuery.Query?
	@param test (leaf: any) -> boolean
	@return boolean
]=]
local function matchQuery(query: parseQuery.Query?, test: (leaf: any) -> boolean): boolean
	if not query then
		return true
	end

	if query.Kind == "And" then
		for _, item in query.Items do
			if not matchQuery(item, test) then
				return false
			end
		end

		return true
	end

	if query.Kind == "Or" then
		for _, item in query.Items do
			if matchQuery(item, test) then
				return true
			end
		end

		return false
	end

	return test(query)
end

return matchQuery
