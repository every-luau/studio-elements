local createContext = require("./createContext")

--[=[
	@class ResizableContext

	The handles around the panel being built, so that a `Resizable` nested in
	another one can put a corner where its own handle meets one of them.
]=]

--[=[
	@interface Handle
	@within ResizableContext
	.Begin (pointer: Vector2) -> ()
	.Move (pointer: Vector2) -> ()
	.End () -> ()
	.Center () -> Vector2
	.Cornered (active: boolean) -> ()
	.Attach (other: Handle) -> () -> ()

	`Center` is the middle of the handle in the window. `Cornered` lights the
	handle while a corner it belongs to is hovered or dragged. `Attach` adds a
	corner where `other` meets this handle, and returns what removes it.
]=]
export type Handle = {
	Begin: (pointer: Vector2) -> (),
	Move: (pointer: Vector2) -> (),
	End: () -> (),
	Center: () -> Vector2,
	Cornered: (active: boolean) -> (),
	Attach: (other: Handle) -> () -> (),
}

--[=[
	@interface Edges
	@within ResizableContext
	.Left Handle?
	.Right Handle?
	.Top Handle?
	.Bottom Handle?
]=]
export type Edges = {
	Left: Handle?,
	Right: Handle?,
	Top: Handle?,
	Bottom: Handle?,
}

return createContext({} :: Edges)
