import { Directive, computed, input } from '@angular/core';

export type ButtonVariant = 'primary' | 'secondary';
export type ButtonSize = 'sm' | 'md' | 'lg';

const VARIANTS: Record<ButtonVariant, string> = {
  primary: 'bg-pitch text-on-pitch shadow-[0_5px_0_var(--pitch-deep)]',
  secondary: 'bg-surface-raised text-ink border-2 border-line shadow-card',
};
const SIZES: Record<ButtonSize, string> = {
  sm: 'h-[38px] px-3',
  md: 'h-12 px-5',
  lg: 'h-[58px] px-7',
};

@Directive({
  selector: '[appButton]',
  host: { '[class]': 'classes()' },
})
export class Button {
  readonly variant = input<ButtonVariant>('secondary');
  readonly size = input<ButtonSize>('md');

  protected readonly classes = computed(
    () =>
      `font-rounded text-button inline-flex cursor-pointer items-center justify-center rounded-md active:translate-y-1 active:shadow-none disabled:cursor-not-allowed disabled:opacity-50 disabled:active:translate-y-0 ${VARIANTS[this.variant()]} ${SIZES[this.size()]}`,
  );
}
