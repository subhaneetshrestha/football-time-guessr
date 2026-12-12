import { DOCUMENT } from '@angular/common';
import {
  ChangeDetectionStrategy,
  Component,
  computed,
  effect,
  inject,
  signal,
} from '@angular/core';
import { radiusSamples, shadowSamples, swatchGroups, typeSamples } from './styleguide-tokens';

type Theme = 'light' | 'dark';

@Component({
  changeDetection: ChangeDetectionStrategy.OnPush,
  selector: 'app-styleguide',
  templateUrl: './styleguide.html',
})
export class Styleguide {
  protected readonly swatchGroups = swatchGroups;
  protected readonly typeSamples = typeSamples;
  protected readonly radiusSamples = radiusSamples;
  protected readonly shadowSamples = shadowSamples;

  protected readonly theme = signal<Theme>('light');
  protected readonly isDark = computed(() => this.theme() === 'dark');

  constructor() {
    const root = inject(DOCUMENT).documentElement;
    effect(() => {
      root.dataset['theme'] = this.theme();
    });
  }

  protected toggleTheme(): void {
    this.theme.update((theme) => (theme === 'light' ? 'dark' : 'light'));
  }
}
