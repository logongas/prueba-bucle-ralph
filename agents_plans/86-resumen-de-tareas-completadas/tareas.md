---
type: plan
title: Tareas del resumen de tareas completadas
description: Los pasos para hacer GET /tareas/resumen en el servidor y mostrar «Llevas N completadas» en la página de la lista con ese resumen.
sources:
  - resource: spec.md
revisado-contra: 5b102dbe2bdf3e3f8efb319767d19520e069aa08
---

# Tareas del resumen de tareas completadas

Tres pasos: el endpoint `GET /tareas/resumen` en el servidor, la petición en `TareasApi` del cliente y el texto «Llevas N completadas» en la página de la lista. El comportamiento está en [spec.md](spec.md) (ESC-01..07).

## Intención

La de [spec.md](spec.md): que la persona vea cuántas tareas lleva completadas, con el recuento hecho por el servidor. Las tareas siguen el orden de las capas: primero el servidor, que no depende de nada; después la petición del cliente, y al final la página que la usa.

## Contexto

- Servidor (paquete único `com.example.servidor`, capas por estereotipo: `agents_wiki/servidor/arquitectura.md`): las tareas están en la lista en memoria de `TareasService`; `TareasController` tiene `GET /tareas`, `POST /tareas`, `PATCH /tareas/{id}` y `DELETE /tareas/{id}`. No hay `GET /tareas/{id}`, así que `GET /tareas/resumen` no choca con ninguna ruta. El modelo y los DTOs son clases sin estereotipo ni dependencias de Spring, con getters (`Tarea.java`), y los campos del JSON van en castellano (ADR-06 de `agents_wiki/servidor/ADR.md`). `ArquitecturaTest` comprueba estas reglas.
- Cliente: `TareasApi` (`cliente/src/app/api/tareas/tareas-api.ts`) devuelve los `Observable` sin suscribirse ni tratar errores; su modelo `Tarea` está en `api/tareas/tarea.model.ts`. La página `TareaListado` (`cliente/src/app/features/tarea/paginas/tarea-listado/`) se suscribe y trata ella los errores (`agents_wiki/cliente/arquitectura.md`, «Las peticiones al servidor»). Su plantilla, dentro del `@else` de `tareas.length === 0`, acaba con `<p>{{ tareasPendientes }} pendientes</p>` debajo de la lista.
- En la página, los cambios que van bien son: `anadirTarea` (`next` del `crear`), `cambiarCompletada` (`next` del `cambiarCompletada`) y `borrarTarea` (`next` con `status === 204`); `borrarCompletadas` llama a `borrarTarea` por cada completada.

## Tareas

### TAREA-01 · Endpoint GET /tareas/resumen en el servidor

- Clase de modelo nueva `ResumenTareas` (`servidor/src/main/java/com/example/servidor/ResumenTareas.java`), sin estereotipo ni imports de Spring, con tres campos `long` (`total`, `completadas`, `pendientes`), constructor y getters, para que Jackson la serialice como `{"total": n, "completadas": n, "pendientes": n}`.
- `TareasService.resumen()`: cuenta sobre la lista en memoria el total y las que tienen `completada == true`; `pendientes` es `total - completadas`. Sin tareas, todo a 0.
- `TareasController`: `@GetMapping("/tareas/resumen")` que devuelve `tareasService.resumen()` (200). No se toca nada más del controlador ni del servicio.

Cubre ESC-01, ESC-02 y ESC-03.

Tests: unitarios y API

### TAREA-02 · Petición del resumen en TareasApi

- Modelo nuevo `ResumenTareas` en `cliente/src/app/api/tareas/resumen-tareas.model.ts`, como `Tarea`: `{ total: number; completadas: number; pendientes: number }`.
- `TareasApi.resumen(): Observable<ResumenTareas>`, que hace `GET apiUrl('/tareas/resumen')`, sin suscribirse ni tratar errores, como los demás métodos.

Tests: unitarios

### TAREA-03 · «Llevas N completadas» en la página de la lista

En `TareaListado` (`tarea-listado.ts` y `tarea-listado.html`):

- Un campo con el número de completadas del último resumen recibido, que empieza sin valor (`null`).
- Un método privado que pide `tareasApi.resumen()` y, si va bien, guarda `completadas` en ese campo; si falla, no hace nada: ni mensaje de error ni cambio del número (ESC-07). No usa `mensajeError`.
- Se llama en `ngOnInit` y después de cada cambio que va bien: en el `next` de `anadirTarea`, en el `next` de `cambiarCompletada` y en el `next` de `borrarTarea` cuando el status es 204 (así también con «Borrar completadas», una vez por tarea borrada). En los `error` no se llama.
- En la plantilla, dentro del `@else`, justo después de `<p>{{ tareasPendientes }} pendientes</p>`: `<p>Llevas {{ N }} completadas</p>`, solo si el campo tiene valor. El texto es exactamente ese para cualquier N, sin singular («Llevas 0 completadas», «Llevas 1 completadas»). Al estar en el `@else`, no se ve cuando la página muestra «No hay tareas» (ESC-05).
- El número sale solo del resumen, no se cuenta con el array `tareas`. No cambian «N/M tareas», «N pendientes», `tareasPendientes` ni `hayCompletadas`.

Cubre ESC-04, ESC-05, ESC-06 y ESC-07.

Tests: unitarios

## Decisiones

Las de [spec.md](spec.md) siguen valiendo. No hay decisiones nuevas: dónde va cada pieza sale de las reglas de la wiki (capas del servidor, un servicio de `api/` por controlador con su modelo al lado) y del código que ya hay.

No hay candidatas a ADR.

## Documentación

- `agents_wiki/comun/producto.md`: en «Qué se puede hacer», ver cuántas tareas hay completadas.
- `agents_wiki/cliente/arquitectura.md`: en «Las peticiones al servidor», que junto a `Tarea` está el modelo `ResumenTareas` (`api/tareas/resumen-tareas.model.ts`).
- El servidor no cambia de página: la lista de endpoints y de clases está en el código.

## Dudas

Ninguna.

## Descartado

- Contar las completadas en el cliente con el array `tareas` (lo descarta [spec.md](spec.md)).
- Actualizar el número sumando o restando en el cliente sin volver a pedir el resumen: ESC-06 pide volver a pedir `GET /tareas/resumen`.

## Fuera de alcance

Lo de [spec.md](spec.md): mostrar el total o las pendientes del resumen en la página y cambiar los demás endpoints de `/tareas`.
