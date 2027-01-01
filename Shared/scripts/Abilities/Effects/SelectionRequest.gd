extends RefCounted
class_name SelectionRequest

## Match-local selection payload passed explicitly to MatchRuntime.select_cards().
##
## Usage pattern for direct callers:
##   var request = SelectionRequest.new().with_pool(cards).with_count(1).with_context("my_spell")
##   var result = await game_context.select_cards(request)
##
## Injected result (when fulfilled by Effect.resolve()):
##   null   → player pressed Cancel / skipped
##   []     → player confirmed with no card selected  (binary "yes")
##   [...]  → player selected specific cards
##
## The runtime skips impossible card selections and automatically returns the
## only legal target set. Optional selections retain the choice to decline.
## Empty pools with confirm_text represent explicit confirm/cancel prompts.

# ── Selection pool ────────────────────────────────────────────────────────────
var pool: Array[CardData] = []       ## Cards the player may pick from (empty = binary confirm/cancel)

# ── Count constraints ─────────────────────────────────────────────────────────
var count: int = 1                   ## Required number of cards (used as min and max when no override)
var min_count: int = -1              ## Minimum cards; -1 = use count
var max_count: int = -1              ## Maximum cards; -1 = use count
var is_optional: bool = false        ## If true, 0 selections still counts as complete

# ── UI labels ─────────────────────────────────────────────────────────────────
var confirm_text: String = ""        ## Custom label for the Confirm button (empty = auto-generated)
var description: String = ""         ## Human-readable label shown in the selection description text
var display_min_count: int = -1      ## -1 = use effective bounds
var display_max_count: int = -1      ## -1 = no configured upper bound when display_min_count is set
var display_count_options: Array[String] = []

# ── Routing / injection ───────────────────────────────────────────────────────
var result_key: String = "PlayerSelection"  ## Key injected into effect parameters on completion
var context: String = ""                    ## Debug / selection_type label passed to SelectionManager

# ── Game / animation side ─────────────────────────────────────────────────────
var source_card: CardData = null     ## Effect source; does not request animation
var casting_card: CardData = null    ## Card being cast — drives casting animation (may be null)
var preselected: Array[CardData] = [] ## Pre-selected cards that bypass the UI entirely
var result_parameters: Dictionary = {} ## Count values frozen when this request is prepared.
var cancellation_target: InteractionCoordinator.CancellationScope ## Optional resolution-local cancellation propagation
## Optional, side-effect-free predicate over the complete proposed selection,
## for constraints that cannot be expressed as independent count and pool rules
## (for example, costs with multiple sacrifice requirements). It may be called
## after every selection change as well as when the final answer is revalidated.
var selection_validator: Callable = Callable()

# ── Builder methods ───────────────────────────────────────────────────────────

func with_pool(p: Array[CardData]) -> SelectionRequest:
	pool = p; return self

func with_count(n: int) -> SelectionRequest:
	count = n; return self

func with_min_count(n: int) -> SelectionRequest:
	min_count = n; return self

func with_max_count(n: int) -> SelectionRequest:
	max_count = n; return self

## Mark the selection as optional: 0 selections is still a valid (completed) state.
func optional() -> SelectionRequest:
	is_optional = true; return self

func with_confirm_text(t: String) -> SelectionRequest:
	confirm_text = t; return self

func with_description(d: String) -> SelectionRequest:
	description = d; return self

func with_display_counts(minimum: int, maximum: int) -> SelectionRequest:
	display_min_count = minimum
	display_max_count = maximum
	return self

func with_display_count_options(options: Array[String]) -> SelectionRequest:
	display_count_options = options.duplicate()
	return self

func with_result_key(k: String) -> SelectionRequest:
	result_key = k; return self

func with_context(c: String) -> SelectionRequest:
	context = c; return self

func with_casting_card(c: CardData) -> SelectionRequest:
	source_card = c
	casting_card = c; return self

func with_source_card(c: CardData) -> SelectionRequest:
	source_card = c; return self

func with_preselected(p: Array[CardData]) -> SelectionRequest:
	preselected = p; return self

func with_selection_validator(validator: Callable) -> SelectionRequest:
	selection_validator = validator; return self

# ── Resolved constraints (used by PlayerSelection) ───────────────────────────

func effective_min() -> int:
	return min_count if min_count >= 0 else count

func effective_max() -> int:
	return max_count if max_count >= 0 else count

func accepts_count(cards: Array) -> bool:
	return cards.size() <= effective_max() \
		and (cards.size() >= effective_min() or (is_optional and cards.is_empty()))

func accepts_cards(cards: Array) -> bool:
	var seen: Dictionary = {}
	for card: Variant in cards:
		if not card is CardData or card not in pool or seen.has(card):
			return false
		seen[card] = true
	return true

func accepts(cards: Array) -> bool:
	if not accepts_count(cards) or not accepts_cards(cards):
		return false
	if selection_validator.is_valid() and not bool(selection_validator.call(cards)):
		return false
	return true
