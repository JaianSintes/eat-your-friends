# CODING_GUIDELINES — Eat your friends!

Cómo se escribe, se organiza, se revisa y se entrega el trabajo. La arquitectura está en `TECH_SPEC.md`.

---

## 1. Nombres

Se sigue la guía de estilo oficial de GDScript.

| Elemento | Convención | Ejemplo |
|---|---|---|
| Carpetas y archivos | snake_case | `cooking_station.tscn` |
| Clases (`class_name`) y nodos | PascalCase | `CookingStation` |
| Funciones y variables | snake_case | `start_marinating` |
| Privados | Prefijo `_` | `_remaining_time` |
| Constantes y valores de enum | MAYÚSCULAS_CON_GUION | `MAX_PLAYERS` |
| Señales | snake_case, en pasado | `ingredient_rescued` |
| Booleanos | Prefijo `is_`, `has_` o `can_` | `is_marinating` |
| RPC | `request_`, `notify_` o `sync_` | `request_rescue` |
| Claves de texto | MAYÚSCULAS por ámbito | `UI_LOBBY_READY` |
| Grupos y acciones | snake_case | `station_post`, `push_to_talk` |

**Assets:** `<tipo>_<sujeto>_<variante>`.

| Prefijo | Tipo | Ejemplo |
|---|---|---|
| `sm_` | Modelo estático | `sm_pan_large.glb` |
| `sk_` | Modelo con esqueleto | `sk_mushroom_cooked.glb` |
| `tex_` | Textura | `tex_counter_albedo.png` |
| `mat_` | Material | `mat_character_toon.tres` |
| `sfx_` | Efecto | `sfx_chef_inhale_01.wav` |
| `mus_` | Música | `mus_match_tension.ogg` |
| `ui_` | Imagen de interfaz | `ui_icon_mic_muted.png` |

---

## 2. Reglas de código

1. **Una clase por archivo**, con `class_name`. El archivo se llama como la clase, en snake_case. Los autoloads no llevan `class_name`: Godot no deja que coincida con el nombre del autoload.
2. **Tipado estático obligatorio** en variables, parámetros, retornos y colecciones. Los avisos de tipado del editor se tratan como errores.
3. **Un script no accede por ruta a nodos de fuera de su escena.** Señales, grupos o EventBus.
4. **Los RPC solo se declaran en `network/` y `gameplay/`.**
5. **Los eventos globales** solo se declaran en `EventBus`, con datos tipados, y la lista de `TECH_SPEC.md` §6 se actualiza en el mismo PR.
6. **Un script no pasa de unas 300 líneas.** Si pasa, se divide en componentes.
7. **Ningún número de balance ni texto visible en el código.** Sí se admiten constantes técnicas sin efecto en el juego.
8. **Las reglas de juego no dependen de nodos.** Reciben el tiempo como parámetro.
9. **Los errores no se callan.** Un fallo de la red, de un archivo o de Steam se registra y no cierra el juego. No hace falta más: **no se blinda nada contra tramposos ni clientes modificados** (`B9-D13`).
10. **Los comentarios explican el porqué**, no el qué. Un `TODO` lleva siempre un número de issue.

**Orden dentro de un script:** `class_name` y `extends`, comentario de documentación, señales, enums, constantes, variables exportadas, públicas, privadas, `@onready`, métodos del motor, métodos públicos, métodos privados.

**Señales o llamadas:** hacia abajo (de padre a hijo), llamada directa. Hacia arriba, señal. Entre sistemas lejanos, EventBus.

**Escenas:** una raíz con el nombre de la escena, un script por nodo como máximo y sin lógica en escenas de solo arte. Las escenas compartidas (`player_base`, `kitchen`, `balance_config`) las modifica una sola rama a la vez.

---

## 3. Glosario oficial

El nombre en inglés es el que se usa en código, escenas, recursos y claves. No se inventan sinónimos.

