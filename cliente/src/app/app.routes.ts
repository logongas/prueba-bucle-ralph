import { Routes } from '@angular/router';
import { InicioComponent } from './inicio.component';
import { AppComponent } from './app.component';

export const routes: Routes = [
  { path: '', component: InicioComponent },
  { path: 'tareas', component: AppComponent },
  { path: '**', redirectTo: '' }
];
