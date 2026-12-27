const RunService = game:GetService("RunService")

const fluid = require("@pkg/fluid")

--[=[
	@class useFrame
]=]

--[=[
	@within useFrame

	Calls `callback` with the delta time on every frame while `active` is true,
	and costs nothing the rest of the time.

	@param active () -> boolean
	@param callback (deltaTime: number) -> ()
]=]
local function useFrame(active: () -> boolean, callback: (deltaTime: number) -> ())
	local connection: RBXScriptConnection? = nil

	local function stop()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	fluid.effect(function()
		if not active() then
			stop()
		elseif not connection then
			connection = RunService.PreRender:Connect(callback)
		end
	end)

	fluid.cleanup(stop)
end

return useFrame
