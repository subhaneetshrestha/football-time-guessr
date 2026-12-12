import type * as React from 'react';
export type Verdict = 'goal' | 'post' | 'saved' | 'wide';
export interface LatLng { lat: number; lng: number }

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'accent' | 'sky' | 'secondary' | 'danger' | 'ghost';
  size?: 'sm' | 'md' | 'lg';
  block?: boolean;
  icon?: React.ReactNode;
}
export declare function Button(props: ButtonProps): React.ReactElement;

export interface BadgeProps { tone?: Verdict | 'neutral' | 'info' | 'pitch'; size?: 'md' | 'lg'; children?: React.ReactNode; className?: string }
export declare function Badge(props: BadgeProps): React.ReactElement;

export interface CardProps extends React.HTMLAttributes<HTMLElement> { eyebrow?: React.ReactNode; title?: React.ReactNode; tone?: 'raised' | 'pitch' | 'yellow' | 'sky' | 'lime' | 'orange'; flush?: boolean; as?: string }
export declare function Card(props: CardProps): React.ReactElement;

export interface ScoreboardCell { label: string; value: React.ReactNode; suffix?: string; tone?: 'pitch' | 'yellow' | 'sky' | 'lime'; grow?: boolean; live?: boolean; className?: string }
export interface ScoreboardProps { cells: ScoreboardCell[]; label?: string; className?: string; children?: React.ReactNode }
export declare function Scoreboard(props: ScoreboardProps): React.ReactElement;

export interface RoundTrackerProps { results: (Verdict | null)[]; current?: number; onDark?: boolean; className?: string }
export declare function RoundTracker(props: RoundTrackerProps): React.ReactElement;

export interface YearSliderProps { value: number; onChange?: (year: number) => void; min?: number; max?: number; answer?: number; disabled?: boolean; label?: string; ticks?: number; className?: string }
export declare function YearSlider(props: YearSliderProps): React.ReactElement;

export interface PitchMapProps { guess?: LatLng | null; answer?: LatLng | null; onGuess?: (p: LatLng) => void; locked?: boolean; fit?: LatLng[]; height?: number | string; hint?: string; showZoom?: boolean; ariaLabel?: string; className?: string; style?: React.CSSProperties }
export declare function PitchMap(props: PitchMapProps): React.ReactElement;

export interface PhotoFrameProps { src?: string; alt?: string; tilt?: number; tape?: boolean; caption?: React.ReactNode; tag?: React.ReactNode; children?: React.ReactNode; className?: string; style?: React.CSSProperties }
export declare function PhotoFrame(props: PhotoFrameProps): React.ReactElement;

export interface ScoreBarProps { label: string; value: number; max?: number; tone?: Verdict | 'sky'; className?: string }
export declare function ScoreBar(props: ScoreBarProps): React.ReactElement;

export interface StatProps { label: string; value: React.ReactNode; sub?: React.ReactNode; className?: string }
export declare function Stat(props: StatProps): React.ReactElement;

/** Utilities (not components) */
export declare const geo: { project(p: LatLng): { x: number; y: number }; unproject(x: number, y: number): LatLng; distanceKm(a: LatLng, b: LatLng): number };
export declare const scoring: { max: number; location(km: number): number; year(yearsOff: number): number; verdict(roundPoints: number): Verdict };
export declare const VERDICTS: Record<Verdict, { label: string; min: number }>;
export declare function format(n: number): string;

declare global { interface Window { FootyTimeGuessr: { Button: typeof Button; Badge: typeof Badge; Card: typeof Card; Scoreboard: typeof Scoreboard; RoundTracker: typeof RoundTracker; YearSlider: typeof YearSlider; PitchMap: typeof PitchMap; PhotoFrame: typeof PhotoFrame; ScoreBar: typeof ScoreBar; Stat: typeof Stat; geo: typeof geo; scoring: typeof scoring; VERDICTS: typeof VERDICTS; format: typeof format } } }
