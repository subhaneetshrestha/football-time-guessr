# Footy Time Guessr — design system

Footy Time Guessr is a football history guessing game: each round shows a moment from the game's past and the player guesses **where** (a pin on the world map) and **when** (a year). Five rounds make a match, scored out of 50,000. The look is a sunny Sunday-league pitch: playful, rounded and bright — mowing-stripe greens, chalk lines, the referee's yellow and red cards, the orange corner flag, floodlights and a stadium scoreboard.

This is a base system meant to be altered: every colour, size and threshold below is a token or a constant you can change in one place.

## Voice

- Talk like a cheerful commentator, not a quiz host: short, warm, a little cheeky. “Off the post — 412 km and 4 years out.”
- Sentence case everywhere: buttons, prompts, labels and headlines (“Lock in guess”, “Full time”). No all-caps.
- Football vocabulary where it helps the game read: kick off, round, full time, shoot-out, goal / off the post / saved / wide. Never jargon that hides a number — always show the km and years too.
- Clues never name the place, club, player or year.
- No emoji in UI copy.

## Visual foundations

**Colour.** Three layers, all tokens with a Day match (light) and Floodlights (dark) theme:

- *Field* — `pitch` is the brand green (white `on-pitch` text, 5.3:1). `pitch-stripe-a` / `pitch-stripe-b` alternate as mowing stripes behind the map, the year rail and hero areas; they are decorative and never carry text. `pitch-deep` is the pressed edge and dark field. `chalk` draws every line on the field.
- *Match officials & kit* — `yellow-card` (the player's own pin, the slider thumb, the accent CTA), `red-card` (misses, destructive), `corner-flag` orange (the correct answer, always), `kit-sky` (info, secondary accent), `floodlight` lime (goals, perfect scores, scoreboard digits). Each has an `on-*` text token that passes 4.5:1.
- *Ground* — `surface`, `surface-raised`, `surface-sunken`, `nav`, `line`, `ink`, `ink-muted`, `ink-pitch`, plus the four `tint-*` card colours. `scoreboard` is a small dark accent only (night photos, a dark chip), not a bar or panel.

Rules: the player is always yellow, the answer is always orange. Verdicts always pair colour with a word and a glyph. Green text on surfaces is `ink-pitch`, never `pitch`.

**Type.** Three friendly, rounded Google Fonts:
- `display` — **Lilita One** for headlines, verdicts and the big year (`display-xl` 64, `display-l` 44, `display-m` 30). Sentence or title case — never all caps.
- `rounded` — **Fredoka** 600/700 for numbers, labels and buttons (`score` 40 with tabular numerals, `label` 14, `button` 17). Labels are sentence case with no letter-spacing.
- `sans` — **Nunito** 500–800 for reading text (`title` 20/800, `body` 16, `body-s` 14).

**Shape & depth — the sticker look.** Everything is rounded and sits on a solid bottom edge instead of a blurry shadow:
- Corners: `radius-sm` 10 (chips, small buttons), `radius-md` 16 (buttons, score chips), `radius-lg` 28 (cards, map), `radius-pill` for balls and badges.
- Edges: cards use `shadow-card` (a 5px line-coloured edge); coloured things use their own darker edge token — `pitch-deep`, `yellow-card-edge`, `red-card-edge`, `corner-flag-edge`, `kit-sky-edge`, `floodlight-edge`. Buttons squash onto their edge when pressed.
- Tints: `tint-yellow`, `tint-sky`, `tint-lime`, `tint-orange` for friendly cards; alternate them in a row.
- Tilt: one or two things per screen may rotate 1–4° — the verdict sticker, the photo polaroid, a hero sticker. Never tilt text blocks, inputs or the map.
- Space: a 4px base, `space-1` 4 → `space-8` 64.

**Layout.** Light and open: a white `nav` bar with score chips, a striped-pitch hero with a wavy bottom edge, then content on `surface`. Use stickers (tilted badges, taped photos, a yellow "5 rounds" tag) for personality instead of more colour. Keep one striped-pitch field per screen.

**Motifs.** Pitch markings are the ornament: the map has a halfway line on the prime meridian, a centre circle and penalty boxes at its edges; the score meter has a halfway tick; heroes carry faint chalk lines. A football appears on the slider thumb, the guess pin and the current round ball. No gradients except the stripe pattern.

## Scoring (defaults, in `FootyTimeGuessr.scoring`)

- Location: `5000 × e^(−km / 1500)` — 0 km = 5,000, 500 km ≈ 3,580, 2,000 km ≈ 1,320.
- Year: `5000 × e^(−years / 8)` — exact = 5,000, 5 off ≈ 2,680, 10 off ≈ 1,430.
- Round verdict from the 10,000 total: Goal! ≥ 8,500 · Off the post ≥ 6,000 · Saved ≥ 3,000 · Wide below.

## Components

`components/bundle.js` defines `window.FootyTimeGuessr` and needs React 18 on the page (plus `bundle.css` after the tokens):
Button, Badge, Card, Scoreboard, RoundTracker, YearSlider, PitchMap, PhotoFrame, ScoreBar, Stat — and the helpers `geo`, `scoring`, `VERDICTS`, `format`. Each component's guidelines sit beside its preview.

## Iconography & assets

No logo yet: the wordmark is a small football glyph plus “Footy Time” in Lilita One (`ink-pitch`) and “Guessr” on a tilted yellow-card sticker. The only pictograms are the two map markers drawn inside PitchMap (yellow ball pin, orange corner flag), the football on the slider thumb and the small verdict glyphs in RoundTracker. Add a logo and an icon set under `assets/` when you have them.

## Accessibility

Text pairs pass 4.5:1 in both themes; the focus ring is `focus` (3px, 3px offset). The map is pointer-first: pair it with a written answer on the result, and keep the year slider keyboard-operable (arrow keys, ±1 steppers).
