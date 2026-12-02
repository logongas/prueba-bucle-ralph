import { Routes } from '@angular/router';
import { Inicio } from './shared/common/inicio/inicio';
import { tareaRoutes } from './features/tarea/paginas/tarea.routes';

export const routes: Routes = [
  { path: '', component: Inicio },
  ...tareaRoutes,
  { path: '**', redirectTo: '' }
];
