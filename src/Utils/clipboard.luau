const Debris = game:GetService("Debris")
const UserInputService = game:GetService("UserInputService")

--[=[
	@class clipboard

	Roblox keeps `StudioService:CopyToClipboard` to itself, so this presses Ctrl+C
	for the user in a text box nobody sees. The idea comes from mvyasu and
	judash399 on the developer forum.

	:::caution
	It relies on `UserInputService:CreateVirtualInput`, which is made for tests. Use
	the real function the day Roblox opens it to plugins. There is no way to read
	the clipboard: Studio ignores a simulated Ctrl+V, see `PasteButton`.
	:::
]=]

const MAX_LENGTH = 200_000
const LIFETIME = 0.15

const clipboard = {}

--[=[
	@within clipboard

	Copies `text`. `from` is any object of the window the user clicked in. Returns
	`false` when it could not be done.

	@param text string
	@param from Instance
	@return boolean
]=]
function clipboard.copy(text: string, from: Instance): boolean
	if text == "" or #text > MAX_LENGTH then
		return false
	end

	local window = from:FindFirstAncestorWhichIsA("PluginGui")
	local screen: ScreenGui? = nil

	if not window then
		local gui = Instance.new("ScreenGui")
		gui.Archivable = false
		gui.Parent = Debris
		screen = gui
	end

	local textBox = Instance.new("TextBox")
	textBox.Name = "Clipboard"
	textBox.Archivable = false
	textBox.ClearTextOnFocus = false
	textBox.MultiLine = true
	textBox.TextEditable = false
	textBox.TextTransparency = 1
	textBox.BackgroundTransparency = 1
	textBox.Size = UDim2.fromOffset(1, 1)
	textBox.Position = UDim2.fromOffset(-10, -10)
	textBox.Text = text
	textBox.Parent = window or screen

	local ok = pcall(function()
		textBox:CaptureFocus()
		textBox.SelectionStart = 1
		textBox.CursorPosition = #textBox.Text + 1

		local input: any = UserInputService:CreateVirtualInput(window)
		input:SendKey(true, Enum.KeyCode.LeftControl)
		input:SendKey(true, Enum.KeyCode.C)
		input:SendKey(false, Enum.KeyCode.C)
		input:SendKey(false, Enum.KeyCode.LeftControl)
	end)

	task.delay(
		LIFETIME,
		function()
			textBox:ReleaseFocus()
			textBox:Destroy()

			if screen then
				screen:Destroy()
			end
		end
	)

	return ok
end

return table.freeze(clipboard)
