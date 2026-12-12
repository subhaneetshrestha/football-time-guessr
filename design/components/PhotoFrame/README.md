# PhotoFrame

The round's photo as a taped-on polaroid: a `chalk` frame with the clue written under the picture and two strips of tape (yellow and sky).

- `src` + `alt` for a real photo (4:3, `object-fit: cover`), or pass an inline SVG/illustration as `children`.
- `tilt` — rotation in degrees (−2 to 2 reads as playful; more looks broken). `tape={false}` drops the tape.
- `tag` — a node pinned top-left (usually a Round badge).
- `caption` — the clue, in the polaroid's bottom margin. Keep it to one or two lines and never name the place or year.