| Diseño | Código | | Diseño | Código |
|---|---|---|---|---|
| Chef | `Chef` | | Camuflaje | `Camouflage` |
| Ingrediente | `Ingredient` | | Rodar | `Roll` |
| Seta | `Mushroom` | | Visión | `Vision` |
| Patata | `Potato` | | Embestida | `Dash` |
| Zanahoria | `Carrot` | | Olfato | `Smell` |
| Filete | `Steak` | | Disfraz | `Disguise` |
| Partida | `Match` | | Hambre | `Hunger` |
| Sala (de espera) | `Lobby` | | Apetito / Hambre / Voraz | `peckish` / `hungry` / `ravenous` |
| Anfitrión | `Host` | | Tarea | `Task` |
| Agarre | `Grab` | | El fusible | `fuse` |
| Cargar | `Carry` | | La reja oxidada | `grate` |
| Macerado | `Marinate`, `Marinating` | | El montacargas | `freight_lift` |
| Rescate | `Rescue` | | Los dos interruptores | `twin_switches` |
| Eliminado | `Eliminated` | | Salida | `Exit` |
| Escapado | `Escaped` | | Último superviviente | `LastSurvivor` |
| En juego / libre | `in_play` / `free` | | Espectador | `Spectator` |
| Estación de cocinado | `CookingStation` | | Puesto | `StationPost` |
| Revelar | `Reveal` | | Ajustes | `Settings` |

Zonas: `main_kitchen`, `storage`, `cold_room`, `dining_room`, `staff_room`, `loading_bay`.

---

## 4. Idiomas

- **Inglés:** código, comentarios, nombres, commits, issues y PR.
- **Español:** los documentos de `docs/` y la conversación con el autor.

---

## 5. Git

- Repositorio privado en GitHub. `main` siempre abre y funciona.
- Una rama corta por tarea: `feat/<issue>-<slug>`, `fix/<issue>-<slug>`, `chore/…`, `docs/…`.
- Todo entra por pull request. Lo fusiona el **agente revisor**, con squash, según §9.5.
- **Conventional Commits** en inglés: `feat(chef): add smell ability`. Ámbito: la carpeta del sistema (`chef`, `network`, `tasks`, `ui`, `voice`, `data`…).
- Un commit, un propósito. Nada de archivos sin relación con la tarea.
- **Un PR en revisión y una issue en desarrollo**, como mucho (`B8-D08`). La segunda no depende de la primera ni comparte con ella escenas o recursos, y su PR no se abre hasta que el otro se fusione o se aparte.
- Cada issue se hace en su copia, `builds/worktrees/<issue>` (`git worktree`). La carpeta principal se queda limpia y en `main`: desde ella se ejecuta la barrera de fusión.
- Versiones SemVer 0.x, una etiqueta por hito (`v0.3.0`).

> **La protección de `main` es local** (`B8-D15`). GitHub solo ofrece ramas protegidas en repositorios privados con planes de pago. Hay cuatro barreras: un hook de Claude Code, un hook `pre-push` de Git, las reglas de permisos y `tools/merge_pr.py`. Evitan errores, pero no son un bloqueo del servidor: no actúan en un clon donde no se haya ejecutado `python tools/setup.py`.
>
> **Lo que el hook de Claude Code no reconoce** (`B8-D19`). Es un límite aceptado, no un permiso para usarlo. Son ejemplos, no una lista completa:
>
> - Fusionar o mover `main` con algunas formas de `gh api`, GraphQL incluido.
> - Con `main` activa, un push que nombra el remoto a la vez en `--repo` y como argumento.
> - En PowerShell, un comando cuyo resultado se asigna a una variable, como `$r = git push origin main`. También `gh pr merge` y `tools/merge_pr.py` escritos así.
> - Un comando detrás de `env -u X`, `xargs -n1`, `sudo -E`, `eval` o `nice`, dentro de un `if`, o dentro de un heredoc que una tubería envía a un intérprete.
>
> Las reglas de permisos y el hook `pre-push` cubren parte de estos casos.

### 5.1 Qué se versiona

| Sí | No |
|---|---|
| `project.godot`, `export_presets.cfg` | `.godot/`, `builds/`, `_candidates/` |
| Archivos `.import` **y `.uid`** | `*.translation` (se generan al importar) |
| `addons/`, con sus binarios en LFS | Claves, contraseñas y credenciales de exportación |
| `steam_appid.txt` con el valor 480 | Copias `.blend1`, archivos del sistema |

