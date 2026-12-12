import { Component, signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { YearSlider } from './year-slider';

@Component({
  imports: [YearSlider],
  template: `<app-year-slider
    [min]="1872"
    [max]="2026"
    [value]="year()"
    (valueChange)="year.set($event)"
  />`,
})
class Host {
  readonly year = signal(1999);
}

describe('YearSlider', () => {
  it('spans the timeline and steps one year at a time within it', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const range = el.querySelector<HTMLInputElement>('input[type=range]')!;
    expect([range.min, range.max]).toEqual(['1872', '2026']);

    el.querySelector<HTMLButtonElement>('[aria-label="One year later"]')!.click();
    expect(fixture.componentInstance.year()).toBe(2000);
    el.querySelector<HTMLButtonElement>('[aria-label="One year earlier"]')!.click();
    el.querySelector<HTMLButtonElement>('[aria-label="One year earlier"]')!.click();
    expect(fixture.componentInstance.year()).toBe(1998);
  });

  it('clamps a chosen year to the timeline', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const el = fixture.nativeElement as HTMLElement;
    const range = el.querySelector<HTMLInputElement>('input')!;
    range.value = '1900';
    range.dispatchEvent(new Event('input'));
    expect(fixture.componentInstance.year()).toBe(1900);
  });
});
