extends RefCounted
class_name VisualOverflowWindow

## A visual window in logical columns. It never changes the underlying formation.
## Fractional end offsets let a resizing window stay flush with the content edge.
var offset: float = 0.0
## The rendered position follows the wheel target without changing it.
var visual_offset: float = 0.0
var capacity: int = 1
var content_columns: int = 0
var _visible_columns: float = 1.0

func configure(new_capacity: int, new_content_columns: int) -> bool:
	capacity = maxi(1, new_capacity)
	_visible_columns = float(capacity)
	content_columns = maxi(0, new_content_columns)
	return set_offset(offset)

## Battlefield bounds are local widths; capacity remains a legacy slot API for hands.
func configure_width(width: float, column_spacing: float, new_content_columns: int) -> bool:
	_visible_columns = maxf(1.0, width / column_spacing) if column_spacing > 0.0 else 1.0
	capacity = ceili(_visible_columns)
	content_columns = maxi(0, new_content_columns)
	return set_offset(offset)

func get_maximum_offset() -> float:
	return maxf(0.0, float(content_columns) - _visible_columns)

func set_offset(value: float) -> bool:
	var clamped: float = clampf(value, 0.0, get_maximum_offset())
	if clamped == offset:
		return false
	offset = clamped
	return true

func scroll(columns: int) -> bool:
	return set_offset(offset + columns)

## Returns the movement in columns, including any clamp after content changes.
func advance(delta: float) -> float:
	var previous: float = visual_offset
	var maximum: float = get_maximum_offset()
	visual_offset = clampf(visual_offset, 0.0, maximum)
	visual_offset = lerpf(visual_offset, offset, 1.0 - exp(-12.0 * maxf(0.0, delta)))
	if absf(visual_offset - offset) < 0.001:
		visual_offset = offset
	return visual_offset - previous

## Reveal the first obscured column of a card, including a two-column Giant.
func reveal(column: int, width: int = 1) -> bool:
	if column < 0:
		return false
	var last: int = column + maxi(1, width) - 1
	if column < offset:
		return set_offset(column)
	if float(last + 1) > offset + _visible_columns:
		return set_offset(float(last + 1) - _visible_columns)
	return false