Los `.uid` son necesarios: sin ellos se rompen referencias entre escenas y scripts. Se mueven y se borran junto con su archivo.

### 5.2 Git LFS

| Tipo | Extensiones |
|---|---|
| Modelos | `.glb`, `.blend`, `.fbx` |
| Imágenes | `.png`, `.jpg`, `.webp`, `.exr`, `.hdr`, `.kra`, `.psd` |
| Audio | `.wav`, `.ogg`, `.mp3` |
| Fuentes | `.ttf`, `.otf` |
| Binarios | `.dll`, `.so`, `.dylib`, `.a`, `.lib`, `.framework` |

- **Máximo 50 MB por archivo.** Más, solo con aprobación.
- El plan gratuito incluye 10 GiB de almacenamiento y 10 GiB de descarga al mes. La CI guarda en caché los archivos LFS para no gastarlos.
- Los modelos se entregan como **`.glb`**. Los `.blend` van en `art_source/`, que Godot no importa.

---

## 6. CI

GitHub Actions ejecuta en cada PR, en Linux y sin interfaz:

1. Formato (`gdformat`) y lint (`gdlint`).
2. Importación completa del proyecto, sin errores.
3. Pruebas de gdUnit4.
4. Comprobación de textos: toda clave tiene inglés y español.
5. Comprobación de licencias: todo archivo de `assets/` tiene su ficha, y todo el que sea de terceros aparece en `CREDITS.md`.

**En `main` no se repiten las pruebas:** la barrera exige que la rama esté al día, así que el código que entra es el que acaba de pasar. Allí solo se guardan las cachés de LFS y de Godot, que aprovechan todos los PR (`cache.yml`).

Todo eso lo hace **un único comando, `python tools/verify.py`**, el mismo en local y en la CI.

- **Un código de salida 0 de Godot no demuestra nada:** puede importar un proyecto con errores de sintaxis sin avisar. `verify.py` carga cada script y escena, lee el registro y exige que se haya ejecutado al menos una prueba.
- Los avisos de GDScript que Godot trae activos y los de tipado están configurados como errores en `project.godot` (`B9-D10`), porque en modo sin interfaz los avisos no se muestran. Siguen desactivados, como en el motor, `inferred_declaration` (`:=` también es tipado estático), `return_value_discarded` y `missing_await`.
- Un aviso inevitable del motor se añade a `tools/import_allowlist.txt` con su texto concreto, su versión y su motivo. La comprobación no se relaja. Una entrada que ya no coincide con nada hace fallar la verificación.

La CI no tiene Steam ni GPU. El proyecto debe abrirse y pasar las pruebas sin ellos.

---

## 7. Pruebas

**Esto es un juego casual para jugar con amigos, no una aplicación en producción.** Un fallo no hace daño a nadie: es normal que aparezcan, se encuentran jugando y se arreglan cuando molestan. El tiempo va al juego (`B9-D12`).

### 7.1 Cuándo se escribe una prueba automática

Solo si se cumple una de las dos:

- **Es frágil:** otro cambio la romperá con facilidad y sin que se note enseguida.
- **Es muy probable que falle en el futuro**, y si falla no se puede jugar o terminar una partida.

Si hay dudas, no se escribe. Lo normal es que una issue **no añada ninguna**, y que una mecánica nueva e importante tenga una o dos.

**No se escribe una prueba:**

- por cada fallo corregido, por cada regla ni por cada criterio de aceptación;
- de animaciones, cámara, sonidos, interfaz o detalles de una habilidad;
- de trampas, clientes modificados o mensajes inventados;
- de casos raros, o de algo que otra prueba ya recorre.

**Tope: 100 pruebas del juego.** Una prueba que estorba, tarda más de 5 s o repite lo que ya prueba otra, se borra en el mismo PR, sin pedir permiso. Si una regla cambia, su prueba se cambia o se borra.

### 7.2 Cuándo se comprueba cada cosa

| Cuándo | Qué |
|---|---|
| **En cada issue** | `python tools/verify.py`, una vez, antes de abrir el PR. Tarda alrededor de un minuto y ya abre 5 instancias en una sala. Mientras se trabaja, solo las pruebas de lo que se toca, si las hay |
| **Una vez, al cerrar el hito** | Las cinco partidas con 5 instancias (`--tour`, `--match`, `--tasks`, `--abilities` y `--rounds 2`), la medición de rendimiento y las capturas de animaciones y escenas |
| **El autor, jugando** | Movimiento, ambiente, gráficos, sonido, diversión y todo lo que use Steam real |

