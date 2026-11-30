---
type: plan
title: Tareas del contador «N pendientes» debajo de la lista
description: Un paso para mostrar debajo de la lista de tareas el texto «N pendientes» en el cliente Angular.
---

# Tareas del contador «N pendientes» debajo de la lista

Mostrar debajo de la lista el número de tareas pendientes con el texto «N pendientes», en el cliente Angular. El servidor no cambia.

## Intención

Que quien mira la lista vea al final cuántas tareas le quedan por hacer, con un texto corto («2 pendientes») que cambia al completar una tarea.

## Contexto

El issue #10 ya dejó en `cliente/src/app/app.component.html`, dentro del `@else` de `tareas.length === 0`, un contador **encima** de la lista, `<p>{{ tareasPendientes }}/{{ tareas.length }} tareas</p>`, y en `app.component.ts` el getter `tareasPendientes` (tareas con `completada === false`). Sus tests (`ESC-01` y `ESC-02` de #10 en `app.component.spec.ts`) buscan el patrón `/\d+\/\d+ tareas/`. No hay que crear lógica nueva: el getter se reutiliza.

## Tareas

### TAREA-01 · Mostrar «N pendientes» debajo de la lista

En `cliente/src/app/app.component.html`, dentro del `@else`, justo después del `</ul>`, añadir `<p>{{ tareasPendientes }} pendientes</p>`. N es el número de tareas no completadas, con el texto tal cual («0 pendientes», «1 pendientes», «2 pendientes»: sin singular). No se toca el contador «N/M tareas» de arriba, ni el getter, ni nada más de la plantilla ni del componente.

Tests: unitarios (en el cliente, con la plantilla renderizada: con 2 tareas pendientes se ve «2 pendientes» y ese texto va después de la lista; al marcar el `checkbox` de una tarea y responder el servidor 200, el texto pasa a «1 pendientes»; sin tareas no aparece ningún «pendientes»).

## Decisiones

- **El contador «N/M tareas» de #10 se conserva y se añade «N pendientes» debajo de la lista.** Contexto: el issue pide un texto debajo de la lista y no dice nada del de arriba. Decisión: no se quita, porque quitarlo no lo pide el issue y rompería los tests de #10 (`ESC-01`, `ESC-02`). Alternativa descartada: sustituir el de arriba por el nuevo (cambia comportamiento que el issue no pide; más difícil de deshacer). Consecuencias: la pantalla muestra el número de pendientes dos veces, en dos formatos; si la persona lo quiere, se quita el de arriba en otro issue.
- **Con la lista vacía no se muestra «N pendientes»**: ya sale «No hay tareas» y «0 pendientes» no aporta; es coherente con el contador de #10 (`ESC-02`). Por eso el texto va dentro del `@else`.

## Documentación

Ninguna (la wiki no documenta el cliente).

## Dudas

Ninguna.

## Descartado

Sustituir el contador «N/M tareas» de #10 (ver Decisiones).

## Fuera de alcance

- Filtros por estado (lo dice el issue).
- El servidor.
- Singular («1 pendiente») y los estilos del texto.
