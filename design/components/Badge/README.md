# Badge

Short uppercase status chips — and the four match verdicts that grade every round.

## Verdict tones (round points out of 10,000)
| tone | label | threshold | colour |
|---|---|---|---|
| `goal` | Goal! | ≥ 8,500 | floodlight |
| `post` | Off the post | ≥ 6,000 | yellow-card |
| `saved` | Saved | ≥ 3,000 | corner-flag |
| `wide` | Wide | below 3,000 | red-card |

Use `size="lg"` for the verdict on the round result: a Lilita One sticker tilted −3° with its colour's bottom edge. Other tones: `neutral`, `info` (kit-sky), `pitch`.
Thresholds live in `FootyTimeGuessr.VERDICTS` / `FootyTimeGuessr.scoring.verdict()` — change them there, not in screens.
