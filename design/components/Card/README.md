# Card

The basic panel: `surface-raised`, 2px `line` border, `radius-lg` (28px), a solid `shadow-card` bottom edge and `space-5` padding.

- `eyebrow` — a small Fredoka label above the title (Round 3, Today).
- `title` — 20px semibold prompt.
- `tone="pitch"` — a solid pitch-green card for featured content (daily match, final score). Text inside uses `on-pitch`.
- `tone="yellow" | "sky" | "lime" | "orange"` — tinted sticker cards (`tint-*` background, accent bottom edge) for steps, tips and stats. Alternate them; a 1° tilt on one card in a row is fine.
- `flush` — no padding, for cards that hold a map or photo edge to edge.

Don't nest cards. Don't add coloured side borders.
