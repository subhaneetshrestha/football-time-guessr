import { Routes } from '@angular/router';

export const routes: Routes = [
  {
    path: '',
    loadComponent: () => import('./features/styleguide/styleguide').then((m) => m.Styleguide),
  },
];
