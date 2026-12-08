extends SceneTree

func _initialize():
	var art = load("res://gui/overlays/cafe/recipe_art.gd")
	var ok = true
	for i in range(art.RECIPES.size()):
		var recipe = art.RECIPES[i].split(",")
		recipe.reverse()
		var texture = art.dish("plate:" + ",".join(recipe))
		ok = ok and texture != null and texture.region.position == Vector2((i % 4)*256, floor(i/4.0)*256)
	ok = ok and art.dish("plate:burned") == null and art.dish("unknown-order") == null
	print("QA: asociaciones de recetas ",ok)
	quit(0 if ok else 2)
