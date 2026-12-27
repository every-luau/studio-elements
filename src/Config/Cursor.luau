--[=[
	@class Cursor

	Preset `rbxasset://SystemCursors/...` mouse icon paths. Set on a
	PluginMouse's `.Icon` (`PluginContext.Plugin:GetMouse()`) - see
	`Hooks.useCursor`.
]=]
local Cursor = {}

--[=[
	@within Cursor
	@prop Arrow string

	Default clicking and selection.
]=]
Cursor.Arrow = "rbxasset://SystemCursors/Arrow"

--[=[
	@within Cursor
	@prop PointingHand string

	Hovering over an active link/button.
]=]
Cursor.PointingHand = "rbxasset://SystemCursors/PointingHand"

--[=[
	@within Cursor
	@prop OpenHand string

	Hovering over a draggable item.
]=]
Cursor.OpenHand = "rbxasset://SystemCursors/OpenHand"

--[=[
	@within Cursor
	@prop ClosedHand string

	Dragging an item.
]=]
Cursor.ClosedHand = "rbxasset://SystemCursors/ClosedHand"

--[=[
	@within Cursor
	@prop IBeam string

	Hovering in a text field.
]=]
Cursor.IBeam = "rbxasset://SystemCursors/IBeam"

--[=[
	@within Cursor
	@prop SizeNS string

	Hovering over a vertical resize handle.
]=]
Cursor.SizeNS = "rbxasset://SystemCursors/SizeNS"

--[=[
	@within Cursor
	@prop SizeEW string

	Hovering over a horizontal resize handle.
]=]
Cursor.SizeEW = "rbxasset://SystemCursors/SizeEW"

--[=[
	@within Cursor
	@prop SizeNESW string

	Hovering over a corner resize handle.
]=]
Cursor.SizeNESW = "rbxasset://SystemCursors/SizeNESW"

--[=[
	@within Cursor
	@prop SizeNWSE string

	Hovering over a corner resize handle.
]=]
Cursor.SizeNWSE = "rbxasset://SystemCursors/SizeNWSE"

--[=[
	@within Cursor
	@prop SizeAll string

	Hovering over a multi-direction resize handle.
]=]
Cursor.SizeAll = "rbxasset://SystemCursors/SizeAll"

--[=[
	@within Cursor
	@prop SplitNS string

	Hovering over a vertical "split" handle.
]=]
Cursor.SplitNS = "rbxasset://SystemCursors/SplitNS"

--[=[
	@within Cursor
	@prop SplitEW string

	Hovering over a horizontal "split" handle.
]=]
Cursor.SplitEW = "rbxasset://SystemCursors/SplitEW"

--[=[
	@within Cursor
	@prop Forbidden string

	Hovering over a locked/forbidden item.
]=]
Cursor.Forbidden = "rbxasset://SystemCursors/Forbidden"

--[=[
	@within Cursor
	@prop Wait string

	Indicating an action is in progress.
]=]
Cursor.Wait = "rbxasset://SystemCursors/Wait"

--[=[
	@within Cursor
	@prop Busy string

	Indicating the system is busy.
]=]
Cursor.Busy = "rbxasset://SystemCursors/Busy"

--[=[
	@within Cursor
	@prop Cross string

	Hovering over a pinpoint selection area.
]=]
Cursor.Cross = "rbxasset://SystemCursors/Cross"

return table.freeze(Cursor)
