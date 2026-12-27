const Motion = require("@config/Motion")

const useAnimation = require("@hooks/useAnimation")

--[=[
	@class useFade
]=]

--[=[
	@within useFade

	Goes to 1 while `shown` is true and back to 0 after, a little slower on the
	way out. `key` is for a row that gets reused: when it changes, the fade jumps
	to its end instead of carrying over to the next item.

	@param shown () -> boolean
	@param key (() -> any)?
	@return () -> number
]=]
local function useFade(shown: () -> boolean, key: (() -> any)?): () -> number
	return useAnimation(
		function()
			return if shown() then 1 else 0
		end,
		function()
			return if shown() then Motion.FadeIn else Motion.FadeOut
		end,
		key
	)
end

return useFade
