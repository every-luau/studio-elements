const RunService = game:GetService("RunService")
const GuiService = game:GetService("GuiService")

const fluid = require("@pkg/fluid")
const ripple = require("@pkg/ripple")

const Motion = require("@config/Motion")

--[=[
	@class useAnimation
]=]

--[=[
	@within useAnimation

	Follows `target` with an animation: every time a source read by `target`
	changes, the returned getter moves to the new value over `transition`
	(`Motion.Fast` by default) instead of jumping to it. `transition` can be a
	getter, read each time the target changes.

	Nothing runs while the value is at rest, and everything snaps when the user
	asked their system for reduced motion. A change of `key` also snaps, for a row
	that starts showing another item.

	```lua
	local scale = useAnimation(function()
		return if open() then 1 else 0
	end, Motion.Snappy)
	```

	@param target () -> T
	@param transition (Motion.Transition | () -> Motion.Transition)?
	@param key (() -> any)?
	@return () -> T
]=]
local function useAnimation<T>(
	target: () -> T,
	transition: (Motion.Transition | (() -> Motion.Transition))?,
	key: (() -> any)?
): (() -> T)
	local value = fluid.source(nil :: any)
	local motion: any = nil
	local connection: RBXScriptConnection? = nil
	local lastGoal: any = nil
	local lastKey: any = nil
	local started = false

	local function rest()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	local function wake()
		if connection then
			return
		end

		connection = RunService.PreRender:Connect(function(deltaTime: number)
			local position = motion:step(deltaTime)

			if motion:idle() then
				rest()
			end

			value(position)
		end)
	end

	local function animate(goal: T)
		local current = if type(transition) == "function" then fluid.untrack(transition) else transition
		local options: Motion.Transition = current or Motion.Fast

		if not motion then
			motion = ripple.createMotion(fluid.untrack(value))
		end

		if options.spring then
			motion:spring(goal, options.spring)
		else
			motion:tween(goal, options.tween)
		end

		wake()
	end

	fluid.effect(function()
		local goal = target()
		local nextKey = if key then key() else nil
		local snaps = not started or nextKey ~= lastKey or GuiService.ReducedMotionEnabled
		local changed = goal ~= lastGoal

		started = true
		lastKey = nextKey
		lastGoal = goal

		if snaps then
			rest()
			motion = nil
			value(goal)
		elseif changed then
			animate(goal)
		end
	end)

	fluid.cleanup(rest)

	return value
end

return useAnimation
