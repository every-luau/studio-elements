// Rebuilds src/Config/BuilderIcons.luau from the icon list of the installed Studio.
// Run it from the project folder after a Studio update: node scripts/builder-icons.mjs
import fs from "node:fs"
import path from "node:path"

const versions = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions")
const inside = "ExtraContent/LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/Icon.lua"

// In the list, but Studio draws nothing for them.
const blank = new Set(["5-g-signal-fair", "5-g-signal-good", "5-g-signal-poor"])

const source = fs
	.readdirSync(versions)
	.map((version) => path.join(versions, version, inside))
	.filter((file) => fs.existsSync(file))
	.sort((a, b) => fs.statSync(b).mtimeMs - fs.statSync(a).mtimeMs)[0]

if (!source) {
	throw new Error(`No Studio with BuilderIcons in ${versions}`)
}

const text = fs.readFileSync(source, "utf8")
const table = text.slice(text.indexOf("return {"))
const names = [...new Set([...table.matchAll(/= "([^"]+)"/g)].map((match) => match[1]))].filter((name) => !blank.has(name)).sort()

const output = `--[=[
	@class BuilderIcons

	The icon font Roblox ships with Studio and draws its own menus with: ${names.length}
	icons, each one outlined or filled. \`Icon\` and every \`Icon\` prop take these
	names. Roblox does not document the font, so an icon can change or go away with
	an update.

	Written by \`scripts/builder-icons.mjs\`.
]=]

const FAMILY = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"

--[=[
	@type Name string
	@within BuilderIcons

	The name of an icon, such as "trash-can" or "magnifying-glass".
]=]
export type Name =
${names.map((name) => `	| "${name}"`).join("\n")}

local Names: { string } = {
${names.map((name) => `	"${name}",`).join("\n")}
}

--[=[
	@interface BuilderIcons
	@within BuilderIcons
	.Names { string }
	.Regular Font
	.Filled Font

	\`Names\` is sorted.
]=]
return table.freeze({
	Names = table.freeze(Names),
	Regular = Font.new(FAMILY, Enum.FontWeight.Regular),
	Filled = Font.new(FAMILY, Enum.FontWeight.Bold),
})
`

fs.writeFileSync("src/Config/BuilderIcons.luau", output)
console.log(`${names.length} icons from ${source}`)
