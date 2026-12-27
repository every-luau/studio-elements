local createContext = require("./createContext")

--[=[
	@class StudioThemeContext

	Roblox's own `Studio.Theme` (not this library's `Theme.Palette`) - lets
	components know which of `Theme`'s Dark/Light palettes to read without
	every call site threading it through as a prop. See `Hooks.useTheme`.
]=]
return createContext(nil :: StudioTheme?)
