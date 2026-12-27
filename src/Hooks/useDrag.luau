const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

--[=[
	@class useDrag
]=]

--[=[
	@interface DragOptions
	@within useDrag
	.Began ((position: Vector2, input: InputObject) -> ())?
	.Moved ((position: Vector2) -> ())?
	.Ended (() -> ())?
	.Enabled (() -> boolean)?

	Positions are in the same space as `AbsolutePosition`. `Moved` is also called
	once when the drag begins, right after `Began`.
]=]
export type DragOptions = {
	Began: ((position: Vector2, input: InputObject) -> ())?,
	Moved: ((position: Vector2) -> ())?,
	Ended: (() -> ())?,
	Enabled: (() -> boolean)?,
}

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function getPointer(instance: Instance): Vector2?
	local gui = instance:FindFirstAncestorWhichIsA("PluginGui")
	return if gui then gui:GetRelativeMousePosition() else nil
end

--[=[
	@within useDrag

	Tracks a press-and-drag that starts on the GuiObject the action is attached
	to. The pointer is followed across the whole plugin window, past the edges
	of that object, and the drag also ends when the window loses the focus.

	```lua
	local dragging, bindDrag = useDrag({
		Moved = function(position)
			print(position.X)
		end,
	})
	fluid.create("Frame")({ Active = true, bindDrag })
	```

	@param options DragOptions
	@return fluid.Source<boolean>
	@return fluid.Action
]=]
local function useDrag(options: DragOptions): (fluid.Source<boolean>, fluid.Action)
	local dragging = fluid.source(false)
	local target: GuiObject? = nil
	local lastPointer: Vector2? = nil
	local connections: { RBXScriptConnection } = {}

	local function move(position: Vector2)
		if options.Moved then
			options.Moved(position)
		end
	end

	local function release()
		for _, connection in connections do
			connection:Disconnect()
		end

		table.clear(connections)
	end

	local function stop()
		release()

		if not fluid.untrack(dragging) then
			return
		end

		dragging(false)

		if options.Ended then
			options.Ended()
		end
	end

	local function onInputEnded(input: InputObject)
		if isPointer(input) then
			stop()
		end
	end

	local function follow()
		local object = target
		local pointer = if object then getPointer(object) else nil

		if pointer and lastPointer and pointer ~= lastPointer then
			move(pointer)
		end

		lastPointer = pointer
	end

	local function listen(object: GuiObject)
		release()

		table.insert(
			connections,
			object.InputChanged:Connect(function(input: InputObject)
				local kind = input.UserInputType
				if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
					move(Vector2.new(input.Position.X, input.Position.Y))
				end
			end)
		)

		table.insert(connections, object.InputEnded:Connect(onInputEnded))
		table.insert(connections, UserInputService.InputEnded:Connect(onInputEnded))
		table.insert(connections, UserInputService.WindowFocusReleased:Connect(stop))
		table.insert(connections, RunService.PreRender:Connect(follow))
	end

	local bindDrag = fluid.action(function(instance: Instance)
		local object = instance :: GuiObject
		target = object

		fluid.cleanup(
			object.InputBegan:Connect(function(input: InputObject)
				if not isPointer(input) or (options.Enabled and not options.Enabled()) then
					return
				end

				local position = Vector2.new(input.Position.X, input.Position.Y)
				lastPointer = nil

				if options.Began then
					options.Began(position, input)
				end

				dragging(true)
				listen(object)
				move(position)
			end)
		)

		fluid.cleanup(release)
	end)

	return dragging, bindDrag
end

return useDrag