En una issue no se lanzan partidas automáticas, mediciones ni capturas. La única excepción son las imágenes que el autor necesita para aprobar un modelo (§10.5). Lo que falle al cerrar el hito se arregla entonces.

### 7.3 Normas

- Archivo `test_<clase>.gd`, en la misma estructura que el código. El nombre de la prueba dice qué comprueba.
- Los sorteos usan una semilla fija y las reglas reciben el tiempo. Ninguna prueba espera segundos reales, salvo las que mueven un personaje o unen varias sesiones.

---|---|
| Final de partida | Todas las filas de la tabla de finales de `GDD.md` §3.3 |
| Capturas | Límites de 2 y 3, macerado de 90 s, rescate, último en juego, nadie libre |
| Hambre | Umbrales y valores de cada fase |
| Tareas y salida | Progreso, reinicio de los interruptores, objeto caído, apertura y cierre |
| Último superviviente | Inicio, revelado cada 10 s, victoria, captura y escape |
| Desconexiones | Ingrediente, chef y anfitrión, en cada fase |
| Asignación | Chef según preferencias, ingredientes sin repetir |
| Agarre y olfato | Distancia, ángulo, altura, muro y mueble |
| Datos | Todos los campos del Anexo A existen y están en un rango válido |
| Nivel | Mínimos por grupo y distancias de recorrido |
| Red | El anfitrión rechaza peticiones no válidas. Partida corta con 2 instancias locales |

### 7.2 A mano

Sensación de movimiento, ambiente, gráficos, sonido, diversión y todo lo que use Steam real.

### 7.3 Normas

- Archivo `test_<clase>.gd`, en la misma estructura que el código.
- Cada prueba comprueba una regla y su nombre la describe.
- Los sorteos usan una semilla fija y las reglas reciben el tiempo: ninguna prueba espera segundos reales. Hay tres excepciones:
  - Las que recorren el nivel con el motor aceleran el tiempo (`Engine.time_scale` y los pasos de física, en la misma proporción).
  - Las que mueven un personaje en una sala de pruebas dan los pasos de física que necesite, a ritmo normal y sin pasar de 5 s.
  - Las que unen varias sesiones esperan a que lleguen los mensajes. Un plazo fijo, para comprobar que algo no pasa, dura menos de 1 s.
- Todo fallo corregido añade una prueba que lo reproduce.

---

## 8. Issues y pull requests

Las plantillas se crean en `.github/` en M0 con este contenido.

**Issue `task`**

```markdown
## Goal
One sentence.

## References
- GDD §…  /  TECH_SPEC §…  /  Decisions: B3-D14, …

## Acceptance criteria
- [ ] GIVEN … WHEN … THEN …

## Files and scenes touched
- …

## Out of scope
- …

## Needs the author to check
- [ ] …
```

**Issue `decision-change`:** decisión (ID), valor actual, valor propuesto, motivo, documentos y sistemas afectados.

**Issue `question`:** contexto, pregunta concreta, opciones y recomendación.

**Issue `bug`:** pasos, resultado esperado, resultado real, versión, si es anfitrión o cliente, registro.

**Pull request**

```markdown
Closes #…

## What changed

## How it was tested

## Definition of done
(las 7 comprobaciones de §9.1)

## INICIAL decisions added
- …

## What the author should check
- …
```

Los criterios usan siempre **GIVEN / WHEN / THEN**, con valores medibles. Ejemplo: *GIVEN a Steak captured twice, WHEN the chef grabs it again, THEN it is eliminated immediately and no marinating starts.*

---

## 9. Calidad

### 9.1 Definición de terminado

Quien escribe un PR comprueba las siete antes de abrirlo. Qué impide fusionarlo está en §9.5:

