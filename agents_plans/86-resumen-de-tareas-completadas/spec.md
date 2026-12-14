---
type: plan
title: Especificación del resumen de tareas completadas
description: Qué tiene que hacer el endpoint GET /tareas/resumen y el número de completadas en la página, y cómo se comprueba.
---

# Especificación del resumen de tareas completadas

El servidor ofrece un resumen de las tareas (`GET /tareas/resumen`) y la página de la lista muestra, con ese resumen, cuántas tareas hay completadas, al día con cada cambio.

## Intención

Que la persona vea de un vistazo cuántas tareas lleva completadas, y que el recuento lo dé el servidor, que es quien tiene las tareas, en vez de calcularlo cada cliente por su cuenta.

## Contexto

- Servidor: las tareas están en memoria en `TareasService` (`servidor/src/main/java/com/example/servidor/TareasService.java`) y la API de `/tareas` en `TareasController`. Una tarea está completada cuando su campo `completada` es `true` (campos en castellano: ADR-06 de `agents_wiki/servidor/ADR.md`).
- Cliente: la página es `TareaListado` (`cliente/src/app/features/tarea/paginas/tarea-listado/`), y las peticiones a `/tareas` van por `TareasApi` (`cliente/src/app/api/tareas/tareas-api.ts`). Ya muestra, cuando hay tareas, «N/M tareas» encima de la lista y «N pendientes» debajo, calculados en el cliente; esos dos textos no cambian con este issue.
- La página actualiza su array de tareas al añadir (201), completar o descompletar (200) y borrar (204), también con «Borrar completadas», que borra una a una.

## Criterios de aceptación

### ESC-01 · GET /tareas/resumen devuelve el recuento de las tareas

`GET /tareas/resumen` responde `200` con un JSON `{"total": n, "completadas": n, "pendientes": n}`, todos enteros:

- `total`: cuántas tareas hay en memoria.
- `completadas`: cuántas tienen `completada: true`.
- `pendientes`: cuántas tienen `completada: false`; siempre `total - completadas`.

Ejemplo: con 3 tareas, una de ellas completada, devuelve `{"total": 3, "completadas": 1, "pendientes": 2}`.

### ESC-02 · Sin tareas, el resumen va a cero

Sin ninguna tarea en memoria, `GET /tareas/resumen` responde `200` con `{"total": 0, "completadas": 0, "pendientes": 0}`.

### ESC-03 · El resumen sigue a los cambios de las tareas

Después de crear, completar, descompletar o borrar una tarea por la API, `GET /tareas/resumen` devuelve los números que corresponden al nuevo estado. Ejemplo: tras crear dos tareas y completar una, `{"total": 2, "completadas": 1, "pendientes": 1}`; tras borrar la completada, `{"total": 1, "completadas": 0, "pendientes": 1}`.

### ESC-04 · La página muestra cuántas tareas hay completadas

Cuando hay al menos una tarea, la página muestra el número de tareas completadas, tomado del campo `completadas` de `GET /tareas/resumen` (no contado en el cliente). El texto es exactamente «Llevas N completadas», con N ese número (D-01), y va debajo de la lista, junto a «N pendientes». El texto es el mismo para cualquier N: con 0 completadas también se muestra («Llevas 0 completadas») y con 1, «Llevas 1 completadas».

Ejemplo: con 3 tareas, una de ellas completada, debajo de la lista se ve «Llevas 1 completadas» junto a «2 pendientes».

### ESC-05 · Sin tareas, no se muestra

Cuando no hay ninguna tarea (la página muestra «No hay tareas»), el número de completadas no se muestra.

### ESC-06 · El número se actualiza con cada cambio, sin recargar

Al añadir una tarea (201), completarla o descompletarla (200) o borrarla (204), también con «Borrar completadas», la página vuelve a pedir `GET /tareas/resumen` y muestra el número nuevo sin recargar la página. Ejemplos: con 2 completadas de 3, al completar la tercera pasa a 3; al borrar una completada pasa a 2; al añadir una tarea no cambia.

### ESC-07 · Si el resumen falla, no hay mensaje de error

Si la petición a `GET /tareas/resumen` falla, la página no muestra ningún mensaje de error: se queda el último número recibido, o no se muestra si no ha llegado ninguno. El resto de la página sigue funcionando.

## Decisiones

### Un fallo de `GET /tareas/resumen` no muestra mensaje de error

- **Contexto**: el issue no dice qué pasa si la petición del resumen falla. La página no muestra error en los fallos de listar, completar ni borrar (`tarea-listado.ts`); `mensajeError` solo lleva la validación al añadir.
- **Decisión**: sin mensaje; se queda el último número recibido, o no se muestra si no llegó ninguno (ESC-07).
- **Alternativas descartadas**: mostrar un mensaje de error en la página, porque el issue no lo pide, rompe cómo trata la página los demás fallos y mezclaría un fallo de red con el error del formulario de añadir.
- **Consecuencias**: si el servidor falla, el número puede quedarse atrasado hasta el siguiente cambio que vaya bien.

No hay candidatas a ADR.

## Documentación

Cambiará `agents_wiki/comun/producto.md` si enumera lo que se puede hacer con la lista (ver el número de completadas). La lista de endpoints no se copia en la wiki: está en el código.

## Dudas

Ninguna. D-01 de `dudas.md` (el texto y el sitio del número de completadas) está resuelta: «Llevas N completadas», debajo de la lista, junto a «N pendientes» (ESC-04).

## Descartado

- Contar las completadas en el cliente con el array de tareas: el issue pide usar el endpoint.

## Fuera de alcance

- Mostrar en la página el total o las pendientes del resumen: «N/M tareas» y «N pendientes» siguen como están.
- Cambiar los demás endpoints de `/tareas`.
