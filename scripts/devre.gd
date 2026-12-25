class_name Devre
## Bulmaca devresi: her kaynak `devrede() -> bool` verir (plaka, kumanda, göz, terazi...).
## Tüketiciler girdi listesini her adımda yoklar. "!" ile biten yol tersini alır.

static func acik(n: Node, girdi: PackedStringArray, veya := false) -> bool:
	if girdi.is_empty():
		return false
	for y in girdi:
		var ters := y.ends_with("!")
		var alcak := y.ends_with("~")   # su: "çekilmiş mi"
		var k := n.get_node_or_null(NodePath(y.trim_suffix("!").trim_suffix("~")))
		var v: bool = k != null and (k.alcakta() if alcak else k.devrede())
		if ters:
			v = not v
		if veya and v:
			return true
		if not veya and not v:
			return false
	return not veya

## Alandaki toplam ağırlık: Katran 1, katı parça 1, sandık 2.
static func agirlik(n: Node2D, r: Rect2) -> int:
	var q := PhysicsShapeQueryParameters2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	q.shape = s
	q.transform = Transform2D(0.0, r.get_center())
	q.collision_mask = 1 | 4
	var t := 0
	for h in n.get_world_2d().direct_space_state.intersect_shape(q, 16):
		var b: Object = h["collider"]
		if b is Creature:
			t += 1 if b.form == Creature.Form.SOLID else 0
		elif b.has_method("agirlik"):
			t += b.agirlik()
	for y in n.get_tree().get_nodes_in_group("yankilar"):
		t += y.agirlik_alanda(r)
	return t
