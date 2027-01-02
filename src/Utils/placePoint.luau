--[=[
	@class placePoint
]=]

const MIN_GAP = 0.001

--[=[
	@within placePoint

	Puts a point back in a sequence after its time changed. It can go past the points
	around it, and stays between the first and the last one, which never move. `nil` when
	there is no room left at that time.

	@param points { T } -- in order, the point left out
	@param point T -- its time is changed to the one it gets
	@return { T }?
]=]
local function placePoint<T>(points: { T & { Time: number } }, point: T & { Time: number }): { T & { Time: number } }?
	local index = 2
	while index < #points and points[index].Time <= point.Time do
		index += 1
	end

	const low = points[index - 1].Time + MIN_GAP
	const high = points[index].Time - MIN_GAP

	if low > high then
		return nil
	end

	point.Time = math.clamp(point.Time, low, high)

	const placed = table.clone(points)
	table.insert(placed, index, point)

	return placed
end

return placePoint
