import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { apiUrl } from '../api';

/** La petición a /health: el estado del servidor, como texto. */
@Injectable({ providedIn: 'root' })
export class HealthApi {
  private http = inject(HttpClient);

  estado(): Observable<string> {
    return this.http.get(apiUrl('/health'), { responseType: 'text' });
  }
}
