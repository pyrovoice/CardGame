extends RefCounted

# Test-owned templates. These strings are deliberately independent of Cards/;
# changes to playable cards must not implicitly change test scenarios.
const DEFINITIONS: Dictionary = {
	"fixture coin none": "Name:Fixture Copper\nTypes:Coin\nCoinBonus:None",
	"fixture coin gold": "Name:Fixture Gold\nTypes:Coin\nCoinBonus:Gold",
	"fixture coin archetype": "Name:Fixture Archetype\nTypes:Coin\nCoinBonus:Archetype",
	"fixture coin draw": "Name:Fixture Draw\nTypes:Coin\nCoinBonus:Draw",
	"declaration saboteur": (
		"Name:Declaration Saboteur\nTypes:Creature Punglynd\nPower:2\nToughness:3\n" +
		"T:Mode$ AttackerDeclaration | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ Damage\n" +
		"SVar:Damage$ DealDamage | NumDmg$ 1 | Affected$ OpponentLife | Location$ Source | SubAbility$ Penalty\n" +
		"SVar:Penalty$ CreateDelayedEffect | TriggerEvent$ ControllerWinsCombat | Location$ Source | LingeringText$ Test combat penalty. | Effect$ LoseGold | Timing$ NextTurn | Recipient$ OpponentAtLocation | AmountFrom$ CombatDecision.OpponentLifeDamage"),
	"lki trigger source": (
		"Name:LKI Trigger Source\nColor:Red\nTypes:Creature Witness\nPower:2\nToughness:20\n" +
		"T:Mode$ StartAttack | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ PowerHit\n" +
		"SVar:PowerHit$ DealDamage | Affected$ OpponentLife | Location$ Source | NumDmg$ Card.Source.Power"),
	"lki layered source": (
		"Name:LKI Layered Source\nColor:Red\nTypes:Creature Witness\nPower:2\nToughness:20\nK:Trample\n" +
		"S:AB$ Pump | PowerBonus$ 1 | ToughnessBonus$ 2 | CountValid$ Creature"),
	"lki spell source": "Name:LKI Spell Source\nTypes:Creature Witness\nPower:2\nToughness:20",
	"lki spell victim": (
		"Name:LKI Spell Victim\nTypes:Creature Witness\nPower:1\nToughness:30\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | ExhaustsOnUse$ False | Execute$ NoticeHit\n" +
		"SVar:NoticeHit$ AddGold | Amount$ 1"),
	"lki compound spell": (
		"Name:LKI Compound Spell\nManaCost:1\nTypes:Spell\n" +
		"E:$ DealDamage | SourceValidTargets$ Creature+Card.YouCtrl | ValidTgts$ Creature+Card.OppCtrl | NumDmg$ Card.SourceTarget.Power"),
	"goblin": "Name:goblin\nTypes:Creature Goblin\nPower:1\nToughness:1",
	"bone": "Name:Bone\nTypes:Artifact Skeleton",
	"upper half": "Name:Upper half\nTypes:Creature Zombie\nPower:1\nToughness:1",
	"lower half": "Name:Lower half\nTypes:Creature Zombie\nPower:1\nToughness:1",
	"opp1": "Name:Opp1\nManaCost:1\nTypes:Creature\nPower:1\nToughness:1",
	"opp2": "Name:Opp2\nManaCost:2\nTypes:Creature\nPower:2\nToughness:2",
	"opp3": "Name:Opp3\nManaCost:3\nTypes:Creature\nPower:3\nToughness:3",
	"late hero": (
		"Name:Late Hero\nColor:Red\nRarity:Common\nManaCost:3\nTypes:Creature Punglynd\nPower:3\nToughness:4\n" +
		"AC:$ CostReduction | Amount$ FightsWonThisTurn"),
	"punglynd prince": (
		"Name:Punglynd Prince\nColor:Red\nRarity:Mythic\nManaCost:1\nTypes:Legendary Creature Punglynd Child\nPower:0\nToughness:0\n" +
		"T:Mode$ CardEnters | Origin$ Any | Destination$ Battlefield | ValidCard$ Card.Self | Execute$ TrigCreateCard | TriggerDescription$ Whenever CARDNAME enters or attack, a Punglynd Child is born.\n" +
		"SVar:TrigCreateCard$ CreateCard | Num$ 1 | Pool$ Archetype.Punglynd | Modif$ fleeting"),
	"test corrupted reward": "Name:Test Corrupted Reward\nTypes:Creature Punglynd\nPower:1\nToughness:1",
	"goblin kid": "Name:Goblin Kid\nManaCost:0\nTypes:Creature Goblin\nPower:1\nToughness:1",
	"goblin pair": (
		"Name:Goblin pair\nManaCost:1\nTypes:Creature Goblin\nPower:1\nToughness:1\n" +
		"T:Mode$ CardEnters | Origin$ Any | Destination$ Battlefield | ValidCard$ Card.Self | Execute$ TrigToken | TriggerDescription$ When CARDNAME enters, create a 1/1 Goblin creature token at the same location.\n" +
		"SVar:TrigToken$ CreateToken | TokenScript$ goblin\n" +
		"CardText:When CARDNAME enters, create a 1/1 Goblin creature token at the same location."),
	"goblin boss": (
		"Name:Goblin Boss\nTypes:Legendary Creature Goblin\nPower:5\nToughness:5\n" +
		"CC:$ Card.YouCtrl+Goblin\n" +
		"AC:$ SacrificePermanent | ValidCard$ Card.YouCtrl+Goblin | Count 2\n" +
		"CardText:Cast CARDNAME only if you control a Goblin permanent. As an additional cost to cast CARDNAME, sacrifice 2 Goblin permanents you control."),
	"growth": (
		"Name:Growth\nManaCost:1\nTypes:Spell\n" +
		"E:$ Pump | ValidTgts$ Creature | PowerBonus$ 3 | ToughnessBonus$ 3 | Duration$ EndOfTurn | SpellDescription$ Target creature gets +3/+3 this turn."),
	"eyepatch the pirate": (
		"Name:Eyepatch the Pirate\nTypes:Creature Goblin\nPower:1\nToughness:1\n" +
		"T:Mode$ CardEnters | Origin$ Any | Destination$ Battlefield | ValidCard$ Card.Other+Goblin | ValidActivatingPlayer$ You | Execute$ PlayMe | TriggerZones$ Deck | TriggerDescription$ When a goblin enters play, if Eyepatch the Pirate is in your deck, play it for free.\n" +
		"SVar:PlayMe$ Cast | Target$ Self\n" +
		"CardText:When a goblin enters play, if Eyepatch the Pirate is in your deck, play it for free."),
	"goblin emblem": (
		"Name:Goblin Emblem\nManaCost:4\nTypes:Relic Goblin\n" +
		"R:Event$ CreateToken | ActiveZones$ Battlefield | ValidToken$ Card.YouCtrl+Creature.Goblin | ReplaceWith$ CreateOneMoreToken | Description$ If one or more Goblin token would be created, create that many plus one instead\n" +
		"SVar:CreateOneMoreToken$ ReplaceToken | Type$ AddToken | Amount$ 1\n" +
		"CardText:If one or more Goblin token would be created, create that many plus one instead"),
	"bolt": (
		"Name:Bolt\nColor:Red\nRarity:Common\nManaCost:1\nTypes:Spell\n" +
		"E:$ DealDamage | ValidTgts$ Any | NumDmg$ 3 | SpellDescription$ CARDNAME deals 3 damage to any target."),
	"punglynd pointholder": (
		"Name:Punglynd Pointholder\nManaCost:1\nTypes:Creature Punglynd\nPower:2\nToughness:2\n" +
		"AC:$ CastDiscount | Amount$ 1\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Condition$ Self.AloneAtLocation+Now | Execute$ PointholderPump & PointholderGiant\n" +
		"SVar:PointholderPump$ Pump | Target$ Self | PowerBonus$ 2 | ToughnessBonus$ 2 | Duration$ EndOfTurn\n" +
		"SVar:PointholderGiant$ AddKeyword | Target$ Self | KW$ Giant | Duration$ EndOfTurn"),
	"punglynd child": (
		"Name:Punglynd Child\nManaCost:1\nTypes:Creature Punglynd\nPower:0\nToughness:0\n" +
		"T:Mode$ Phase | Phase$ EndOfCombat | ValidCard$ Card.Self | Condition$ Self.Fought+ThisCombat | Execute$ TrigGrowup\n" +
		"T:Mode$ SubtypeAdded | ValidCard$ Card.Self | Subtype$ Grown-up | Execute$ GrowupArt\n" +
		"SVar:TrigGrowup$ AddType | Target$ Self | Types$ Grown-up | Duration$ Permanent\n" +
		"SVar:GrowupArt$ ChangeArt | Target$ Self | Art$ Punglynd Child grownup"),
	"punglynd childbearer": (
		"Name:Punglynd Childbearer\nManaCost:2\nTypes:Creature Punglynd\nPower:2\nToughness:2\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature | ValidCardAlt$ Card.YouCtrl+Cost.1+Grown-up | AddReduction 1\n" +
		"T:Mode$ CardEnters | Origin$ Any | Destination$ Battlefield | ValidCard$ Card.Self | Execute$ TrigToken\n" +
		"T:Mode$ StartAttack | ValidCard$ Card.Self | Execute$ TrigToken\n" +
		"SVar:TrigToken$ CreateToken | TokenScript$ Punglynd Child\n" +
		"A:AB$ RedirectDamage | ValidTargets$ Creature | Duration$ EndOfTurn"),
	"punglynd drengr": (
		"Name:Punglynd Drengr\nManaCost:3\nTypes:Creature Punglynd\nPower:3\nToughness:3\nK:Trample\n" +
		"S:AB$ Pump | PowerBonus$ 1 | CountValid$ Creature+NonToken/Creature+Name<Punglynd Child>\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature | ValidCardAlt$ Card.YouCtrl+Cost.1+Grown-up | AddReduction 1"),
	"punglynd hersir": (
		"Name:Punglynd Hersir\nManaCost:3\nTypes:Creature Punglynd\nPower:2\nToughness:5\nK:Giant\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature | ValidCardAlt$ Card.YouCtrl+Cost.1+Grown-up | AddReduction 1\n" +
		"AA:$ PumpAll | Cost$ Sac<Self> | ValidCards$ Creature.YouCtrl | KW$ Spellshield | Duration$ EndOfTurn"),
	"punglynd merchant": (
		"Name:Punglynd Merchant\nManaCost:2\nTypes:Creature Punglynd\nPower:2\nToughness:2\n" +
		"AC:$ Replace | ValidCard$ Card.YouCtrl+Cost.1+Creature | ValidCardAlt$ Card.YouCtrl+Cost.1+Grown-up | AddReduction 1\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Execute$ MerchantDraft\n" +
		"SVar:MerchantDraft$ Draft | Archetype$ Punglynd | Mandatory$ false | AlternativeResolve$ MerchantFallback | SubAbility$ MerchantRecycle\n" +
		"SVar:MerchantFallback$ CreateToken | TokenScript$ Punglynd Child\n" +
		"SVar:MerchantRecycle$ Recycle | Num$ 3 | Mandatory$ false | SubAbility$ MerchantCostReduce\n" +
		"SVar:MerchantCostReduce$ ReduceCost | Defined$ LastDrafted | Amount$ 1"),
	"punglynd elder": (
		"Name:Punglynd Elder\nManaCost:1\nTypes:Creature Punglynd\nPower:0\nToughness:0\n" +
		"A:AB$ Pump | Cost$ Sac<1:Self> | ValidTargets$ Creature+Other | PowerBonus$ 2 | ToughnessBonus$ 2 | Duration$ EndOfTurn | Description$ Sacrifice me: Another target creature gets +2/+2 this turn.\n" +
		"T:Mode$ CardEnters | ValidCard$ Card.Self | Execute$ ElderEffect\n" +
		"SVar:ElderEffect$ AddType | ValidCard$ SourceCtrl+Token+Name<Punglynd Child>+!Grown-up | Types$ Grown-up | Duration$ Permanent | Choice$ Player | Optional$ true | NumCard$ 1 | AlternativeResolve$ ElderFallback\n" +
		"SVar:ElderFallback$ CreateToken | TokenScript$ Punglynd Child\n" +
		"CardTextSmall: Enter: Punglynd child or grow up. Sacrifice for +2/+2.\n" +
		"CardText: When I enter, you may make a Punglynd Child grow up. If you don't, create a Punglynd Child.\nSacrifice me: Another target creature gets +2/+2 this turn."),
	"crumbling zombie": (
		"Name:Crumbling Zombie\nManaCost:2\nTypes:Creature Zombie\nPower:2\nToughness:2\n" +
		"R:Event$ Death | ValidCard$ Card.Self | ActiveZones$ Battlefield | ReplaceWith$ SplitIntoHalves\n" +
		"SVar:SplitIntoHalves$ CreateToken | TokenScript$ Upper half | SubAbility$ SplitLowerHalf\n" +
		"SVar:SplitLowerHalf$ CreateToken | TokenScript$ Lower half | SubAbility$ RemoveZombie\n" +
		"SVar:RemoveZombie$ RemoveCardFromPlay | Defined$ ReplacedCard"),
	"grave whisperer": (
		"Name:Grave Whisperer\nManaCost:2\nTypes:Creature Cultist\nPower:1\nToughness:1\nK:Elusive\n" +
		"T:Mode$ Strikes | ValidCard$ Card.Self | Execute$ TrigSteal\n" +
		"SVar:TrigSteal$ MoveCard | Origin$ Graveyard.Opponent | Destination$ Graveyard.Controller | Choice$ Random | ValidCard$ Creature | Condition$ IfAlive | AlternativeResolve$ TrigStealLibrary\n" +
		"SVar:TrigStealLibrary$ MoveCard | Origin$ Deck.Opponent | Destination$ Graveyard.Controller | Choice$ Random | ValidCard$ Creature | Condition$ IfAlive"),
	"inevitable doom": (
		"Name:Inevitable Doom\nManaCost:2\nTypes:Artifact\nCountdown:1\n" +
		"T:Mode$ CountdownZero | ValidCard$ Card.Self | Execute$ InevitableDoomDestroy\n" +
		"SVar:InevitableDoomDestroy$ Destroy | Affected$ Card.PlayerCreaturesAtSourceLocation\n" +
		"A:AB$ RaiseCountdown | Cost$ SacHere<1:Creature+NonToken> | Cost$ SacHere<1:Creature+NonToken+Power>3> | Activator$ Any | Amount$ 1 | AlternativeAmount$ 2"),
	"grave powered ritualist": (
		"Name:Grave powered Ritualist\nColor:Black\nManaCost:X\nMinX:1\nMaxX:3\nPower:2X\nToughness:2X\nTypes:Creature Human Ritualist\n" +
		"AC:$ Recycle | Amount$ 5X"),
	"graveyard": (
		"Name:Graveyard\nManaCost:0\nTypes:Relic\nLocationBackground:True\nK:Free\nLocationChoice:Random\n" +
		"CC:$ InPlayCount<=0:Name<Graveyard>\n" +
		"T:Mode$ ChangedZone | Origin$ Created,Graveyard.Opponent | Destination$ Graveyard.Controller | ResolutionCondition$ Self.InPlay+Now | ExhaustsOnUse$ False | Execute$ StealDiscard\n" +
		"T:Mode$ ChangedZone | Origin$ Battlefield | OriginLocation$ Source | Destination$ Graveyard | ResolutionCondition$ Self.InPlay+Now | ExhaustsOnUse$ False | Execute$ StealDiscard\n" +
		"SVar:StealDiscard$ MoveCard | Origin$ Graveyard | Destination$ Exile.Controller | Affected$ Card.Triggered | TrackExile$ True\n" +
		"Q:Zone$ Graveyard.Controller | Add$ TrackedExile | Scope$ SameControllerAtLocationOrGeneral\n" +
		"DV:GY$ TrackedExileCount\n" +
		"CardText:Play at a random location only if no Graveyard is in play. Steals cards going into discard."),
	"necromancer's hand": (
		"Name:Necromancer's Hand\nManaCost:0\nTypes:Spell\nK:Free\nLocationChoice:Strongest\n" +
		"GeneralTiming:AfterLieutenants\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ ControllerWinsCombat | Location$ Source | LingeringText$ If the Necromancer wins combat there this turn, steal three random cards from the player's graveyard into the Necromancer's graveyard. | Effect$ MoveCard | Origin$ Graveyard.Opponent | Destination$ Graveyard.Controller | Choice$ Random | ValidCard$ Card | NumCard$ 3"),
	"wrath of above": (
		"Name:Wrath of Above\nManaCost:3\nTypes:Spell\n" +
		"CC:$ LocationDanger>=5\nCC:$ LocationCount>=4:Creature+YouCtrl\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ EndOfTurn | Location$ Source | LingeringText$ Play only at a location with danger 5 or greater where the player controls four or more creatures. At the end of this turn, destroy all creatures at that location. Remove this effect if the location is captured. | RemoveOnCapture$ True | Effect$ Destroy | Affected$ Card.AllCreaturesAtSourceLocation"),
	"for those who come after": (
		"Name:For those who come after\nColor:Red\nRarity:Common\nTypes:Spell\nManaCost:1\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ CardDies | TriggerValid$ Creature+YouCtrl | TriggerLocation$ Source | LingeringText$ Until the end of turn, whenever a creature you control at this location dies, create a Punglynd Child at this location. | Effect$ CreateToken | TokenScript$ Punglynd Child\n" +
		"E:$ CreateDelayedEffect | TriggerEvent$ EndOfTurn | Effect$ AddType | ValidCard$ SourceCtrl+Token+Name<Punglynd Child>+!Grown-up | Choice$ Random | NumCard$ FightsWonThisTurn | Location$ Source | Types$ Grown-up | Duration$ Permanent\n" +
		"CardText:Until the end of turn, whenever a creature you control at this location dies, create a Punglynd Child at this location.\n" +
		"At the end of turn, randomly choose up to one ungrown Punglynd Child token you control at this location for each fight you won this turn. They grow up."),
	"crumbling skeleton": (
		"Name:Crumbling Skeleton\nManaCost:2\nTypes:Creature Skeleton\nPower:1\nToughness:1\n" +
		"T:Mode$ DamageTaken | ValidCard$ Card.Self | ExhaustsOnUse$ False | TriggerDescription$ When CARDNAME takes damage, create a Bone in my controller's graveyard. | Execute$ TrigCreateBone\n" +
		"SVar:TrigCreateBone$ CreateToken | TokenScript$ Bone | Destination$ Graveyard"),
	"death from the grave": (
		"Name:Death from the Grave\nManaCost:1\nTypes:Spell\n" +
		"E:$ MoveCard | Origin$ Graveyard.Player | Destination$ Battlefield.Player | ValidTgts$ Graveyard.Player+Creature\n" +
		"E:$ DealDamage | NumDmg$ Card.Remembered.Power | ValidTgts$ Creature+OppCtrl | Optional$ true"),
}

