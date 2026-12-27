const fluid = require("@pkg/fluid")

--[=[
	@class useToasts
]=]

export type Kind = "Info" | "Success" | "Warning" | "Error"

--[=[
	@interface ToastOptions
	@within useToasts
	.Text string
	.Title string?
	.Kind ("Info" | "Success" | "Warning" | "Error")?
	.Duration number?
	.Action { Text: string, Activated: () -> () }?

	`Duration` is in seconds (defaults to 4); 0 keeps the toast until it is
	closed. `Action` adds a button, which also closes the toast.
]=]
export type ToastOptions = {
	Text: string,
	Title: string?,
	Kind: Kind?,
	Duration: number?,
	Action: { Text: string, Activated: () -> () }?,
}

export type Toast = {
	Id: number,
	Options: ToastOptions,
	Open: fluid.Source<boolean>,
}

--[=[
	@interface Toasts
	@within useToasts
	.Items () -> { Toast }
	.Show (options: ToastOptions | string) -> number
	.Dismiss (id: number) -> ()

	`Show` returns the id that `Dismiss` takes.
]=]
export type Toasts = {
	Items: () -> { Toast },
	Show: (options: ToastOptions | string) -> number,
	Dismiss: (id: number) -> (),
}

const MAX_TOASTS = 5
const LEAVE_TIME = 0.3

--[=[
	@within useToasts

	The list of messages a `Toaster` shows, and the function to add one. The
	oldest leaves when a sixth one comes.

	```lua
	local toasts = useToasts()

	Background({
		Toaster({ Toasts = toasts }),
	})

	toasts.Show({ Text = "Saved", Kind = "Success" })
	```

	@return Toasts
]=]
local function useToasts(): Toasts
	local items = fluid.source({} :: { Toast })
	local lastId = 0

	local function remove(toast: Toast)
		local nextItems = table.clone(fluid.untrack(items))
		local index = table.find(nextItems, toast)

		if index then
			table.remove(nextItems, index)
			items(nextItems)
		end
	end

	local function close(toast: Toast)
		if fluid.untrack(toast.Open) then
			toast.Open(false)
			task.delay(LEAVE_TIME, remove, toast)
		end
	end

	return {
		Items = items,
		Show = function(options)
			lastId += 1

			local toast: Toast = {
				Id = lastId,
				Options = if type(options) == "string" then { Text = options } else options,
				Open = fluid.source(true),
			}

			local nextItems = table.clone(fluid.untrack(items))
			table.insert(nextItems, toast)
			items(nextItems)

			for index = 1, #nextItems - MAX_TOASTS do
				close(nextItems[index])
			end

			return toast.Id
		end,
		Dismiss = function(id)
			for _, toast in fluid.untrack(items) do
				if toast.Id == id then
					close(toast)
				end
			end
		end,
	}
end

return useToasts
