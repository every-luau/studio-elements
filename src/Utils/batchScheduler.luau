const fluid = require("@pkg/fluid")

--[=[
	@class batchScheduler
	@ignore

	Fluid defers each fixed property and each child on a thread of its own, so they
	land one by one on instances that are already on screen, and each one makes Studio
	lay out the panel again. This keeps them in one list, in the same order, that
	`flush` can empty while what was built is still out of the tree.
]=]
const batchScheduler = {}

type Job = {
	Callback: (...any) -> (),
	Arguments: { any },
	Count: number,
}

const interface = (fluid :: any).__SCHEDULER_INTERFACE
const original = if interface then interface.defer else nil

local queue: { Job } = {}
local head = 1
local scheduled = false

local function run()
	while head <= #queue do
		local job = queue[head]
		head += 1

		local ok, message = pcall(job.Callback, table.unpack(job.Arguments, 1, job.Count))
		if not ok then
			task.spawn(error, message, 0)
		end
	end

	queue = {}
	head = 1
end

local function runLater()
	scheduled = false
	run()
end

local function isBinding(callback: (...any) -> ()): boolean
	return string.find(debug.info(callback, "s"), "bind", 1, true) ~= nil
end

--[=[
	@within batchScheduler
	Applies everything that waits now.
]=]
function batchScheduler.flush()
	if head <= #queue then
		task.spawn(run)
	end
end

if interface then
	interface.defer = function(callback: (...any) -> (), ...: any): any
		if not isBinding(callback) then
			return original(callback, ...)
		end

		table.insert(queue, { Callback = callback, Arguments = { ... }, Count = select("#", ...) })

		if not scheduled then
			scheduled = true
			task.defer(runLater)
		end

		return nil
	end
end

return table.freeze(batchScheduler)
