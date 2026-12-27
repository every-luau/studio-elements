const ChangeHistoryService = game:GetService("ChangeHistoryService")

const fluid = require("@pkg/fluid")

--[=[
	@class useUndo
]=]

const UNDO_DELAY = 0.4

--[=[
	@within useUndo

	Returns a function to call before each change made to the place. The changes that
	follow each other closely, such as a drag, make one step in the undo history of
	Studio. Without a name nothing is recorded.

	@param name string?
	@return () -> ()
]=]
local function useUndo(name: string?): () -> ()
	local recording: string? = nil
	local lastChange = 0

	local function finish()
		if recording then
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
			recording = nil
		end
	end

	fluid.cleanup(finish)

	return function()
		if not name then
			return
		end

		if not recording then
			recording = ChangeHistoryService:TryBeginRecording(name)
		end

		lastChange += 1
		local change = lastChange

		task.delay(
			UNDO_DELAY,
			function()
				if change == lastChange then
					finish()
				end
			end
		)
	end
end

return useUndo
