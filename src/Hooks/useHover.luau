const RunService = game:GetService("RunService")

const Fluid = require("@pkg/fluid")

const overlayStack = require("@utils/overlayStack")

--[=[
	@class useHover
]=]

type Target = { Object: GuiObject, Entered: Fluid.Source<boolean> }

const targets: { [Target]: true } = {}
const inside: { [Target]: true } = {}

const LEAVE_TIME = 0.1

const roots: { [GuiObject]: true } = {}
const leftAt: { [GuiObject]: number } = {}

local watching: RBXScriptConnection? = nil

local function contains(object: GuiObject, point: Vector2): boolean
	const first = object.AbsolutePosition
	const last = first + object.AbsoluteSize

	return point.X >= first.X - 1 and point.X <= last.X + 1 and point.Y >= first.Y - 1 and point.Y <= last.Y + 1
end

local function isUnder(object: GuiObject, point: Vector2): boolean
	if not contains(object, point) then
		return false
	end

	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible or (current.ClipsDescendants and not contains(current, point)) then
			return false
		end

		current = current.Parent
	end

	return current ~= nil and (not current:IsA("LayerCollector") or current.Enabled)
end

local function setEntered(target: Target, isInside: boolean)
	inside[target] = if isInside then true else nil
	target.Entered(isInside)
end

local function check()
	const pointers: { [PluginGui]: Vector2 } = {}
	const left: { Target } = {}
	const moved: { [PluginGui]: true } = {}

	for target in inside do
		const gui = target.Object:FindFirstAncestorWhichIsA("PluginGui")
		if not gui then
			continue
		end

		const pointer = pointers[gui] or gui:GetRelativeMousePosition()
		pointers[gui] = pointer

		if not isUnder(target.Object, pointer) then
			table.insert(left, target)
			moved[gui] = true
		end
	end

	for _, target in left do
		setEntered(target, false)
	end

	for gui in moved do
		const pointer = pointers[gui]
		const found: { Target } = {}

		for target in targets do
			if not inside[target] and contains(target.Object, pointer) and target.Object:IsDescendantOf(gui) then
				table.insert(found, target)
			end
		end

		for _, target in found do
			if isUnder(target.Object, pointer) then
				setEntered(target, true)
			end
		end
	end

	if watching and next(inside) == nil then
		watching:Disconnect()
		watching = nil
	end
end

local function getWindow(object: GuiObject): GuiObject?
	local current: Instance = object
	while current.Parent and not current.Parent:IsA("PluginGui") do
		current = current.Parent
	end

	return if current.Parent and current:IsA("GuiObject") then current else nil
end

local function watchWindow(window: GuiObject)
	if roots[window] then
		return
	end

	roots[window] = true

	window.MouseLeave:Connect(function()
		leftAt[window] = os.clock()

		const left: { Target } = {}
		for target in inside do
			if target.Object:IsDescendantOf(window) then
				table.insert(left, target)
			end
		end

		for _, target in left do
			setEntered(target, false)
		end
	end)

	window.MouseEnter:Connect(function()
		leftAt[window] = nil
	end)

	window.Destroying:Once(function()
		roots[window] = nil
		leftAt[window] = nil
	end)
end

local function enter(target: Target)
	if inside[target] then
		return
	end

	const window = getWindow(target.Object)
	if window then
		watchWindow(window)

		if os.clock() - (leftAt[window] or 0) < LEAVE_TIME then
			return
		end
	end

	setEntered(target, true)
	watching = watching or RunService.PreRender:Connect(check)
end

--[=[
	@within useHover

	Tracks hover state for whichever GuiObject the returned action is
	attached to. An object under an open popup or dialog does not count as
	hovered.

	Roblox only tells when the pointer moves. While something is hovered in a plugin
	window, this also checks each frame, so that scrolling or folding under a still
	pointer hovers what is now below it.

	```lua
	local hovering, bindHover = useHover()
	Fluid.create("Frame")({ bindHover, ... })
	```

	@return () -> boolean
	@return Fluid.Action
]=]
local function useHover(): (() -> boolean, Fluid.Action)
	local entered = Fluid.source(false)
	local target: Instance? = nil

	local function hovering(): boolean
		return entered() and target ~= nil and not overlayStack.isCovered(target)
	end

	local bindHover = Fluid.action(function(inst: Instance)
		local guiObject = inst :: GuiObject
		target = inst

		const tracked: Target = { Object = guiObject, Entered = entered }
		targets[tracked] = true

		local function onEntered()
			enter(tracked)
		end

		Fluid.cleanup(guiObject.MouseEnter:Connect(onEntered))
		Fluid.cleanup(guiObject.MouseMoved:Connect(onEntered))

		Fluid.cleanup(
			guiObject.MouseLeave:Connect(function()
				setEntered(tracked, false)
			end)
		)

		Fluid.cleanup(function()
			targets[tracked] = nil
			inside[tracked] = nil
		end)
	end)

	return hovering, bindHover
end

return useHover
