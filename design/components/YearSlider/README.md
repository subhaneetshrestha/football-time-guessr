# YearSlider

Pick the year. A thick pitch-striped rail with a football on a yellow-card thumb, the chosen year set large in Lilita One, and −1/+1 steppers for fine control (and keyboard users — the native range input also takes arrow keys).

- `min`/`max` default to 1930–2026; `ticks` sets how many labels run under the rail (default 5).
- After the guess, pass `disabled` and `answer` to show the correct year as a corner-flag marker; the steppers hide.
- Consumer provides `value` and `onChange(year)`.
