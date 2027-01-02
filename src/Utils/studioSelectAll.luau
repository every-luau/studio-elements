const Selection = game:GetService("Selection")

const fluid = require("@pkg/fluid")

const textFocus = require("@utils/textFocus")

--[=[
	@class studioSelectAll

	Studio keeps Ctrl + A for its own "Select All", even over a plugin: the place is selected
	and the text is not. When that happens, this gives the selection back and selects the text
	of the field that is being typed in, or runs what the window under the pointer asked for.

	It only happens while the keyboard is still in another window of Studio. Once it is in the
	plugin, a TextBox keeps Ctrl + A for itself, and no signal says it was pressed.
]=]
type Holder = { Held: boolean, Run: () -> boolean }

const CONTROLS: { [Enum.KeyCode]: true } = {
	[Enum.KeyCode.LeftControl] = true,
	[Enum.KeyCode.RightControl] = true,
	[Enum.KeyCode.LeftMeta] = true,
	[Enum.KeyCode.RightMeta] = true,
}

const holders: { [Holder]: true } = {}
local before: { Instance } = Selection:Get()

const studioSelectAll = {}

local function isSame(first: { Instance }, second: { Instance }): boolean
	if #first ~= #second then
		return false
	end

	for index, instance in first do
		if second[index] ~= instance then
			return false
		end
	end

	return true
end

local function isEverything(instances: { Instance }): boolean
	const found: { [Instance]: true } = {}
	for _, instance in instances do
		if not instance:IsDescendantOf(workspace) then
			return false
		end

		found[instance] = true
	end

	for _, child in workspace:GetChildren() do
		if child:IsA("BasePart") and not child:IsA("Terrain") and not child.Locked and not found[child] then
			return false
		end

		if child:IsA("Model") and not child:IsA("WorldRoot") and not found[child] then
			const part = child:FindFirstChildWhichIsA("BasePart", true)
			if part and not part.Locked then
				return false
			end
		end
	end

	return true
end

local function getAlive(instances: { Instance }): { Instance }
	const alive: { Instance } = {}
	for _, instance in instances do
		if instance:IsDescendantOf(game) then
			table.insert(alive, instance)
		end
	end

	return alive
end

local function run(): boolean
	if textFocus.selectAll() then
		return true
	end

	for holder in holders do
		if holder.Held and holder.Run() then
			return true
		end
	end

	return false
end

--[=[
	@within studioSelectAll

	Looks at a selection that just changed. Call it before reading the selection in a
	`SelectionChanged`: when it gives `true`, the selection is already the one from before.

	@return boolean
]=]
function studioSelectAll.take(): boolean
	const now = Selection:Get()
	if isSame(now, before) then
		return false
	end

	const previous = getAlive(before)
	before = now

	if not isEverything(now) or not run() then
		return false
	end

	before = previous
	Selection:Set(previous)

	return true
end

--[=[
	@within studioSelectAll

	What Ctrl + A does while the pointer is over an object and nothing is being typed.
	`selected` gives `false` to let Studio select everything.

	@param selected () -> boolean
	@return fluid.Action
]=]
function studioSelectAll.bind(selected: () -> boolean): fluid.Action
	return fluid.action(function(instance: Instance)
		const object = instance :: GuiObject
		const holder: Holder = { Held = false, Run = selected }
		holders[holder] = true

		local function follow(isHeld: boolean): (input: InputObject) -> ()
			return function(input)
				if CONTROLS[input.KeyCode] then
					holder.Held = isHeld
				end
			end
		end

		fluid.cleanup(object.InputBegan:Connect(follow(true)))
		fluid.cleanup(object.InputEnded:Connect(follow(false)))
		fluid.cleanup(
			object.MouseLeave:Connect(function()
				holder.Held = false
			end)
		)
		fluid.cleanup(function()
			holders[holder] = nil
		end)
	end)
end

Selection.SelectionChanged:Connect(studioSelectAll.take)

return table.freeze(studioSelectAll)
