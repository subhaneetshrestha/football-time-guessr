import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  ElementRef,
  afterNextRender,
  computed,
  effect,
  inject,
  input,
  output,
  signal,
  untracked,
  viewChild,
} from '@angular/core';
import type * as MapLibre from 'maplibre-gl';
import { LatLng } from '../geo';
import {
  DEFAULT_KEY_STEP_DEGREES,
  boundsAround,
  greatCircleArc,
  isArrowKey,
  keyStepDegrees,
  nudgePin,
  wrapLng,
} from '../map-math';

/** OpenFreeMap's "liberty" style: free, no key, OSM streets, buildings and points of interest. */
const STYLE_URL = 'https://tiles.openfreemap.org/styles/liberty';
/** The worker script is copied here by the `assets` entry in angular.json. */
const WORKER_PATH = 'maplibre/maplibre-gl-worker.mjs';
const ARC_SOURCE = 'guess-arc';
const HOME_VIEW: { center: [number, number]; zoom: number } = { center: [10, 25], zoom: 1.4 };
/** Zoom for the answer alone: close enough to read streets and the stadium. */
const ANSWER_ZOOM = 14;
const REVEAL_PADDING = { top: 90, bottom: 50, left: 70, right: 70 };
const ORIGIN: LatLng = { lat: 0, lng: 0 };

type Status = 'loading' | 'ready' | 'unavailable';
type Projection = 'globe' | 'mercator';
interface Runtime {
  readonly lib: typeof MapLibre;
  readonly map: MapLibre.Map;
}

const GUESS_PIN_SVG = `<svg viewBox="-17 -44 34 46" width="41" height="55" aria-hidden="true">
  <path d="M0 0L-7 -14A15 15 0 1 1 7 -14Z" fill="var(--yellow-card)" stroke="var(--scoreboard)" stroke-width="2.5" stroke-linejoin="round" />
  <circle cy="-26" r="8" fill="var(--chalk)" stroke="var(--scoreboard)" stroke-width="1.5" />
</svg>`;
const ANSWER_FLAG_SVG = `<svg viewBox="-26 -42 52 46" width="73" height="64" aria-hidden="true">
  <ellipse rx="6" ry="2.5" fill="var(--scoreboard)" opacity="0.5" />
  <path d="M0 0V-38" stroke="var(--scoreboard)" stroke-width="5" stroke-linecap="round" />
  <path d="M0 0V-38" stroke="var(--chalk)" stroke-width="2.5" stroke-linecap="round" />
  <path d="M1.5 -38H24L17 -30.5L24 -23H1.5Z" fill="var(--corner-flag)" stroke="var(--scoreboard)" stroke-width="1.8" stroke-linejoin="round" />
</svg>`;

function markerElement(name: 'guess' | 'answer', svg: string): HTMLElement {
  const element = document.createElement('div');
  element.dataset['marker'] = name;
  element.style.pointerEvents = 'none';
  element.innerHTML = svg;
  return element;
}

/** Puts a marker on `point`, creating or removing it as needed, and returns the one in place. */
function syncMarker(
  { lib, map }: Runtime,
  marker: MapLibre.Marker | undefined,
  point: LatLng | null,
  name: 'guess' | 'answer',
  svg: string,
): MapLibre.Marker | undefined {
  if (!point) {
    marker?.remove();
    return undefined;
  }
  return (marker ?? new lib.Marker({ element: markerElement(name, svg), anchor: 'bottom' }))
    .setLngLat([point.lng, point.lat])
    .addTo(map);
}

