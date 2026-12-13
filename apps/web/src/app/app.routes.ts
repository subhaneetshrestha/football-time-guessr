import { Routes } from '@angular/router';

export const routes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'daily-round' },
  {
    path: 'daily-round',
    loadComponent: () => import('./features/daily-round/daily-round').then((m) => m.DailyRoundPage),
  },
  {
    path: 'archive',
    loadComponent: () => import('./features/archive/archive').then((m) => m.ArchivePage),
  },
  {
    path: 'archive/:number',
    loadComponent: () => import('./features/daily-round/daily-round').then((m) => m.DailyRoundPage),
  },
  {
    path: 'styleguide',
    loadComponent: () => import('./features/styleguide/styleguide').then((m) => m.Styleguide),
  },
];
