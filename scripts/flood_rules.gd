extends RefCounted

const NEIGHBOURS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]


# Occupancy is determined by tile keys; the caller retains the plant references.
static func impact(tile: Vector2i, terrain: Dictionary, occupied: Dictionary) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	var centre = terrain.get(tile)
	if occupied.has(tile) or not centre or centre.Name != "Water":
		return effects

	for offset in NEIGHBOURS:
		var neighbour: Vector2i = tile + offset
		var info = terrain.get(neighbour)
		var remove_plant: bool = occupied.has(neighbour)
		var place_water: bool = bool(info and info.Placeable and info.Name != "Water")
		if remove_plant or place_water:
			effects.append({
				"tile": neighbour,
				"remove_plant": remove_plant,
				"place_water": place_water,
			})
	return effects
