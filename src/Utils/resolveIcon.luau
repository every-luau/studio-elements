const BuilderIcons = require("@config/BuilderIcons")

const FILLED_SUFFIX = "-filled"
const FALLBACK = "circle-question"

--[=[
	@class resolveIcon
]=]

--[=[
	@interface Image
	@within resolveIcon
	.Image string
	.ImageRectOffset Vector2?
	.ImageRectSize Vector2?
	.Tinted boolean?

	An image with its own colors, or a part of one. `Tinted` colors a white image
	like the text.
]=]
export type Image = {
	Image: string,
	ImageRectOffset: Vector2?,
	ImageRectSize: Vector2?,
	Tinted: boolean?,
}

--[=[
	@type IconLike BuilderIcons.Name | string | number | Image
	@within resolveIcon

	What every `Icon` prop takes:

	- the name of a Studio icon, "star", or "star-filled" for the filled one
	- an image, "rbxassetid://123", tinted like the text
	- the id of an image, `123` or "123"
	- an `Image`, to keep its colors
]=]
export type IconLike = BuilderIcons.Name | string | number | Image

export type Icon = {
	Glyph: string?,
	Filled: boolean,
	Image: string,
	ImageRectOffset: Vector2,
	ImageRectSize: Vector2,
	Tinted: boolean,
}

local known: { [string]: true } = {}
for _, name in BuilderIcons.Names do
	known[name] = true
end

local function fromImage(image: string): Icon
	return {
		Glyph = nil,
		Filled = false,
		Image = image,
		ImageRectOffset = Vector2.zero,
		ImageRectSize = Vector2.zero,
		Tinted = true,
	}
end

local function fromName(name: string): Icon
	local icon = fromImage("")

	if known[name] then
		icon.Glyph = name
		return icon
	end

	local outlined = if string.sub(name, -#FILLED_SUFFIX) == FILLED_SUFFIX then string.sub(name, 1, -#FILLED_SUFFIX - 1)
		else name

	icon.Glyph = if known[outlined] then outlined else FALLBACK
	icon.Filled = outlined ~= name

	return icon
end

--[=[
	@within resolveIcon

	Reads an `IconLike`. Returns `nil` for `nil` and for an empty string. A name the
	font does not have gives a question mark.

	@param icon IconLike?
	@return Icon?
]=]
local function resolveIcon(icon: IconLike?): Icon?
	if icon == nil or icon == "" then
		return nil
	end

	if type(icon) == "table" then
		return {
			Glyph = nil,
			Filled = false,
			Image = icon.Image,
			ImageRectOffset = icon.ImageRectOffset or Vector2.zero,
			ImageRectSize = icon.ImageRectSize or Vector2.zero,
			Tinted = icon.Tinted == true,
		}
	end

	local text = tostring(icon)
	if string.match(text, "^%d+$") then
		return fromImage(`rbxassetid://{text}`)
	end

	return if string.find(text, "://", 1, true) then fromImage(text) else fromName(text)
end

return resolveIcon
