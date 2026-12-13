import { DOCUMENT } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  ElementRef,
  computed,
  inject,
  input,
  linkedSignal,
  output,
  signal,
  viewChild,
} from '@angular/core';
import { Attribution } from '../attribution';
import { clamp } from '../clamp';

/**
 * How the photo sits in its frame. `x` and `y` shift the photo's centre, as a fraction of the
 * frame's width and height, so the view survives the frame resizing.
 */
interface Lens {
  readonly zoom: number;
  readonly x: number;
  readonly y: number;
}

const RESTING: Lens = { zoom: 1, x: 0, y: 0 };
const MAX_ZOOM = 4;
/** Zoom change per pixel of wheel travel; one mouse notch (100px) is about 16%. */
const ZOOM_PER_PIXEL = 0.0015;

/** Yellow-card chip: the same colours in the light and dark themes, so the label always reads. */
const CHIP_BUTTON =
  'font-rounded text-label pointer-events-auto cursor-pointer rounded-sm bg-yellow-card px-2 py-1 text-on-yellow shadow-[0_3px_0_var(--yellow-card-edge)] active:translate-y-0.5 active:shadow-none';

/** Keep the photo covering the frame: it may only shift by the part that overflows. */
function contain(lens: Lens): Lens {
  const slack = (lens.zoom - 1) / 2;
  return { zoom: lens.zoom, x: clamp(lens.x, -slack, slack), y: clamp(lens.y, -slack, slack) };
}

/** Zoom to `zoom`, keeping the photo point under (u, v) still. u, v run -0.5..0.5 from centre. */
function zoomAround(lens: Lens, zoom: number, u: number, v: number): Lens {
  const next = clamp(zoom, 1, MAX_ZOOM);
  const ratio = next / lens.zoom;
  return contain({ zoom: next, x: u - (u - lens.x) * ratio, y: v - (v - lens.y) * ratio });
}

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-photo-frame',
  host: { '(document:fullscreenchange)': 'syncFullscreen()' },
  template: `
    <figure
      class="group relative z-0 -rotate-1 rounded-lg bg-chalk p-3 text-ink-pitch shadow-card transition-[rotate,scale] duration-200 ease-out hover:z-10 motion-safe:hover:scale-[1.1] motion-safe:hover:rotate-0"
    >
      <span
        class="bg-yellow-card absolute -top-2 left-6 h-4 w-16 -rotate-6 opacity-90"
        aria-hidden="true"
      ></span>
      <span
        class="bg-kit-sky absolute -top-2 right-6 h-4 w-16 rotate-6 opacity-90"
        aria-hidden="true"
      ></span>
      <div #viewer class="bg-scoreboard relative overflow-hidden rounded-sm">
        <div
          class="select-none"
          [class.touch-none]="zoomed()"
          [class.cursor-grab]="grabbable()"
          [class.cursor-grabbing]="dragging()"
          (pointerdown)="grab($event)"
          (pointermove)="drag($event)"
          (pointerup)="release()"
          (pointercancel)="release()"
          (wheel)="zoom($event)"
        >
          <img
            [class]="imageClass()"
            draggable="false"
            [src]="src()"
            [alt]="alt()"
            [style.transform]="transform()"
          />
        </div>
        <div
          class="pointer-events-none absolute right-2 bottom-2 flex items-center gap-2 opacity-0 transition-opacity group-hover:opacity-100 has-focus-visible:opacity-100"
          [class.opacity-100]="fullscreen()"
        >
          @if (zoomed()) {
            <span
              class="font-rounded text-label bg-scoreboard rounded-sm px-2 py-1 text-chalk tabular-nums"
              aria-live="polite"
              i18n="zoom level|Current photo zoom as a percentage@@zoomLevel"
              >{{ percent() }}%</span
            >
            <button
              type="button"
              [class]="chipButton"
              i18n="button|Return the photo to its normal size and position@@resetZoom"
              (click)="resetZoom()"
            >
              Reset
            </button>
          } @else {
            <span
              class="font-rounded text-label bg-scoreboard rounded-sm px-2 py-1 text-chalk"
              aria-hidden="true"
              i18n="hint|How to zoom the photo@@zoomHint"
              >Ctrl + scroll to zoom</span
            >
          }
          @if (canFullscreen) {
            <button type="button" [class]="chipButton" (click)="toggleFullscreen()">
              @if (fullscreen()) {
                <ng-container i18n="button|Leave full-screen photo view@@exitFullscreen"
                  >Exit full screen</ng-container
                >
              } @else {
                <ng-container i18n="button|Show the photo full screen@@enterFullscreen"
                  >Full screen</ng-container
                >
              }
            </button>
          }
        </div>
      </div>
      <figcaption class="font-rounded text-title pt-3">{{ caption() }}</figcaption>
      <p
        class="font-sans text-body-s text-ink-muted pt-1"
        i18n="credit|Photo attribution line, followed by the licence link@@photoCredit"
      >
        Photo by {{ credit().artist }} ·
        <a
          [class.underline]="linked()"
          [attr.href]="link().href"
          [attr.target]="link().target"
          [attr.rel]="link().rel"
          (click)="openSource()"
        >
          {{ credit().license }}
        </a>
      </p>
    </figure>
  `,
})
export class PhotoFrame {
  readonly src = input.required<string>();
  readonly alt = input.required<string>();
  readonly caption = input.required<string>();
  readonly credit = input.required<Attribution>();
  /**
   * Whether the licence links to its source. Commons file names often name the match, so the
   * link stays plain text until the answer is out.
   */
  readonly linked = input(false);
  /** The player zoomed the photo in, or opened it full screen. */
  readonly zoomOpened = output();
  /** The player followed the licence link to the photo's source. */
  readonly sourceOpened = output();

