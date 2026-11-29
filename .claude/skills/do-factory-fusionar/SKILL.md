---
name: do-factory-fusionar
description: Resuelve los conflictos de traer la rama de desarrollo a la rama de un issue (git merge en curso), sin preguntar. Si no puede resolverlos con seguridad, cancela el merge para que lo haga la persona. Lo lanza el bucle de la fábrica dentro del sandbox; termina con la línea FUSIÓN.
argument-hint: "<carpeta-del-issue>"
disable-model-invocation: true
---

# /do-factory-fusionar <carpeta>

Al empezar cada vuelta, el bucle trae la rama de desarrollo (`factory.rama`) a la rama del issue con `git merge origin/<rama>`, dentro del sandbox. Si git no sabe fusionar algún fichero, el merge se queda a medias y el bucle lanza este skill. El trabajo es **terminar ese merge bien o cancelarlo**: nada más.

Lee `factory/formatos.md` y, de `factory/contrato.md`, «Al empezar, leer». `N` es el número del issue, sacado de la carpeta.

## 1. Entender qué choca

- Ficheros en conflicto: `git diff --name-only --diff-filter=U`.
- **Nuestro lado** (la rama del issue): la intención del issue y de sus planes, y `git log origin/<rama>..HEAD -- <fichero>`.
- **El otro lado** (lo que trae la rama de desarrollo): `git log HEAD..origin/<rama> -- <fichero>`. Los commits de la rama de desarrollo son `feat(#M): <título>` de otros issues: leer ese issue (`gh issue view M --json title,body`) para saber qué quería.
- Cada conflicto con `git diff <fichero>`: las marcas `<<<<<<<`, `=======` y `>>>>>>>`.

## 2. Resolver o cancelar

Se resuelve **solo si se sabe qué tiene que quedar**: cuando lo que hacen los dos lados es compatible y el resultado cumple las dos intenciones (por ejemplo, dos endpoints añadidos en el mismo sitio, o dos líneas nuevas en el mismo fichero de configuración).

- Cada duda sobre qué tiene que quedar, a `do-factory-decidir` en modo diseño, con las dos intenciones como requisitos.
- **Se cancela** (`git merge --abort`) si las dos intenciones se contradicen (los dos lados cambian lo mismo de forma distinta), si `do-factory-decidir` devuelve `A HUMANO`, o si después de resolver no compila y no está claro por qué. Un conflicto mal resuelto es peor que uno sin resolver: lo pagan los dos issues.

Si se resuelve:

1. Quitar todas las marcas y comprobar que no queda ninguna: `git grep -n -E '^(<<<<<<<|=======|>>>>>>>)'` no da nada en los ficheros del conflicto.
2. Compilar con las órdenes de la página de desarrollo de la wiki. Los tests no se arreglan aquí: los verá Depurando.
3. `git add` de los ficheros y cerrar el merge con un mensaje que lo explique:
   ```bash
   git commit -m "[Fusionando] trae $(git rev-parse --short origin/<rama>) de <rama>: conflictos en <ficheros>"
   ```

## 3. Al terminar (obligatorio)

1. **`notas.md`**: qué chocaba, cómo se resolvió o por qué se canceló.
2. Si se resolvió: commit de `notas.md` (`[Fusionando] notas`) y **push** (`git push origin issue-N`). Si se canceló: commit de `notas.md` sobre la rama tal como estaba antes del merge, y push.
3. **El informe en el issue**, después del push, con el formato de `factory/formatos.md` y la fase `Fusionando`. En **Ha surgido**: `conflicto resuelto: <ficheros>` o `conflicto sin resolver: <ficheros y por qué>`.
4. La última línea de la respuesta, exactamente una de estas:
   ```
   FUSIÓN: resuelta
   FUSIÓN: no resuelta
   ```

Con `no resuelta`, el bucle pasa el issue a Humano y la persona lo resuelve con `/do-factory-conflictos N`.
