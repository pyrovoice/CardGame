---
description: "Guidance for editing card definitions in Cards/."
applyTo: "Cards/**/*.txt"
---

# Card DSL Instructions

## Authoring principles

- Treat card definitions as the source of truth for intended behavior and balance. If a card conflicts with tests or game logic, ask before changing either.
- `Game/scripts/CardLoader.gd` is the source of truth for accepted card syntax. Trace parsed values into `CardData` and the relevant runtime code to understand behavior.
- Do not infer support from enums, old examples, or similarly named fields. If the requested behavior cannot be expressed with supported syntax, report the gap rather than inventing syntax or changing the card's intent.
- `CardText:` must remain last when editing a card file; the parser treats following lines as display text.

## Workflow

1. Inspect the current checkout and find the closest card example.
2. Verify its syntax and parsing in `CardLoader.gd`; an existing card is an example, not proof that a feature works.
3. Follow the relevant model and runtime path, including effect or ability implementation as needed.
4. Check focused tests and add or update a test when behavior changes. Follow `.github/instructions/testing.instructions.md`.
5. Keep edits scoped to the requested card behavior. Update this guide only when its navigation or durable authoring principles change; do not duplicate parser inventories here.

Filters, keywords, effects, and other features can have context-specific behavior. Inspect the parser and the runtime consumer relevant to the card rather than assuming one definition applies everywhere.
