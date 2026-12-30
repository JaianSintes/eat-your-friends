# Eat your friends!

Juego multijugador asimétrico (1 chef contra 3-4 ingredientes) en Godot 4.7.2 con GDScript, para Steam. Comedia y caos, primera persona, voz de proximidad.

Este archivo es el punto de entrada. **Léelo entero al empezar cada sesión** y abre después solo los apartados que necesite la tarea.

## Dónde está cada cosa

| Necesitas… | Lee |
|---|---|
| Qué hace una mecánica y sus valores | `docs/GDD.md`. Los números, en su Anexo A |
| Lo que añade el hito «Contenido» y aún no está en el juego, marcado **[C]** en los demás | `docs/CONTENIDO.md` |
| Red, voz, autoloads, eventos, capas, teclas, rendimiento | `docs/TECH_SPEC.md` |
| Nombres, estilo, git, pruebas, assets y licencias | `docs/CODING_GUIDELINES.md` |
| Si algo está decidido, por quién y en qué estado | `docs/DECISIONS.md` |

Si dos documentos se contradicen, manda `DECISIONS.md`, después `GDD.md` en diseño o `TECH_SPEC.md` en técnica, y por último `CODING_GUIDELINES.md`. **Avisa siempre de la contradicción.**

## Reglas inviolables

1. **No cambies una decisión CERRADA.** Abre una issue `decision-change` con el motivo y una alternativa, y sigue con otra cosa hasta que el autor responda.
2. **Ningún número de balance en el código.** Viven en `data/`, con los nombres del Anexo A del GDD.
3. **Ningún texto visible escrito a mano.** Todo sale de `translations.csv`, en inglés y español.
4. **Seis autoloads y ninguno más:** `EventBus`, `GameConfig`, `SteamService`, `NetSession`, `AudioManager`, `SceneRouter`.
5. **El anfitrión decide las reglas.** Un cliente pide con `request_*`; nunca aplica el resultado por su cuenta.
6. **Los RPC solo se declaran en `network/` y `gameplay/`.** La interfaz nunca emite RPC.
7. **Tipado estático en todo.** Sin C#.
8. **Ningún nodo de fuera de la propia escena por ruta.** Usa señales, grupos o el EventBus.
9. **Ningún asset sin ficha.** Licencias verdes, adelante; ámbar, pregunta; rojas, nunca (`CODING_GUIDELINES.md` §10).
10. **Ninguna dependencia nueva, carpeta de primer nivel ni autoload** sin aprobación.
11. **Nunca hagas push directo a `main`.** Un PR lo fusiona el agente revisor, nunca quien lo ha escrito, y con las condiciones de `CODING_GUIDELINES.md` §9.5. Los que cambian la barrera de fusión, los hooks o la CI necesitan dos revisores.
12. **No hay bots ni IA.** El chef es una persona: no programes detección, conos de visión ni persecución automática. Única excepción: el veterano se esconde al ver o acercarse el chef, y es decorativo (`B2-D02`).

## Cómo trabajar

1. Una issue, una rama, un PR, en su propia copia (`builds/worktrees/<issue>`). Como mucho, un PR en revisión y una issue en desarrollo que no dependa de él.
2. Antes de empezar, lee la issue, los apartados que enlaza y el estado de sus decisiones.
3. Sigue el orden de los hitos (`GDD.md` §2.3). Si al actual solo le faltan comprobaciones del autor, puedes empezar el siguiente, nunca ir dos por delante.
4. Escribe las reglas como clases puras y después conéctalas a escenas y red.
5. **Casi nunca escribas pruebas**, y no lances partidas automáticas, mediciones ni capturas en una issue: van una vez, al cerrar el hito (`CODING_GUIDELINES.md` §7).
6. Repasa la definición de terminado (`CODING_GUIDELINES.md` §9.1) antes de abrir el PR.
7. Abre el PR y lanza al agente revisor con la skill `close-pr`, sin esperar a la CI. Si lo fusiona, anota lo que deba probar el autor en la issue `Pending author checks`.

## Mentalidad

**Es un juego casual para jugar con amigos.** Un fallo no es grave: se encuentra jugando y se arregla cuando moleste. Ante la duda, lo simple y seguir con el juego. No blindes nada contra tramposos ni clientes modificados: el anfitrión decide las reglas para que todos vean lo mismo, no por seguridad.

