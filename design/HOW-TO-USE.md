# Using this design system in code

Start with `README.md` — it's the brand book: voice, colours, type, shape rules and scoring.

| File | What it is |
|---|---|
| `tokens.json` | Every token (colours for light + dark, type scale, spacing, radius, shadows) — the source of truth |
| `tokens.css` | The same tokens as CSS custom properties (`var(--pitch)`, `var(--radius-lg)` …). Light by default; `data-theme="dark"` or the OS dark setting switches theme |
| `components/bundle.js` | The React 18 components as one script that defines `window.FootyTimeGuessr` (Button, Badge, Card, Scoreboard, RoundTracker, YearSlider, PitchMap, PhotoFrame, ScoreBar, Stat + `geo`, `scoring`, `VERDICTS`, `format`) |
| `components/bundle.css` | Component styles; loads the Google Fonts (Lilita One, Fredoka, Nunito). Load it after `tokens.css` |
| `components/index.d.ts` | Props for every component |
| `components/<Name>/README.md` | Usage guidelines per component |
| `components/<Name>/preview.html` | A small example of each component |
| `prototype/index.html` | The playable prototype, wired to the files above (open it from this folder so the relative paths resolve) |

Load order on a page: `tokens.css` → `components/bundle.css` → React 18 + ReactDOM 18 → `components/bundle.js`.

When porting to a real build (Vite, Next.js, etc.), keep `tokens.css` as-is and treat `bundle.js` as a reference implementation to rewrite into your own component files.