const TOKEN_NAMES: Array[String] = ["goblin", "bone", "upper half", "lower half", "punglynd child"]
const OPPONENT_NAMES: Array[String] = [
	"opp1", "opp2", "opp3", "crumbling zombie", "crumbling skeleton",
	"grave whisperer", "grave powered ritualist", "graveyard",
	"necromancer's hand", "wrath of above", "inevitable doom",
]
const PUNGLYND_NAMES: Array[String] = [
	"punglynd pointholder", "punglynd childbearer", "punglynd drengr",
	"punglynd hersir", "punglynd merchant", "punglynd elder",
	"punglynd prince", "late hero",
]
const NAMED_POOLS: Dictionary = {
	"Punglynd_Corrupted": ["test corrupted reward"],
	"Coins": ["fixture coin none", "fixture coin gold", "fixture coin archetype", "fixture coin draw"],
}

# All arrays are fresh and typed as required by CardLoader. No loader pool is
# consulted when building this catalog.
static func make_loader_pools() -> Dictionary:
	var regular: Array[CardData] = []
	var legendary: Array[CardData] = []
	var tokens: Array[CardData] = []
	var opponents: Array[CardData] = []
	var archetypes: Dictionary = {}
	var named: Dictionary = {}
	for archetype: int in CardLoader.Archetype.values():
		var empty: Array[CardData] = []
		archetypes[archetype] = empty
	for name: String in DEFINITIONS:
		if name == "test corrupted reward" or name.begins_with("fixture coin "):
			continue
		var card: CardData = get_template(name)
		if not card:
			push_error("TestCardFixtures: could not parse " + name)
			return {}
		if name in OPPONENT_NAMES:
			card.playerOwned = false
			opponents.append(card)
		elif name in TOKEN_NAMES:
			tokens.append(card)
		elif card.hasType(CardData.CardType.LEGENDARY):
			legendary.append(card)
		else:
			regular.append(card)
		if name in PUNGLYND_NAMES:
			archetypes[CardLoader.Archetype.PUNGLYND].append(card)
		if name in OPPONENT_NAMES:
			archetypes[CardLoader.Archetype.NECROMANCER].append(card)
	for pool_name: String in NAMED_POOLS:
		var cards: Array[CardData] = []
		for name: String in NAMED_POOLS[pool_name]:
			var card: CardData = get_template(name)
			if not card:
				push_error("TestCardFixtures: could not parse pool card " + name)
				return {}
			cards.append(card)
		named[pool_name] = cards
	return {
		"card_data": regular,
		"extra_deck_card_data": legendary,
		"tokens_data": tokens,
		"opponent_cards": opponents,
		"archetype_pools": archetypes,
		"card_pools": named,
	}

# Each call parses a fresh template, so mutations never affect another test.
# Unknown names return null; this catalog never consults production card pools.
static func get_template(card_name: String) -> CardData:
	var definition: String = DEFINITIONS.get(card_name.to_lower(), "")
	if definition.is_empty():
		return null
	var card: CardData = CardLoaderAL.parse_card_data(definition)
	if card:
		card.cardArt = CardLoaderAL.load_card_art(card.cardName)
	return card