## Si algo no está especificado

- **Detalle menor y local** (el tamaño de un icono, un texto): elige lo razonable, anótalo en `DECISIONS.md` como INICIAL y dilo en el PR.
- **Afecta a una decisión cerrada, la red, la arquitectura, el balance o las reglas del juego:** no lo decidas tú: abre una issue `question` y sigue con lo que no dependa de ella.
- **Está A CONFIRMAR:** impleméntalo como está escrito y de forma que sea fácil de cambiar.
- **Está ABIERTA:** no lo implementes. Pregunta en una issue.

**Las preguntas no detienen el trabajo.** Llevan la etiqueta `needs-author`, las opciones y tu recomendación. No uses diálogos para preguntar en una sesión sin supervisión.

## Lo que no puedes comprobar tú

Pídeselo al autor y no lo des por hecho: cómo suena un audio, si algo es divertido, si el movimiento se siente bien, cualquier prueba con Steam real entre dos cuentas y el rendimiento en el PC de referencia.

## Idioma

Habla con el autor en **español**. Código, comentarios, commits, issues y PR en **inglés**. Los documentos de `docs/`, en español.

## Comandos

Desde la raíz del repositorio. En Linux, `python3`.

| Para… | Comando |
|---|---|
| Preparar un clon nuevo (una vez) | `python tools/setup.py` |
| **Verificar todo**, igual que la CI | `python tools/verify.py` |
| Formatear y verificar | `python tools/verify.py --fix` |
| Capturar una escena: PNG y registro en `builds/captures/` | `python tools/capture.py res://ruta/escena.tscn --at 0.5,2` |
| Medir el rendimiento: 60 s con ventana, solo en Windows | `python tools/measure.py` |
| Abrir el editor | `godot --path . --editor` |
| Importar assets nuevos | `godot --headless --path . --import` |
| Lanzar N instancias locales (2 a 5) en la misma sala, sin Steam (`--start` empieza la partida) | `python tools/instances.py 5` |
| Medir el movimiento en red con 150 ms de latencia simulada, sin ventanas | `python tools/instances.py 5 --latency 150 --jitter 20 --measure 10` |
| Recorrer las 6 zonas con 5 instancias, usar el timbre de prueba y lanzar un objeto, sin ventanas (1 min) | `python tools/instances.py 5 --latency 150 --jitter 20 --tour` |
| Jugar una partida entera de capturas y rescate con 5 instancias, sin ventanas (menos de 1 min) | `python tools/instances.py 5 --latency 150 --jitter 20 --match` |
| Hacer las 4 tareas y escapar con 5 instancias, sin ventanas (1 min) | `python tools/instances.py 5 --latency 150 --jitter 20 --tasks` |
| Jugar la misma partida que `--match` usando las 4 habilidades y el Olfato, sin ventanas (menos de 1 min) | `python tools/instances.py 5 --latency 150 --jitter 20 --abilities` |
| Elegir en la sala y jugar 2 partidas seguidas con 5 instancias, sin ventanas (1 min) | `python tools/instances.py 5 --latency 150 --jitter 20 --rounds 2` |
| Recalcular la luz de la cocina, después de cambiar el nivel o sus lámparas. Abre el editor un momento (1 min) | `python tools/bake_light.py` |
| Exportar para Windows a `builds/windows/` y comprobar que arranca (`--debug` para depuración) | `python tools/export.py` |

- **Solo al cerrar un hito:** `measure.py`, `capture.py` y las partidas de `instances.py` (`--tour`, `--match`, `--tasks`, `--abilities` y `--rounds 2`).
- **Skills:** `work-session` para una sesión larga sin supervisión, `start-issue` para empezar una issue, `close-pr` para terminarla y `add-asset` para cualquier asset.
- **`tools/merge_pr.py` solo lo ejecuta el subagente `pr-reviewer`.** Un hook bloquea a los demás.
- Godot puede terminar con código 0 aunque haya errores. No des nada por bueno sin `verify.py` o sin leer el registro.
- `verify.py` falla ante cualquier error o aviso del motor. Solo se ignora lo que esté en `tools/import_allowlist.txt`, con su motivo y su versión.