/** A map the player drops a pin on, in the shape of a globe or a flat map. */
@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-world-map',
  template: `
    <div
      class="focus-visible:outline-focus relative overflow-hidden rounded-lg border-4 border-chalk bg-pitch shadow-[0_5px_0_var(--pitch-deep)] outline-offset-4 focus-visible:outline-[3px]"
      [class.cursor-crosshair]="!locked()"
      role="application"
      [attr.aria-label]="label()"
      [attr.tabindex]="locked() ? null : 0"
      (keydown)="onKey($event)"
    >
      <div #canvas class="aspect-4/3 min-h-[360px] w-full touch-manipulation"></div>
      @if (status() === 'unavailable') {
        <p
          class="font-sans text-body bg-pitch text-on-pitch absolute inset-0 grid place-items-center p-6 text-center"
          role="status"
        >
          {{ unavailable }}
        </p>
      } @else {
        <button
          type="button"
          class="font-rounded text-label border-line absolute top-3 right-3 cursor-pointer rounded-sm border-2 px-2 py-1 shadow-card"
          [class]="isGlobe() ? 'bg-yellow-card text-on-yellow' : 'bg-chalk text-ink'"
          [attr.aria-pressed]="isGlobe()"
          i18n="button|Toggle between the 3D globe and the flat map@@mapGlobeToggle"
          (click)="toggleProjection()"
        >
          Globe view
        </button>
      }
      @if (!locked()) {
        <p
          class="font-rounded text-label bg-yellow-card text-on-yellow pointer-events-none absolute top-3 left-3 -rotate-2 rounded-sm px-2 py-1"
        >
          {{ hint }}
        </p>
      }
    </div>
  `,
})
export class WorldMap {
  readonly guess = input<LatLng | null>(null);
  readonly answer = input<LatLng | null>(null);
  /** Locked maps ignore clicks and keys (the result view), but can still be panned and zoomed. */
  readonly locked = input(false);
  readonly guessed = output<LatLng>();

  protected readonly hint = $localize`:map hint|Sticker on the map@@mapHint:Tap the map to drop your pin`;
  protected readonly unavailable = $localize`:map fallback|Shown when the map cannot load@@mapUnavailable:The map could not load. You can still move your pin with the arrow keys.`;
  protected readonly status = signal<Status>('loading');
  protected readonly projection = signal<Projection>('globe');
  protected readonly isGlobe = computed(() => this.projection() === 'globe');
  protected readonly label = computed(() =>
    this.locked()
      ? $localize`:map label|Accessible name of the locked map@@mapLockedLabel:Map showing your pin and the answer`
      : $localize`:map label|Accessible name of the interactive map@@mapGuessLabel:Map. Click or tap to drop your pin, or use the arrow keys to move it and plus and minus to zoom.`,
  );

  private readonly canvas = viewChild.required<ElementRef<HTMLElement>>('canvas');
  /** Set once the style has loaded, which is when markers and the arc can be drawn. */
  private readonly runtime = signal<Runtime | null>(null);
  private instance: MapLibre.Map | undefined;
  private disposed = false;
  private guessMarker: MapLibre.Marker | undefined;
  private answerMarker: MapLibre.Marker | undefined;
  private revealed = false;

  constructor() {
    afterNextRender(() => void this.load());
    inject(DestroyRef).onDestroy(() => {
      this.disposed = true;
      this.instance?.remove();
    });
  }

  /** Markers and the guess-to-answer arc follow the inputs. */
  private readonly drawOverlays = effect(() => {
    const runtime = this.runtime();
    if (!runtime) return;
    const guess = this.guess();
    const answer = this.answer();
    this.guessMarker = syncMarker(runtime, this.guessMarker, guess, 'guess', GUESS_PIN_SVG);
    this.answerMarker = syncMarker(runtime, this.answerMarker, answer, 'answer', ANSWER_FLAG_SVG);
    const arc = guess && answer ? greatCircleArc(guess, answer) : [];
    void runtime.map.getSource<MapLibre.GeoJSONSource>(ARC_SOURCE)?.setData({
      type: 'Feature',
      properties: {},
      geometry: { type: 'MultiLineString', coordinates: arc },
    });
  });

  /** Keeps a pin moved with the keys inside the view. */
  private readonly followPin = effect(() => {
    const runtime = this.runtime();
    const guess = this.guess();
    if (!runtime || !guess || untracked(() => this.locked())) return;
    const { map } = runtime;
    const at = map.project([guess.lng, guess.lat]);
    const { clientWidth, clientHeight } = map.getContainer();
    if (at.x < 0 || at.y < 0 || at.x > clientWidth || at.y > clientHeight) {
      map.easeTo({ center: [guess.lng, guess.lat] });
    }
  });

