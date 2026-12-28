const fluid = require("@pkg/fluid")

const tabStops = require("@utils/tabStops")

--[=[
	@class useTabStop
]=]

--[=[
	@interface Options
	@within useTabStop
	.Focus ((isTyping: boolean) -> ())?
	.Activated (() -> ())?
	.Keys ((key: Enum.KeyCode, input: InputObject) -> boolean?)?
	.IsEnabled (() -> boolean)?
	.IsQuiet (() -> boolean)?
	.Holds boolean?
	.Skips boolean?
	.TakesKeys boolean?
]=]
export type Options = {
	Focus: ((isTyping: boolean) -> ())?,
	Activated: (() -> ())?,
	Keys: ((key: Enum.KeyCode, input: InputObject) -> boolean?)?,
	IsEnabled: (() -> boolean)?,
	IsQuiet: (() -> boolean)?,
	Holds: boolean?,
	Skips: boolean?,
	TakesKeys: boolean?,
}

--[=[
	@within useTabStop

	Lets Tab reach a control of your own. Enter and Space run `Activated`, and `Keys` gets
	the other keys: return `true` for the ones it used. The components of the kit already
	do it. It needs [useTabNavigation] on the window.

	```lua
	create("TextButton")({
		Activated = save,
		useTabStop({ Activated = save }),
	})
	```

	@param options Options
	@return Action
]=]
local function useTabStop(options: Options): fluid.Action
	return fluid.action(function(instance: Instance)
		fluid.cleanup(
			tabStops.add({
				Object = instance :: GuiObject,
				Focus = options.Focus,
				Activated = options.Activated,
				Keys = options.Keys,
				IsEnabled = options.IsEnabled,
				IsQuiet = options.IsQuiet,
				Holds = options.Holds,
				Skips = options.Skips,
				TakesKeys = options.TakesKeys,
			})
		)
	end)
end

return useTabStop
