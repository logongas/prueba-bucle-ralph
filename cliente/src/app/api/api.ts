import { HttpErrorResponse } from '@angular/common/http';

export const API_BASE_URL = 'http://localhost:8080';

/** URL completa de una ruta del API. `ruta` empieza por '/': apiUrl('/tareas'). */
export function apiUrl(ruta: string): string {
  return `${API_BASE_URL}${ruta}`;
}

/** Los mensajes de una respuesta de error: [detail] si el cuerpo trae un `detail` de texto; si no, []. */
export function mensajesError(error: HttpErrorResponse): string[] {
  const detail = error.error?.detail;
  return typeof detail === 'string' ? [detail] : [];
}
