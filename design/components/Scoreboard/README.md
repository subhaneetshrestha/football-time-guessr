# Scoreboard

A row of rounded score chips for the game's top bar. It sits on the light `nav` bar.

Pass `cells`: `{ label, value, suffix?, tone?: 'pitch' | 'yellow' | 'sky' | 'lime', grow?, live? }`. No tone = a white chip for neutral counters (round). Use `pitch` for the running score, `yellow` for the points just won, `sky` for the clock.
One `grow` cell (usually Score) takes the spare width. Keep to 4 cells or fewer; on narrow screens drop the clock first.
