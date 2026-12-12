import { LatLng } from '../geo';
import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { PitchMap, pointToLatLng } from './pitch-map';

describe('pointToLatLng', () => {
  const rect = { left: 100, top: 50, width: 400, height: 200 };

  it('maps the corners and centre of the map to world coordinates', () => {
    expect(pointToLatLng(300, 150, rect)).toEqual({ lat: 0, lng: 0 });
    expect(pointToLatLng(100, 50, rect)).toEqual({ lat: 90, lng: -180 });
    expect(pointToLatLng(500, 250, rect)).toEqual({ lat: -90, lng: 180 });
  });

  it('ignores points outside the map', () => {
    expect(pointToLatLng(99, 150, rect)).toBeNull();
    expect(pointToLatLng(300, 251, rect)).toBeNull();
  });
});

@Component({
  imports: [PitchMap],
  template: `<app-pitch-map [guess]="guess()" [locked]="locked()" (guessed)="guess.set($event)" />`,
})
class Host {
  readonly guess = signal<LatLng | null>(null);
  readonly locked = signal(false);
}

describe('PitchMap', () => {
  async function setup() {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    el.querySelector('svg')!.getBoundingClientRect = () =>
      ({ left: 0, top: 0, width: 1000, height: 500 }) as DOMRect;
    return { fixture, el };
  }

  it('drops a pin at the clicked coordinates', async () => {
    const { fixture, el } = await setup();
    el.querySelector('svg')!.dispatchEvent(
      new MouseEvent('click', { clientX: 750, clientY: 125, bubbles: true }),
    );
    await fixture.whenStable();
    expect(fixture.componentInstance.guess()).toEqual({ lat: 45, lng: 90 });
    expect(el.querySelector('[data-marker="guess"]')).not.toBeNull();
  });

  it('ignores clicks once locked', async () => {
    const { fixture, el } = await setup();
    fixture.componentInstance.locked.set(true);
    await fixture.whenStable();
    el.querySelector('svg')!.dispatchEvent(
      new MouseEvent('click', { clientX: 750, clientY: 125, bubbles: true }),
    );
    expect(fixture.componentInstance.guess()).toBeNull();
  });
});
