local createContext = require("./createContext")

--[=[
	@class PluginContext

	Ambient handle to the host `Plugin` and its mouse icon stack, so
	components deep in the tree don't need it threaded through as a prop.
]=]

--[=[
	@interface PluginContext
	@within PluginContext
	.Plugin Plugin
	.PushMouseIcon (icon: string) -> string
	.PopMouseIcon (id: string) -> ()
]=]
export type PluginContext = {
	Plugin: Plugin,
	PushMouseIcon: (icon: string) -> string,
	PopMouseIcon: (id: string) -> (),
}

return createContext(nil :: PluginContext?)
