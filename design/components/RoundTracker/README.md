# RoundTracker

Five rounds shown as a penalty shoot-out: one dot per kick.

- Dashed ring = to play; a bobbing yellow ball = the current round (`current` index).
- Filled dots use the verdict colours (`goal`, `post`, `saved`, `wide`) with a small glyph so they never rely on colour alone.
- Set `onDark` when it sits on `pitch` or another dark fill.

Consumer provides `results` (an array with a verdict or `null` per round).
