const LogService = game:GetService("LogService")

const fluid = require("@pkg/fluid")

const LogView = require("@components/LogView")

--[=[
	@class useLogs
]=]

--[=[
	@interface Logs
	@within useLogs
	.Messages () -> { LogView.Message }
	.Clear () -> ()
]=]
export type Logs = { Messages: () -> { LogView.Message }, Clear: () -> () }

const LIMIT = 5000
const KINDS: { [Enum.MessageType]: LogView.Kind } = {
	[Enum.MessageType.MessageOutput] = "Output",
	[Enum.MessageType.MessageInfo] = "Info",
	[Enum.MessageType.MessageWarning] = "Warning",
	[Enum.MessageType.MessageError] = "Error",
}

--[=[
	@within useLogs

	The messages of Studio's Output, for `LogView`. It starts with the ones already
	there, counts the repeated ones, and drops the oldest past `limit` (defaults to
	5000). `Clear` empties this list, not the Output of Studio.

	@param limit number?
	@return Logs
]=]
local function useLogs(limit: number?): Logs
	local maximum = limit or LIMIT
	local kept: { LogView.Message } = {}
	local messages = fluid.source({} :: { LogView.Message })
	local scheduled = false
	local alive = true

	local function push(text: string, kind: Enum.MessageType, time: number)
		local last = kept[#kept]
		local name = KINDS[kind] or "Output"

		if last and last.Text == text and last.Kind == name then
			kept[#kept] = { Text = text, Kind = name, Time = time, Count = (last.Count or 1) + 1 }
		else
			table.insert(kept, { Text = text, Kind = name, Time = time, Count = 1 })
		end
	end

	local function publish()
		scheduled = false

		if not alive then
			return
		end

		local extra = #kept - maximum
		if extra > 0 then
			kept = table.move(kept, extra + 1, #kept, 1, {})
		end

		messages(table.clone(kept))
	end

	for _, entry: any in LogService:GetLogHistory() do
		push(entry.message, entry.messageType, entry.timestamp)
	end

	publish()

	fluid.cleanup(
		LogService.MessageOut:Connect(function(text: string, kind: Enum.MessageType)
			push(text, kind, DateTime.now().UnixTimestampMillis / 1000)

			if not scheduled then
				scheduled = true
				task.defer(publish)
			end
		end)
	)

	fluid.cleanup(function()
		alive = false
	end)

	return {
		Messages = messages,
		Clear = function()
			kept = {}
			messages({})
		end,
	}
end

return useLogs
