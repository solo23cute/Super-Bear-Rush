extends RefCounted
class_name ArmyverseCosmos
## Deterministic on-demand generator for the SpriteHollow millionfold cosmos.
## 1,000,000 Puffle bloodlines, 100 galaxies, 10,000 worlds, 400 food powers.
const BLOODLINE_COUNT := 1000000
const GALAXY_COUNT := 100
const WORLD_COUNT := 10000
const DISH_COUNT := 400
const WORLDS_PER_GALAXY := 100
const STEMS := ["Star", "Moon", "Nova", "Void", "Frost", "Ember", "Tide", "Grove", "Storm", "Prism"]
const SUFFIX_A := ["", "a", "ion", "is", "yx", "ora", "ine", "ath", "ul", "eth"]
const SUFFIX_B := ["en", "ar", "um", "elle", "oth", "ix", "une", "ael", "ys", "or"]
const SUFFIX_C := ["ic", "al", "ine", "or", "ara", "eon", "ith", "us", "ym", "ath"]
const ELEMENTS := ["star", "moon", "crystal", "void", "frost", "ember", "tide", "grove", "storm", "prism"]
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary", "mythic", "ancient", "divine", "cosmic", "celestial"]
const DISH_BASES := ["Moonberry", "Starfruit", "Crystal", "Ember", "Tide", "Grove", "Storm", "Prism", "Void", "Nova", "Honey", "Frost", "Solar", "Lunar", "Comet", "Dusk", "Dawn", "Mist", "Coral", "Amber"]
const DISH_STYLES := ["Tart", "Pie", "Stew", "Sorbet", "Broth", "Cake", "Roll", "Jam", "Fizz", "Latte", "Pudding", "Skewer", "Bun", "Cream", "Tea", "Crisp", "Muffin", "Soup", "Gelato", "Toast"]
const DISH_EFFECTS := ["magnet", "shield", "boost", "freeze", "spring", "glide", "dash", "collector", "rainbow_dash", "double_rewards"]
const MODEL_ARCHETYPES := ["blue_puffle", "crystal_creature", "fluffy_creature", "donut_sphere", "puffle", "penguin2"]

static func _fold(id: int, size: int) -> int:
	return posmod(maxi(id, 1) - 1, size)

static func _token(index: int, suffixes: Array) -> String:
	return String(STEMS[posmod(index, 100) / 10]) + String(suffixes[posmod(index, 10)])

static func galaxy(id: int) -> Dictionary:
	var n := _fold(id, GALAXY_COUNT)
	return {"id": n + 1, "name": _token(n, SUFFIX_A) + " Spiral", "element": ELEMENTS[n % 10], "world_start": n * 100 + 1, "world_end": (n + 1) * 100}

static func world(id: int) -> Dictionary:
	var n := _fold(id, WORLD_COUNT)
	var g := galaxy(int(n / 100) + 1)
	return {"id": n + 1, "name": _token(n % 100, SUFFIX_B) + " " + ["Reach", "Deep", "Haven", "Drift", "Cradle"][n % 5], "galaxy_id": g.id, "galaxy": g.name, "element": ELEMENTS[n % 10], "stage": n % 100 + 1, "dish_id": n % 400 + 1}

static func dish(id: int) -> Dictionary:
	var n := _fold(id, DISH_COUNT)
	var w := world(n * 37 + 1)
	return {"id": n + 1, "name": DISH_BASES[n % 20] + " " + DISH_STYLES[int(n / 20) % 20], "kind": ["meal", "drink", "snack"][n % 3], "effect": DISH_EFFECTS[n % 10], "duration": 6 + n % 7, "potency": 1 + n % 4, "world_id": w.id, "galaxy_id": w.galaxy_id}

static func bloodline(id: int) -> Dictionary:
	var n := _fold(id, BLOODLINE_COUNT)
	var seed := hash(str(n + 1))
	var g := int(n / 10000) + 1
	var w := int(n / 100) + 1
	return {"id": n + 1, "species_id": n + 1, "name": _token(n % 100, SUFFIX_A) + " " + _token(int(n / 100) % 100, SUFFIX_B) + " " + _token(int(n / 10000) % 100, SUFFIX_C), "element": ELEMENTS[n % 10], "rarity": RARITIES[posmod(seed, 10)], "family_id": posmod(n, 300) + 1, "galaxy_id": g, "world_id": w, "ability": ["Nova Burst", "Gravity Warp", "Starbeam", "Tide Surge", "Prism Ward"][posmod(seed >> 4, 5)], "model_id": MODEL_ARCHETYPES[posmod(n, MODEL_ARCHETYPES.size())]}

static func galaxy_level(id: int) -> Dictionary:
	var g := galaxy(id)
	return {"id": g.id, "name": g.name, "first_world": g.world_start, "last_world": g.world_end, "element": g.element, "world_count": WORLDS_PER_GALAXY, "portal_type": "galaxy"}

static func counts() -> Dictionary:
	return {"bloodlines": BLOODLINE_COUNT, "galaxies": GALAXY_COUNT, "worlds": WORLD_COUNT, "dishes": DISH_COUNT}
