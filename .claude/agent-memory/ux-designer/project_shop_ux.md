---
name: Shop Screen UX Interaction Patterns
description: Full UX design spec for the BLACK HOLE SONG shop screen — hierarchy, affordability states, tooltips, card display, sacrifice section, core principle
type: project
---

Designed the shop UX interaction patterns for the right-panel 1340px area. Key decisions:

**Why:** The existing shop had flat visual hierarchy, cramped cards at 0.7 scale, sacrifice section visually equal in weight to regular items, and greyed-out disabled states that felt permanent rather than conditional.

**How to apply:** Use these as the spec when coordinating with ui-programmer on Shop.gd refactor.

Core decisions:
- Three gaze zones: Cards (top, primary), Items strip (middle, horizontal row), Sacrifice ledge (bottom, separated by rule + gap)
- Category separation via typographic anchors + left-edge accent bar + negative space — no nested panels
- Can't-afford state: price badge shifts amber → muted rust, item stays full opacity (not dimmed); dimming reserved for "sold"
- Tooltip strategy: all item types use the destilado tooltip pattern; card hover shows flavor not mechanics; sacrifice hover shows mechanical consequence + flavor
- Card scale raised to 0.85 (from 0.7); price shown as badge below card without "COMPRAR:" prefix; reroll button repositioned directly below card shelf
- Sacrifice section uses near-invisible dark crimson bg, reveals on hover, plain formal language with no emoji; consequence is in tooltip not label; collapses to ghost line after purchase
- Core UX principle: "Earned Revelation" — mechanical info always visible, narrative info one hover away