1. Cumple todos los criterios de aceptación de la issue.
2. La CI pasa.
3. No hay errores ni avisos nuevos en la consola de Godot.
4. No hay números de balance en el código ni textos sin traducir.
5. No añade pruebas, comprobaciones ni protecciones que no pida §7.1.
6. Si añade o cambia una decisión, está en `DECISIONS.md`.
7. **Si añade un asset, tiene ficha. Si es de terceros, además, está en `CREDITS.md`.**

### 9.2 Cierre de un hito

Se cumple su criterio de `GDD.md` §2.3, se ha repasado la issue `Minor review findings` y se ha arreglado lo que moleste al jugar, `verify.py` pasa sobre `main`, pasan las cinco partidas con 5 instancias (§7.2) y la medición de rendimiento (`TECH_SPEC.md` §11.3), se han mirado las capturas de lo nuevo, se ha hecho el playtest (desde M2) y se crea la etiqueta de versión.

### 9.3 Cambios de decisiones

El agente nunca cambia por su cuenta una decisión CERRADA. Propone con una issue `decision-change`. Si el autor la aprueba, el mismo PR modifica el código, la fila de `DECISIONS.md` (con el valor anterior en el historial) y los documentos afectados.

### 9.4 Plantilla de playtest

```markdown
# Playtest vX.Y.Z — fecha
Jugadores: … · Partidas: … · Duración media: …

| Partida | Chef | Escapan | Eliminados | Sobrevive el último | Tareas | Duración |

## Preguntas del hito (GDD §12)
## Momentos que hicieron reír
## Momentos de frustración o confusión
## Fallos
## Cambios de balance (parámetro: antes → después)
```

Se guardan en `docs/playtests/`.

### 9.5 Revisión y fusión automáticas

El agente trabaja en sesiones largas **sin esperar al autor** (`B8-D16`). Quien escribe un PR no lo fusiona: lo hace un **subagente revisor** con contexto limpio, que recibe solo la issue, el diff y los documentos.

**Fusiona si se cumplen todas:**

1. La CI está en verde sobre el último commit. Si no hay CI o no ha terminado, no se fusiona.
2. El revisor no encuentra ningún problema grave.
3. Tiene las revisiones o la aprobación que pide la última tabla de este apartado.

| Grave: impide fusionar | Menor: se anota y se fusiona |
|---|---|
| Un fallo que impide jugar o terminar una partida, o que estropearía casi todas | Papeleo: la descripción del PR, evidencias que faltan, la redacción de un documento |
| Falta algo que pide la issue | Los demás fallos: se encuentran jugando y se arreglan cuando molestan |
| Se rompe una regla inviolable de `CLAUDE.md` | Pruebas que faltan. Las trampas y los clientes modificados ni se anotan |
| CI en rojo o errores nuevos en la consola | Estilo y otras mejoras |
| Una herramienta o una regla deja de funcionar, o deja pasar por accidente un cambio sin revisión o sin CI | |
| Un documento dice algo falso sobre cómo funciona el juego | |

Los menores que se notarían jugando van a la issue fija `Minor review findings`, y se repasan juntos antes de cerrar el hito. El revisor nunca pide pruebas nuevas: solo dice si alguna sobra.

**El revisor no repite `verify.py`:** la CI en verde ya lo demuestra. Solo ejecuta código para confirmar una sospecha concreta. Empieza a la vez que la CI, y espera a que termine antes de decidir.

| Qué cambia el PR | Qué necesita |
|---|---|
| Cualquier otra cosa | Una revisión favorable |
| **La barrera de fusión, los hooks y la CI:** `.claude/agents/`, `.claude/hooks/`, `.claude/settings.json`, `.github/workflows/`, `tools/git_hooks/`, `tools/lib/`, `tools/godot/load_all.gd`, `tools/merge_pr.py`, `tools/setup.py` y `tools/verify.py`. `tools/instances.py` queda fuera a propósito: `verify.py` lo usa, pero cambia con el juego. A `tools/import_allowlist.txt`, `tools/pyproject.toml`, `tools/uv.lock` y `addons/gdUnit4/`, que también influyen en `verify.py`, les basta una revisión, y el revisor comprueba el motivo | **Dos revisiones favorables e independientes** del mismo commit |
| **Lo que solo decide el autor:** una decisión CERRADA; una dependencia, un autoload o una carpeta de primer nivel que no estén en `TECH_SPEC.md` §3 y §4, o esas mismas listas; una licencia ámbar; un asset que el autor deba elegir (§10.4 y §10.5) | **Aprobación del autor en una issue**, además de lo anterior |

