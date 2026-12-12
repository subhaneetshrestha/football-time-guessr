/** Token catalogue for the styleguide. Class names are literal so Tailwind can see them. */

export interface Swatch {
  readonly name: string;
  readonly bg: string;
}

export interface SwatchGroup {
  readonly title: string;
  readonly swatches: readonly Swatch[];
}

export interface TypeSample {
  readonly name: string;
  readonly classes: string;
  readonly sample: string;
}

export interface ShapeSample {
  readonly name: string;
  readonly classes: string;
}

export const swatchGroups: readonly SwatchGroup[] = [
  {
    title: 'Surfaces and ink',
    swatches: [
      { name: 'surface', bg: 'bg-surface' },
      { name: 'surface-raised', bg: 'bg-surface-raised' },
      { name: 'surface-sunken', bg: 'bg-surface-sunken' },
      { name: 'nav', bg: 'bg-nav' },
      { name: 'line', bg: 'bg-line' },
      { name: 'ink', bg: 'bg-ink' },
      { name: 'ink-muted', bg: 'bg-ink-muted' },
      { name: 'ink-pitch', bg: 'bg-ink-pitch' },
    ],
  },
  {
    title: 'Field',
    swatches: [
      { name: 'pitch', bg: 'bg-pitch' },
      { name: 'pitch-deep', bg: 'bg-pitch-deep' },
      { name: 'pitch-stripe-a', bg: 'bg-pitch-stripe-a' },
      { name: 'pitch-stripe-b', bg: 'bg-pitch-stripe-b' },
      { name: 'chalk', bg: 'bg-chalk' },
      { name: 'on-pitch', bg: 'bg-on-pitch' },
    ],
  },
  {
    title: 'Accents',
    swatches: [
      { name: 'yellow-card', bg: 'bg-yellow-card' },
      { name: 'on-yellow', bg: 'bg-on-yellow' },
      { name: 'red-card', bg: 'bg-red-card' },
      { name: 'on-red', bg: 'bg-on-red' },
      { name: 'corner-flag', bg: 'bg-corner-flag' },
      { name: 'on-flag', bg: 'bg-on-flag' },
      { name: 'kit-sky', bg: 'bg-kit-sky' },
      { name: 'on-sky', bg: 'bg-on-sky' },
      { name: 'floodlight', bg: 'bg-floodlight' },
      { name: 'on-floodlight', bg: 'bg-on-floodlight' },
    ],
  },
  {
    title: 'Edges and focus',
    swatches: [
      { name: 'yellow-card-edge', bg: 'bg-yellow-card-edge' },
      { name: 'red-card-edge', bg: 'bg-red-card-edge' },
      { name: 'corner-flag-edge', bg: 'bg-corner-flag-edge' },
      { name: 'kit-sky-edge', bg: 'bg-kit-sky-edge' },
      { name: 'floodlight-edge', bg: 'bg-floodlight-edge' },
      { name: 'focus', bg: 'bg-focus' },
    ],
  },
  {
    title: 'Tints and scoreboard',
    swatches: [
      { name: 'tint-yellow', bg: 'bg-tint-yellow' },
      { name: 'tint-sky', bg: 'bg-tint-sky' },
      { name: 'tint-lime', bg: 'bg-tint-lime' },
      { name: 'tint-orange', bg: 'bg-tint-orange' },
      { name: 'scoreboard', bg: 'bg-scoreboard' },
      { name: 'scoreboard-ink', bg: 'bg-scoreboard-ink' },
    ],
  },
];

export const typeSamples: readonly TypeSample[] = [
  { name: 'display-xl', classes: 'font-display text-display-xl', sample: 'Full time' },
  { name: 'display-l', classes: 'font-display text-display-l', sample: 'Goal!' },
  { name: 'display-m', classes: 'font-display text-display-m', sample: 'Round 3' },
  { name: 'score', classes: 'font-rounded text-score', sample: '38,420' },
  { name: 'label', classes: 'font-rounded text-label', sample: 'Years off' },
  { name: 'button', classes: 'font-rounded text-button', sample: 'Lock in guess' },
  { name: 'title', classes: 'font-sans text-title', sample: 'Where and when was this taken?' },
  {
    name: 'body',
    classes: 'font-sans text-body',
    sample: 'Drop your pin on the map, then pick the year.',
  },
  { name: 'body-s', classes: 'font-sans text-body-s', sample: '412 km away · 3 years off' },
];

export const radiusSamples: readonly ShapeSample[] = [
  { name: 'radius-sm', classes: 'rounded-sm' },
  { name: 'radius-md', classes: 'rounded-md' },
  { name: 'radius-lg', classes: 'rounded-lg' },
  { name: 'radius-pill', classes: 'rounded-pill' },
];

export const shadowSamples: readonly ShapeSample[] = [
  { name: 'shadow-card', classes: 'shadow-card' },
  { name: 'shadow-press', classes: 'shadow-press' },
  { name: 'shadow-pop', classes: 'shadow-pop' },
  { name: 'shadow-pin', classes: 'shadow-pin' },
];
