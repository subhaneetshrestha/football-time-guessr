import { TestBed } from '@angular/core/testing';
import { PhotoFrame } from './photo-frame';

describe('PhotoFrame', () => {
  /** jsdom has no full screen API, so each test that needs one installs it. */
  const supportFullscreen = (requestFullscreen: () => Promise<void>) => {
    Object.defineProperty(document, 'fullscreenEnabled', { value: true, configurable: true });
    Object.defineProperty(HTMLElement.prototype, 'requestFullscreen', {
      value: requestFullscreen,
      configurable: true,
    });
  };

  afterEach(() => {
    for (const key of ['fullscreenEnabled', 'fullscreenElement'] as const)
      Reflect.deleteProperty(document, key);
    Reflect.deleteProperty(HTMLElement.prototype, 'requestFullscreen');
  });

  const setup = async () => {
    const fixture = TestBed.createComponent(PhotoFrame);
    fixture.componentRef.setInput('src', 'a.jpg');
    fixture.componentRef.setInput('alt', 'Photo 1 of 10');
    fixture.componentRef.setInput('caption', 'Where and when was this taken?');
    fixture.componentRef.setInput('credit', { artist: 'A', license: 'CC0', sourceUrl: 'x' });
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const img = el.querySelector('img')!;
    const surface = img.parentElement!;
    const wheel = async (deltaY: number, ctrlKey = true) => {
      const notCancelled = surface.dispatchEvent(
        new WheelEvent('wheel', { deltaY, ctrlKey, bubbles: true, cancelable: true }),
      );
      await fixture.whenStable();
      return notCancelled;
    };
    const zoomText = () => el.querySelector('[aria-live]')?.textContent?.trim() ?? null;
    const button = (name: string) =>
      Array.from(el.querySelectorAll('button')).find((b) => b.textContent?.trim() === name);
    return { fixture, el, img, wheel, zoomText, button };
  };

  it('ignores a plain scroll so the page still scrolls', async () => {
    const { img, wheel, zoomText } = await setup();
    expect(await wheel(-100, false)).toBe(true);
    expect(img.style.transform).toContain('scale(1)');
    expect(zoomText()).toBeNull();
  });

  it('zooms gently with Ctrl + scroll and shows the zoom level', async () => {
    const { wheel, zoomText } = await setup();
    expect(await wheel(-100)).toBe(false);
    expect(zoomText()).toBe('116%');
  });

  it('stops at 400% and never shrinks below 100%', async () => {
    const { wheel, zoomText } = await setup();
    for (let i = 0; i < 30; i++) await wheel(-100);
    expect(zoomText()).toBe('400%');
    for (let i = 0; i < 30; i++) await wheel(100);
    expect(zoomText()).toBeNull();
  });

  it('keeps the zoom when the pointer leaves, and Reset restores the start', async () => {
    const { fixture, el, img, wheel, zoomText } = await setup();
    await wheel(-300);
    el.querySelector('figure')!.dispatchEvent(new PointerEvent('pointerleave'));
    await fixture.whenStable();
    expect(zoomText()).toBe('157%');

    Array.from(el.querySelectorAll('button'))
      .find((b) => b.textContent?.trim() === 'Reset')!
      .click();
    await fixture.whenStable();
    expect(zoomText()).toBeNull();
    expect(img.style.transform).toBe('translate(0%, 0%) scale(1)');
  });

  it('lets a swipe scroll the page until the photo is zoomed', async () => {
    const { fixture, el, img, wheel } = await setup();
    const surface = img.parentElement!;
    expect(surface.classList).not.toContain('touch-none');

    await wheel(-100);
    expect(surface.classList).toContain('touch-none');

    Array.from(el.querySelectorAll('button'))
      .find((b) => b.textContent?.trim() === 'Reset')!
      .click();
    await fixture.whenStable();
    expect(surface.classList).not.toContain('touch-none');
  });

  it('starts a new photo at the normal size', async () => {
    const { fixture, wheel, zoomText } = await setup();
    await wheel(-100);
    fixture.componentRef.setInput('src', 'b.jpg');
    await fixture.whenStable();
    expect(zoomText()).toBeNull();
  });

  it('shows the photo full screen and labels the way back', async () => {
    const request = vi.fn(function (this: HTMLElement) {
      Object.defineProperty(document, 'fullscreenElement', { value: this, configurable: true });
      document.dispatchEvent(new Event('fullscreenchange'));
      return Promise.resolve();
    });
    supportFullscreen(request);
    const { fixture, img, button } = await setup();

    button('Full screen')!.click();
    await fixture.whenStable();
    expect(request.mock.contexts[0].contains(img)).toBe(true);
    expect(button('Exit full screen')).toBeDefined();
    expect(img.classList).toContain('object-contain');

    Object.defineProperty(document, 'fullscreenElement', { value: null, configurable: true });
    document.dispatchEvent(new Event('fullscreenchange'));
    await fixture.whenStable();
    expect(button('Full screen')).toBeDefined();
    expect(img.classList).toContain('aspect-4/3');
  });

  it('offers no full screen button where the browser has no full screen (iPhone)', async () => {
    const { button } = await setup();
    expect(button('Full screen')).toBeUndefined();
  });

  it('stays in the normal view when the browser refuses full screen', async () => {
    // `catch` and `then(_, onRejected)` both go through `then`.
    let subscribe: ReturnType<typeof vi.fn> | undefined;
    supportFullscreen(() => {
      const refusal = Promise.reject(new TypeError('not allowed'));
      subscribe = vi.spyOn(refusal, 'then');
      return refusal;
    });
    const { fixture, img, button } = await setup();

    button('Full screen')!.click();
    await fixture.whenStable();
    expect(subscribe!.mock.calls.some(([, onRejected]) => typeof onRejected === 'function')).toBe(
      true,
    );
    expect(button('Full screen')).toBeDefined();
    expect(img.classList).toContain('aspect-4/3');
  });

  it('starts full screen from the whole photo even after zooming', async () => {
    const { fixture, wheel, zoomText } = await setup();
    await wheel(-300);
    document.dispatchEvent(new Event('fullscreenchange'));
    await fixture.whenStable();
    expect(zoomText()).toBeNull();
  });

  it('shows the licence as plain text until linked, so the source URL cannot leak the answer', async () => {
    const { fixture, el } = await setup();
    const licence = () =>
      Array.from(el.querySelectorAll('a')).find((a) => a.textContent?.includes('CC0'))!;
    expect(licence().hasAttribute('href')).toBe(false);
    expect(el.querySelector('a[href]')).toBeNull();

    fixture.componentRef.setInput('linked', true);
    await fixture.whenStable();
    expect(licence().getAttribute('href')).toBe('x');
    expect(licence().getAttribute('target')).toBe('_blank');
  });
});
