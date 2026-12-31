class_name BearStyle
extends RefCounted
## Rollo-style customisation for Super Bear Rush: equippable ground
## trails and unlockable bear variants, in the bear's own art style.
##
## Everything here is earned with coins the bear collects in play.
## There is no real-money price on anything, no shop outside the game,
## and no server: ownership lives in the local profile only.

## One trail definition:
##   id, name, price (coins; 0 = owned from the start),
##   style: "ribbon" | "fire" | "lightning" | "rainbow",
##   colors: the paint colours along the ribbon,
##   width: ribbon width in metres.
static func trails() -> Array:
	return [
		{"id": "meadow", "name": "Meadow Ribbon", "price": 0, "style": "ribbon",
			"colors": [Color(0.45, 0.85, 0.35), Color(0.25, 0.65, 0.30)], "width": 0.55},
		{"id": "berry", "name": "Berry Ribbon", "price": 300, "style": "ribbon",
			"colors": [Color(0.98, 0.40, 0.62), Color(0.85, 0.20, 0.45)], "width": 0.55},
		{"id": "honey", "name": "Honey Glow", "price": 500, "style": "ribbon",
			"colors": [Color(1.0, 0.78, 0.25), Color(0.95, 0.55, 0.10)], "width": 0.6},
		{"id": "ember", "name": "Ember Fire", "price": 900, "style": "fire",
			"colors": [Color(1.0, 0.45, 0.08), Color(1.0, 0.75, 0.20)], "width": 0.7},
		{"id": "wildfire", "name": "Wildfire", "price": 1400, "style": "fire",
			"colors": [Color(0.95, 0.22, 0.05), Color(1.0, 0.55, 0.10)], "width": 0.8},
		{"id": "volt", "name": "Volt Spark", "price": 1200, "style": "lightning",
			"colors": [Color(0.45, 0.85, 1.0), Color(0.95, 0.99, 1.0)], "width": 0.4},
		{"id": "storm", "name": "Storm Arc", "price": 1800, "style": "lightning",
			"colors": [Color(0.65, 0.45, 1.0), Color(0.85, 0.75, 1.0)], "width": 0.45},
		{"id": "rainbow", "name": "Rainbow Rush", "price": 2500, "style": "rainbow",
			"colors": [Color(1.0, 0.35, 0.35), Color(0.45, 0.9, 0.45)], "width": 0.6},
	]

static func trail_by_id(id: String) -> Dictionary:
	for t in trails():
		if String(t["id"]) == id:
			return t
	return trails()[0]

## One bear variant: fur / dark fur (legs, ears) / belly+muzzle / accent
## (scarf + shoes). Prices are coins earned in play, like the trails.
static func variants() -> Array:
	return [
		{"id": "classic", "name": "Classic Bear", "price": 0,
			"fur": Color(0.42, 0.25, 0.13), "fur_dark": Color(0.33, 0.19, 0.10),
			"belly": Color(0.96, 0.87, 0.72), "accent": Color(0.85, 0.16, 0.16)},
		{"id": "honey", "name": "Honey Bear", "price": 600,
			"fur": Color(0.78, 0.55, 0.20), "fur_dark": Color(0.62, 0.42, 0.14),
			"belly": Color(0.99, 0.92, 0.75), "accent": Color(0.55, 0.30, 0.08)},
		{"id": "berry", "name": "Berry Bear", "price": 800,
			"fur": Color(0.72, 0.38, 0.48), "fur_dark": Color(0.55, 0.27, 0.38),
			"belly": Color(0.98, 0.88, 0.82), "accent": Color(0.45, 0.25, 0.75)},
		{"id": "mint", "name": "Mint Bear", "price": 900,
			"fur": Color(0.45, 0.72, 0.55), "fur_dark": Color(0.33, 0.55, 0.42),
			"belly": Color(0.95, 0.99, 0.92), "accent": Color(0.95, 0.55, 0.25)},
		{"id": "midnight", "name": "Midnight Bear", "price": 1200,
			"fur": Color(0.25, 0.28, 0.42), "fur_dark": Color(0.17, 0.19, 0.30),
			"belly": Color(0.82, 0.86, 0.95), "accent": Color(0.25, 0.75, 0.90)},
		{"id": "sunset", "name": "Sunset Bear", "price": 1500,
			"fur": Color(0.85, 0.48, 0.22), "fur_dark": Color(0.66, 0.35, 0.15),
			"belly": Color(0.99, 0.90, 0.72), "accent": Color(0.15, 0.60, 0.60)},
		{"id": "frost", "name": "Frost Bear", "price": 2000,
			"fur": Color(0.82, 0.88, 0.94), "fur_dark": Color(0.62, 0.70, 0.82),
			"belly": Color(0.99, 0.99, 1.0), "accent": Color(0.85, 0.16, 0.16)},
	]

static func variant_by_id(id: String) -> Dictionary:
	for v in variants():
		if String(v["id"]) == id:
			return v
	return variants()[0]
