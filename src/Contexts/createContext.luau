--[=[
	@class createContext

	Fluid has no built-in context: components are plain functions that build
	instances eagerly rather than a reconciled tree, so "providing" a value
	just means pushing it for the duration of a synchronous build callback
	and popping it afterwards, instead of React's tree-scoped provider.
]=]

--[=[
	@interface Context<T>
	@within createContext
	.Provide <R>(value: T, build: () -> R) -> R
	.Consume () -> T
]=]
export type Context<T> = {
	Provide: <R>(value: T, build: () -> R) -> R,
	Consume: () -> T,
}

--[=[
	@within createContext

	@param defaultValue T
	@return Context<T>
]=]
local function createContext<T>(defaultValue: T): Context<T>
	local stack: { T } = { defaultValue }

	local function Provide<R>(value: T, build: () -> R): R
		table.insert(stack, value)
		local ok, result = pcall(build)
		table.remove(stack)

		if not ok then
			error(result, 0)
		end

		return result
	end

	local function Consume(): T
		return stack[#stack]
	end

	return {
		Provide = Provide,
		Consume = Consume,
	}
end

return createContext