  /** On reveal, frames the guess and the answer; when the next photo starts, goes back home. */
  private readonly frameReveal = effect(() => {
    const runtime = this.runtime();
    const answer = this.answer();
    if (!runtime) return;
    const guess = untracked(() => this.guess());
    if (answer) {
      this.revealed = true;
      if (guess) {
        runtime.map.fitBounds(boundsAround(guess, answer), {
          padding: REVEAL_PADDING,
          maxZoom: ANSWER_ZOOM,
        });
      } else {
        runtime.map.flyTo({ center: [answer.lng, answer.lat], zoom: ANSWER_ZOOM });
      }
    } else if (this.revealed) {
      this.revealed = false;
      runtime.map.easeTo(HOME_VIEW);
    }
  });

  private readonly applyProjection = effect(() => {
    const runtime = this.runtime();
    const type = this.projection();
    runtime?.map.setProjection({ type });
  });

  protected toggleProjection(): void {
    this.projection.update((projection) => (projection === 'globe' ? 'mercator' : 'globe'));
  }

  protected onKey(event: KeyboardEvent): void {
    if (this.locked()) return;
    const runtime = this.runtime();
    if (isArrowKey(event.key)) {
      event.preventDefault();
      const centre = runtime?.map.getCenter() ?? ORIGIN;
      const step = runtime
        ? keyStepDegrees(runtime.map.getZoom(), runtime.map.getContainer().clientWidth)
        : DEFAULT_KEY_STEP_DEGREES;
      this.guessed.emit(
        nudgePin(this.guess(), event.key, step, { lat: centre.lat, lng: centre.lng }),
      );
    } else if (runtime && (event.key === '+' || event.key === '=')) {
      event.preventDefault();
      runtime.map.zoomIn();
    } else if (runtime && (event.key === '-' || event.key === '_')) {
      event.preventDefault();
      runtime.map.zoomOut();
    }
  }

  /** Loads MapLibre lazily; with no WebGL, or if anything throws, the map is left out. */
  private async load(): Promise<void> {
    if (typeof WebGL2RenderingContext === 'undefined') return this.fail();
    try {
      const lib = await import('maplibre-gl');
      if (this.disposed) return;
      lib.setWorkerUrl(new URL(WORKER_PATH, document.baseURI).href);
      const map = new lib.Map({
        container: this.canvas().nativeElement,
        style: STYLE_URL,
        ...HOME_VIEW,
        keyboard: false,
        dragRotate: false,
        touchPitch: false,
        maxPitch: 0,
      });
      this.instance = map;
      map.touchZoomRotate.disableRotation();
      map.getCanvas().tabIndex = -1;
      map.on('click', (event) => {
        if (this.locked()) return;
        this.guessed.emit({ lat: event.lngLat.lat, lng: wrapLng(event.lngLat.lng) });
      });
      map.on('error', () => {
        if (this.status() === 'loading') this.fail();
      });
      map.once('style.load', () => {
        map.addSource(ARC_SOURCE, {
          type: 'geojson',
          data: { type: 'FeatureCollection', features: [] },
        });
        map.addLayer({
          id: `${ARC_SOURCE}-casing`,
          type: 'line',
          source: ARC_SOURCE,
          layout: { 'line-cap': 'round', 'line-join': 'round' },
          paint: { 'line-color': '#ffffff', 'line-width': 6 },
        });
        map.addLayer({
          id: ARC_SOURCE,
          type: 'line',
          source: ARC_SOURCE,
          layout: { 'line-cap': 'round', 'line-join': 'round' },
          paint: { 'line-color': '#0c1622', 'line-width': 3, 'line-dasharray': [1.5, 2] },
        });
        this.status.set('ready');
        this.runtime.set({ lib, map });
      });
    } catch {
      this.fail();
    }
  }

  private fail(): void {
    this.instance?.remove();
    this.instance = undefined;
    this.runtime.set(null);
    this.status.set('unavailable');
  }
}
