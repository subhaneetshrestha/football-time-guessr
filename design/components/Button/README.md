# Button

Chunky, rounded buttons with a solid darker bottom edge that squashes flat when pressed. Verb first, sentence case: “Lock in guess”, “Next round”.

## Variants
- `primary` (pitch) — the one action the screen is for. At most one per view.
- `accent` (yellow-card) — the kick-off / start CTA on marketing and home screens only.
- `sky` (kit-sky) — share and social actions.
- `secondary` (default) — everything else.
- `danger` (red-card) — forfeit, reset progress.
- `ghost` — low-emphasis inline actions (Skip, Close).

## Sizes
`sm` 38px (steppers, toolbars), `md` 48px default, `lg` 58px (end-of-round and home CTAs). Add `block` to fill the width on mobile.

## Rules
- Disabled buttons explain themselves in the label (“Drop a pin first”), never a silent grey button.
- Each colour has an `*-edge` token for its bottom edge (`pitch-deep`, `yellow-card-edge`, …).
- Labels are Fredoka 600, sentence case.
- Focus ring is `focus`, 3px with a 3px offset.
- Consumer provides: the label, `onClick`, optional `icon` node.
