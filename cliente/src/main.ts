import { bootstrapApplication } from '@angular/platform-browser';
import { appConfig } from './app/app.config';
import { RaizComponent } from './app/raiz.component';

bootstrapApplication(RaizComponent, appConfig)
  .catch((err) => console.error(err));
