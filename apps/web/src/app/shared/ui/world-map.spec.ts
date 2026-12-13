import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { LatLng } from '../geo';
import { WorldMap } from './world-map';

@Component({
  imports: [WorldMap],
  template: `<app-world-map [guess]="guess()" [locked]="locked()" (guessed)="guess.set($event)" />`,
})
class Host {
  readonly guess = signal<LatLng | null>(null);
  readonly locked = signal(false);
}

describe('WorldMap without WebGL', () => {
  async function setup() {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const press = async (key: string) => {
      el.querySelector('[role=application]')!.dispatchEvent(
        new KeyboardEvent('keydown', { key, bubbles: true }),
      );
      await fixture.whenStable();
    };
    return { fixture, el, press };
  }

  it('says the map could not load, and offers no globe toggle', async () => {
    const { el } = await setup();
    expect(el.querySelector('[role=status]')!.textContent).toContain('could not load');
    expect(el.querySelector('button')).toBeNull();
  });

  it('drops the first pin at 0,0, then moves it 5 degrees per arrow press', async () => {
    const { fixture, press } = await setup();
    await press('ArrowUp');
    expect(fixture.componentInstance.guess()).toEqual({ lat: 0, lng: 0 });
    await press('ArrowUp');
    await press('ArrowRight');
    expect(fixture.componentInstance.guess()).toEqual({ lat: 5, lng: 5 });
  });

  it('ignores keys once locked, and is not focusable', async () => {
    const { fixture, el, press } = await setup();
    fixture.componentInstance.locked.set(true);
    await fixture.whenStable();
    await press('ArrowUp');
    expect(fixture.componentInstance.guess()).toBeNull();
    expect(el.querySelector('[role=application]')!.hasAttribute('tabindex')).toBe(false);
  });
});