El revisor publica su informe como comentario y fusiona con squash. No corrige código: devuelve los problemas a quien lo escribió. Tras **cinco rondas rechazadas**, el PR se aparta como borrador, con la etiqueta `needs-author`, y se sigue con otra tarea.

**Preguntas al autor.** No detienen la sesión. Se abre una issue `question` o `decision-change` con la etiqueta `needs-author`, las opciones y una recomendación, y se continúa con lo que no dependa de la respuesta. El autor contesta cuando quiera, en la issue o en la conversación. Si aprueba, la issue recibe la etiqueta `author-approved` y el PR la cita con una línea `Author approval: #<issue>`. El agente solo pone esa etiqueta si el autor lo ha aprobado con sus palabras, y las cita.

**Cómo se aplica.** `tools/merge_pr.py` comprueba por su cuenta la CI, el commit revisado, que la rama esté al día y la tabla anterior, publica el informe y solo entonces fusiona. Solo puede ejecutarlo el revisor, y solo con `tools/` y `.claude/` idénticos a los de `main`: así un PR no puede ablandar la barrera que lo juzga. Para un mismo commit, un rechazo o un «lo decide el autor» no lo anula otra revisión, y dos informes del mismo revisor cuentan como uno.

> **Límite.** El agente y el autor usan la misma cuenta de GitHub. Las etiquetas y los informes evitan errores, pero no demuestran quién los escribió.

**Después de fusionar**

- Lo que deba probar una persona se apunta en la issue fija `Pending author checks`, con la versión y los pasos. No bloquea la siguiente tarea.
- Si `main` queda rota, arreglarla es lo primero.
- Para deshacer se usa **un commit de reversión** (`git revert`), nunca reescribir el historial de `main`.
- **Los hitos los cierra el autor** (`B2-D25`). Si a un hito solo le faltan comprobaciones suyas, el agente puede empezar el siguiente, pero nunca ir más de un hito por delante.

---

## 10. Assets y licencias

El agente puede buscar y descargar música, efectos, modelos, texturas y fuentes por su cuenta, con estas reglas. **Ningún asset entra en `main` sin cumplirlas todas.**

### 10.1 Licencias

**Verde: el agente puede usarlas sin preguntar**

| Licencia | Condición |
|---|---|
| CC0 / dominio público | Ninguna. **Preferidas** |
| CC-BY y OGA-BY (3.0 y 4.0) | Atribución en el juego |
| SIL Open Font License | Solo fuentes. No vender la fuente suelta |
| MIT, BSD, Apache 2.0 | Código y shaders. Se conserva el aviso de licencia |
| **Licencia propia de un sitio o autor** que supere la prueba de abajo | Guardar una copia del texto junto al asset |

**Prueba para licencias propias** (Sonniss, Pixabay, packs de itch.io…). Las cinco respuestas deben ser un «sí» claro en el texto de la licencia. Si alguna es dudosa, pasa a ámbar.

1. ¿Permite uso **comercial**?
2. ¿Permite incluirlo en un **videojuego que se vende**?
3. ¿Permite **modificarlo**?
4. ¿Es gratis o ya está pagado, **sin royalties** ni límite de ingresos o copias?
5. ¿Deja el resto del juego libre de obligaciones?

**Ámbar: solo con aprobación del autor, caso a caso**

| Licencia | Cuándo se puede proponer |
|---|---|
| **CC-BY-SA** en modelos y texturas | No hay alternativa verde. Se usa como archivo separado, sin mezclarlo con arte propio, y si se modifica, esa versión se publica con la misma licencia |
| Licencias de pago | El autor compra y guarda la factura |
| Licencia propia con alguna respuesta dudosa | Se cita la frase exacta que genera la duda |

**Rojo: nunca**

