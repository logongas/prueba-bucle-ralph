# Cambios de plan

- [x] C-01 · diseno.md · «Flujo de `DialogoConfirmarService.open()`», punto 4, dice que la × de `mlt-dialogo` (`mat-dialog-close` sin valor) cierra con `undefined`, pero con Material 21 un `mat-dialog-close` sin valor cierra con `''` (cadena vacía). ESC-08 se sigue cumpliendo (`''` no es `true`, así que `open()` da `false`); lo que está mal es la frase del plan · Prueba: `dialogo.spec.ts`, con un `expect(resultado).toBeUndefined()` tras pulsar la ×, falló con «Expected '' to be undefined.» · Lo apuntó Creando tests · Aplicado