  private readonly document = inject(DOCUMENT);
  private readonly viewer = viewChild.required<ElementRef<HTMLElement>>('viewer');

  /** iPhone Safari has no element full screen, so the button only shows where it works. */
  protected readonly canFullscreen =
    this.document.fullscreenEnabled &&
    typeof this.document.documentElement.requestFullscreen === 'function';
  protected readonly chipButton = CHIP_BUTTON;
  protected readonly fullscreen = signal(false);
  /** Back to the starting view whenever a new photo arrives. */
  protected readonly lens = linkedSignal<string, Lens>({
    source: this.src,
    computation: () => RESTING,
  });
  protected readonly dragging = signal(false);
  protected readonly zoomed = computed(() => this.lens().zoom > 1);
  protected readonly grabbable = computed(() => this.zoomed() && !this.dragging());
  protected readonly imageClass = computed(() =>
    this.fullscreen() ? 'h-dvh w-dvw object-contain' : 'aspect-4/3 w-full object-contain',
  );
  protected readonly link = computed(() =>
    this.linked()
      ? { href: this.credit().sourceUrl, target: '_blank', rel: 'noopener noreferrer' }
      : { href: null, target: null, rel: null },
  );
  protected readonly percent = computed(() => Math.round(this.lens().zoom * 100));
  protected readonly transform = computed(() => {
    const { zoom, x, y } = this.lens();
    return `translate(${x * 100}%, ${y * 100}%) scale(${zoom})`;
  });

  protected zoom(event: WheelEvent): void {
    if (!event.ctrlKey) return; // plain scrolling keeps scrolling the page
    event.preventDefault(); // and Ctrl + scroll must not zoom the whole page
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    const u = (event.clientX - box.left) / box.width - 0.5;
    const v = (event.clientY - box.top) / box.height - 0.5;
    const wasZoomed = this.zoomed();
    this.lens.update((lens) =>
      zoomAround(lens, lens.zoom * Math.exp(-event.deltaY * ZOOM_PER_PIXEL), u, v),
    );
    if (!wasZoomed && this.zoomed()) this.zoomOpened.emit();
  }

  protected openSource(): void {
    if (this.linked()) this.sourceOpened.emit();
  }

  protected grab(event: PointerEvent): void {
    if (event.button !== 0) return;
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
    this.dragging.set(true);
  }

  protected release(): void {
    this.dragging.set(false);
  }

  protected resetZoom(): void {
    this.lens.set(RESTING);
  }

  protected drag(event: PointerEvent): void {
    if (!this.dragging()) return;
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    this.lens.update((lens) =>
      contain({
        zoom: lens.zoom,
        x: lens.x + event.movementX / box.width,
        y: lens.y + event.movementY / box.height,
      }),
    );
  }

  protected toggleFullscreen(): void {
    // A refused request changes nothing: `fullscreen` follows the fullscreenchange event.
    const request = this.fullscreen()
      ? this.document.exitFullscreen()
      : this.viewer().nativeElement.requestFullscreen();
    request.catch(() => undefined);
  }

  /** Entering or leaving full screen starts from the whole photo, not the old zoom. */
  protected syncFullscreen(): void {
    const wasFullscreen = this.fullscreen();
    this.fullscreen.set(this.document.fullscreenElement === this.viewer().nativeElement);
    this.lens.set(RESTING);
    if (!wasFullscreen && this.fullscreen()) this.zoomOpened.emit();
  }
}
