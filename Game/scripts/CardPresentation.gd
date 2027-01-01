extends RefCounted
class_name CardPresentation

## Display-only snapshots: never register abilities, zones, or gameplay views.
static func snapshot(source: CardData, text: Variant = null) -> CardData:
	var data: CardData = CardData.new()
	data.cardName = source.cardName
	data.cardArt = source.cardArt
	data.goldCost = source.effective_gold_cost()
	data.x_cost_count = source.x_cost_count
	data.colors = source.get_effective_colors()
	data.rarity = source.rarity
	data._types = source._types.duplicate()
	data._subtypes = source._subtypes.duplicate()
	if source.has_meta("presentation_type_label"):
		data.set_meta("presentation_type_label", source.get_meta("presentation_type_label"))
	data._power = source.power
	data._toughness = source.toughness
	data.durability = source.durability
	data.countdown = source.countdown
	data.text_box = source.text_box if text == null else str(text)
	data.text_box_small = source.text_box_small if text == null else str(text)
	if text == null:
		data._keywords.assign(source.keywords)
		data.printed_keywords = source.printed_keywords.duplicate()
	data.playerControlled = source.playerControlled
	data.playerOwned = source.playerOwned
	data.is_facedown = false
	return data

static func create_view(parent: Node, source: CardData, text: Variant = null, pick_layer: int = 0) -> Card:
	var scene: PackedScene = preload("res://Game/scenes/Card.tscn")
	var card: Card = scene.instantiate() as Card
	card.set_meta("presentation_only", true)
	card.collision_layer = pick_layer
	card.collision_mask = 0
	card.input_ray_pickable = pick_layer != 0
	card.setData(snapshot(source, text))
	parent.add_child(card)
	return card

static func release_view(card: Card) -> void:
	if is_instance_valid(card):
		card.collision_layer = 0
		card.hide()
		var completion: CardAnimator.Playback = card.getAnimator().cancel_animation()
		var completed: bool = await completion.wait()
		if not completed and is_instance_valid(card) and not card.is_queued_for_deletion():
			push_error("CardPresentation: unable to finish animations before releasing the view")
		if is_instance_valid(card):
			card.queue_free()
