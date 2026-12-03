extends ReplacementEffect
class_name ReplaceEventEffect

## Generic full-substitution replacement effect: cancels the original event and
## executes the ReplaceWith$ SVar chain instead.
## Example: "If I would die, I split into Upper half and Lower half instead"
## Works for any Event$ type (Death, DealDamage, etc.) — not specific to death.

func apply_modification(effect_context: Dictionary, _game_context: MatchRuntime) -> Dictionary:
	"""Cancel the original event and mark it as replaced; the caller executes the SVar chain."""
	var modified_context = effect_context.duplicate()
	
	modified_context["event_was_replaced"] = true
	
	print("  🔄 [REPLACEMENT] ", source_card_data.cardName, " event replaced by replacement effect")
	
	# The actual replacement effect (creating tokens, etc.) is handled by the SVar chain
	# which is stored in modifications["effect_name"]
	var replacement_svar = modifications.get("effect_name", "")
	if not replacement_svar.is_empty():
		modified_context["replacement_svar"] = replacement_svar
	
	return modified_context

func validate_parameters(parameters: Dictionary) -> bool:
	# Full-substitution replacements need an effect_name (the SVar to execute)
	return parameters.has("effect_name")

func get_description() -> String:
	var replacement_svar = modifications.get("effect_name", "")
	return "Replace with: " + replacement_svar