| Licencia | Por qué |
|---|---|
| **CC-BY-SA en música y efectos** | Sincronizar música SA con imagen crea una obra derivada, que habría que compartir con la misma licencia. En un juego no está claro dónde acaba esa obra |
| **GPL, LGPL y AGPL** en código o addons | Incompatibles o problemáticas con el SDK de Steamworks |
| GPL en arte o audio | No está pensada para assets, y su alcance es dudoso |
| **NC** (no comercial) | El juego se vende |
| **ND** (sin obra derivada) | No se podría recortar, adaptar ni sincronizar |
| «Free» o «royalty free» **sin texto** de licencia | No se sabe qué permite |
| Autoría dudosa | Riesgo de retirada |
| Personajes, marcas o música reconocibles | La licencia del archivo no cubre los derechos de fondo |

Si un asset se ofrece con **varias licencias a elegir**, basta con que una sea verde. Se anota la elegida.

**Usar un programa GPL no afecta a lo que se crea con él:** Blender no impone su licencia a los modelos.

### 10.2 Fuentes

| Fuente | Contenido | Atención |
|---|---|---|
| Kenney | Modelos, interfaz, sonidos | CC0 |
| Poly Haven | Texturas, HDRI, modelos | CC0 |
| Freesound | Efectos | **La licencia varía por archivo.** Muchos son NC. Exige iniciar sesión para descargar |
| OpenGameArt | De todo | **La licencia varía por archivo.** Hay GPL y SA |
| Incompetech | Música | CC-BY |
| Sonniss (GDC Game Audio Bundle) | Efectos profesionales, varios GB por año | Licencia propia. Leerla: limita el uso de bucles musicales y prohíbe entrenar IA. Se copian solo los sonidos usados, no el pack |
| Pixabay | Música y efectos | Licencia propia. **Parte de la música está en Content ID** y puede generar reclamaciones a quien emita: esa no se usa |
| itch.io | Packs de todo tipo | La licencia varía por pack |

La licencia se comprueba **en la página del archivo concreto**, no en la del sitio.

### 10.3 Ficha

Cada asset, propio o ajeno, lleva al lado un archivo `<nombre completo>.license.txt`. En un pack, vale uno por carpeta, llamado `LICENSE_SOURCE.txt`.

```
title:
author:
source_url:
license:            (con versión, p. ej. CC-BY 4.0)
license_url:
origin:             (third_party / original / original_ai)
downloaded_on:      (AAAA-MM-DD)
modifications:      (none, o lo que se haya cambiado)
ai_tool:            (none, o herramienta y agente)
```

`CREDITS.md` reúne todas las atribuciones y se actualiza en el mismo PR. La pantalla de créditos del juego muestra el mismo contenido: CC-BY obliga a que el jugador pueda verlo.

### 10.4 Proceso de selección

1. El agente busca y descarga candidatos en `_candidates/`, que no se versiona.
2. Presenta en la issue **3 opciones por necesidad**: enlace, autor, licencia, duración o tamaño, y por qué encaja.
3. **El autor escucha o mira, y elige.** El agente no puede oír, así que nunca da por bueno un audio basándose en su descripción.
4. El elegido se normaliza, se renombra según §1 y entra con su ficha.

Excepción: los placeholders de M0 a M5 pueden entrar sin elección previa, pero siempre con ficha y licencia aceptada.

**Formatos:** efectos en WAV de 48 kHz y 16 bits, mono si son posicionales. Música en OGG, con las capas de igual duración y tempo.

### 10.5 Arte generado con IA

**Aprobado por el autor:** modelos, texturas y animaciones creados en Blender con un agente de IA (`B4-D20`).

- La ficha lleva `origin: original_ai` y la herramienta usada.
- El `.blend`, y el script si lo hay, se guardan en `art_source/`, para poder corregir el modelo sin rehacerlo.
- El agente no imita personajes, marcas ni el estilo reconocible de una obra concreta.
- Si parte de un asset de terceros, se mantienen la licencia y la atribución de este.
- El autor aprueba el resultado con imágenes desde varios ángulos antes de integrarlo.
- **Se declara en la encuesta de contenido de Steam** (M9) y Steam lo muestra en la página de la tienda. Las fichas permiten saber exactamente qué declarar.

**Necesita aprobación expresa, caso a caso:** imágenes, música, efectos o voces de generadores de IA. Sus condiciones de uso comercial cambian según el servicio y el plan.
