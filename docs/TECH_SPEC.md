# TECH_SPEC — Eat your friends!

Especificación técnica. Los valores de juego están en `GDD.md` Anexo A, las convenciones de código en `CODING_GUIDELINES.md` y el estado de cada decisión en `DECISIONS.md`.

**[C]** marca lo que el hito «Contenido» va a cambiar y **todavía no está hecho** (`CONTENIDO.md`). La issue que lo hace quita la marca.

---

## 1. Resumen

| Área | Decisión |
|---|---|
| Motor | Godot **4.7.2-stable**, edición estándar (sin .NET) |
| Lenguaje | GDScript con tipado estático obligatorio. Sin C# |
| Render | Forward+. Cambiarlo exige una `decision-change` (`B5-D05`) |
| Física 3D | Jolt |
| Steam | GodotSteam GDExtension **4.24** |
| Red | Anfitrión autoritativo sobre salas de Steam. Sin servidores propios |
| Voz | API de voz de Steam a través de GodotSteam, con reproducción 3D propia |
| Plataforma | Windows de 64 bits en Steam |
| Rendimiento | 120 FPS a 1080p en el PC de referencia |
| Pruebas | gdUnit4 en Godot sin interfaz |

---

## 2. Versiones y dependencias

| Componente | Versión | Origen |
|---|---|---|
| Godot Engine | 4.7.2-stable | godotengine.org |
| GodotSteam GDExtension | 4.24. Si falla en M0, 4.23.2, ya aprobada (`B5-D04`) | `codeberg.org/godotsteam/godotsteam`, rama `gdextension`, o la tienda oficial de assets de Godot |
| gdUnit4 | 6.2.3 | `github.com/godot-gdunit-labs/gdUnit4` |
| Formateador y linter | gdtoolkit 4.8.0 (`gdformat`, `gdlint`) | PyPI. Fijado en `tools/uv.lock` |
| Instalador de las herramientas | uv 0.13 | `docs.astral.sh/uv`. Solo desarrollo y CI |

gdUnit4 6.2.3 declara compatibilidad hasta Godot 4.7.1; se ha comprobado en M0 que funciona con la 4.7.2.

**Política de versiones**

- **No se migra a Godot 4.8** durante el MVP (`B5-D15`). La 4.8 salió el 10 de diciembre de 2026, después de la versión de GodotSteam que usamos. Reconsiderado al cerrar M5: no se cambia antes de la v1.0, salvo que un fallo de la 4.7 nos bloquee. Las versiones de mantenimiento 4.7.x sí se aceptan si corrigen un fallo que nos afecte.
- Una dependencia solo se actualiza por un motivo concreto, en su propio PR y repitiendo las comprobaciones de §12 que correspondan.
- Los addons se guardan en el repositorio, en `addons/`, para que cualquiera compile exactamente lo mismo. No se edita su código.
- De GodotSteam solo se guardan las librerías de Windows y Linux de 64 bits, las del juego y la CI (`B5-D24`).
- Godot 4.7.2 puede cerrarse con un fallo si descubre una extensión durante la primera importación de un clon. Depende del contenido: ocurre siempre en proyectos pequeños, y en este solo al quitar gdUnit4. Por precaución, las herramientas de `tools/` la declaran antes en `.godot/extension_list.cfg`.
- gdtoolkit se ejecuta como módulo de Python (`python -m gdtoolkit.formatter`), no con sus `.exe`: no están firmados y Smart App Control los bloquea en Windows.
- **No instalar SteamMultiplayerPeer de ExpressoBits.** Registra las mismas clases que GodotSteam y entran en conflicto.
- Ninguna dependencia nueva sin aprobación del autor.

---

## 3. Estructura de carpetas

```
/
├── CLAUDE.md
├── CREDITS.md
├── README.md
├── project.godot
├── export_presets.cfg
├── .gitignore / .gitattributes / .editorconfig / gdlintrc
├── .github/               CI y plantillas
├── .claude/               Hooks, skills y agente revisor
├── tools/                 Verificación, capturas, instancias (con .gdignore)
├── docs/                  Estos documentos            (con .gdignore)
├── art_source/            Fuentes .blend, .kra…       (con .gdignore)
├── _candidates/           Assets por aprobar, sin versionar (con .gdignore)
├── builds/                Exportaciones, capturas e informes, sin versionar (con .gdignore)
├── addons/                godotsteam/, gdUnit4/
├── autoloads/             Los 6 autoloads
├── core/
│   ├── state_machine/     StateMachine, State
│   ├── components/        Interactable y otros nodos reutilizables
│   └── utils/
├── entities/
│   ├── player_base/       Escena base: movimiento, cámara, estados comunes
│   ├── chef/
│   └── ingredients/
│       ├── mushroom/  potato/  carrot/  steak/
├── abilities/
│   ├── camouflage/  roll/  vision/  dash/  smell/
├── gameplay/
│   ├── match/             Reglas, fases y condiciones de victoria
│   ├── tasks/             fuse/  grate/  freight_lift/  twin_switches/
│   ├── capture/           Agarre, transporte, macerado y rescate
│   ├── cooking_station/   Los puestos y el libro de recetas
│   ├── cooking/           Los aparatos y los platos del chef
│   ├── disguise/          El Disfraz del chef
│   ├── items/             Huecos, lanzamientos y dónde se queda cada objeto
│   ├── exit/
│   ├── traps/  furniture/  fire/  power/
│   ├── missions/          El veterano, sus misiones y el pincho
│   ├── prizes/            Los premios del veterano
│   └── hunger/
├── levels/
│   ├── kitchen/           kitchen.tscn y una subescena por zona
│   └── dev/               Escena de rendimiento y salas de prueba
├── network/               Transporte, sala, sincronización, validación
├── voice/                 Captura, reproducción y oclusión de la voz
├── ui/                    menus/  lobby/  hud/  results/  settings/  credits/  theme/
├── data/
│   ├── balance/           balance_config.tres
│   ├── graphics/          low, medium, high
│   ├── characters/        chef, mushroom, potato, carrot, steak; sizes: tamaños de los ingredientes
│   ├── abilities/         camouflage, roll, vision, dash, smell
│   ├── sounds/            sounds.tres, con el sonido de cada cosa
│   ├── items/             un archivo por objeto del catálogo
│   ├── voice/             voice_filter.tres, el filtro del chef disfrazado
│   ├── missions/          una por archivo, con lo que puede pedir
│   ├── recipes/           una por plato del chef
│   └── localization/      translations.csv
├── assets/
│   ├── art/  audio/  fonts/  shaders/
└── tests/                 unit/  integration/
```

- Los nombres de carpetas y archivos van **en inglés** (`B6-D15`). Sustituye a los nombres en español (`seta/`, `camuflaje/`…) del borrador del Bloque 6, que contradecían `B10-D05`.
- Una carpeta nueva de primer nivel exige una decisión aprobada.

---

## 4. Autoloads

Lista **cerrada** de seis (`B6-D04`). Añadir otro exige aprobación.

| Autoload | Responsabilidad | No hace |
|---|---|---|
| `EventBus` | Declara los eventos globales de §6 | No guarda estado ni lógica |
| `GameConfig` | Carga y da acceso a los recursos de `data/`. Carga, valida y guarda los ajustes del jugador (§9.1), remapeo e idioma incluidos | No cambia valores de balance en partida |
| `SteamService` | Inicia Steam y atiende sus callbacks. Salas, amigos, nombres y captura de voz | No conoce las reglas del juego |
| `NetSession` | Punto de acceso a la sesión: crear, unirse, salir, lista de jugadores, roles y transporte (§7.1) | No contiene reglas. Delega en `network/` |
| `AudioManager` | Único punto que reproduce música, efectos no posicionales y sonidos de interfaz. Controla los buses | No reproduce la voz |
| `SceneRouter` | Cambia entre menú, sala, partida y resultados | No decide cuándo termina una partida |

- **El estado de la partida no vive en un autoload.** Vive en el nodo `MatchController` de la escena de partida y se destruye con ella.
- `SteamService` debe funcionar **sin Steam**: si no puede iniciarse (CI, instancias locales), queda en modo desactivado, sin errores. Tampoco se inicia sin ventana (pruebas y CI) ni con el argumento `--no-steam`, que va siempre detrás de `--` (capturas e instancias locales), para no mostrar al autor jugando (`B5-D25`). En esos casos solo se ofrece el transporte local en compilaciones de depuración.

---

## 5. Arquitectura del juego

### 5.1 Principios

1. **Las reglas se separan de las escenas.** La lógica de victoria, capturas, hambre, tareas y salida va en clases puras, sin nodos ni red (`B6-D20`). Reciben datos y tiempo, y devuelven el nuevo estado. Así se prueban sin interfaz.
2. **Composición.** Un personaje es la escena base más componentes. Las habilidades son nodos hijos intercambiables.
3. **El anfitrión decide y los clientes muestran.** Un cliente pide; nunca aplica por su cuenta un cambio de reglas.
4. **Los datos mandan.** Los números viven en `data/`.

### 5.2 Escenas principales

| Escena | Contenido |
|---|---|
| `player_base.tscn` | Cuerpo físico, cámara, `StateMachine`, rayo de interacción, emisor de voz, sincronizador, soporte de habilidad |
| `chef.tscn` y una por ingrediente | Heredan de `player_base` y añaden modelo, datos y habilidad |
| `match.tscn` | `MatchController`, el nivel, los jugadores y el HUD |
| `kitchen.tscn` | Una subescena por zona y los nodos marcadores |

### 5.3 Máquinas de estados

Nodo `StateMachine` con un nodo hijo por estado. Solo hay un estado activo, y los cambios pasan siempre por la máquina.

| Máquina | Estados |
|---|---|
| Ingrediente | `Idle`, `Walk`, `Sprint`, `Crouch`, `Air`, `UsingAbility`, `Pushed`, `Carried`, `Marinating`, `Hidden`, `Trapped`, `Eliminated`, `Escaped` |
| Chef | `Idle`, `Walk`, `Crouch`, `Air` (solo caídas), `Smelling`, `Eating`, `Stunned` |
| Partida (`MatchController`) | `Waiting`, `Playing`, `ExitOpen`, `ExitClosed`, `LastSurvivor`, `Finished` |

- «Cargando a alguien» **no** es un estado del chef, sino una condición que convive con caminar o agacharse.
- El estado de la salida (sin abrir, abierta, cerrada) se guarda **aparte** de la fase, porque el último superviviente puede coincidir con cualquiera de los tres.

### 5.4 Nivel

El código encuentra los puntos del nivel por **grupo**, nunca por ruta:

| Grupo | Uso | Mínimo en el nivel |
|---|---|---|
| `spawn_ingredient` | Aparición de los ingredientes | 4 puntos juntos |
| `spawn_chef` | Aparición del chef | 1 |
| `station_post` | Puestos de la estación (`StationPost`): de qué ingrediente es cada uno y dónde se le coloca | 4, uno por ingrediente |
| `task_fuse_item` / `task_fuse_panel` | Fusible y cuadro | 4 / 2 |
| `task_grate` | Rejas | 3 |
| `task_lift_lever` | Palancas del montacargas | 2 |
| `task_lift` | Hueco del montacargas | 1 |
| `task_switch` | Interruptores | 4, en al menos 3 salas |
| `exit_door` | Persiana de cada salida | 2 |
| `ingredient_gap` / `ingredient_gap_frame` | Dintel y marco de cada hueco para ingredientes | 1 |
| `ramp` | Rampas de 5° a 15° | 2 |
| `counter` | Encimeras y cajas a las que se sube con un salto | 1 |
| `disguise_lookalike` | Objetos parecidos a los disfraces | 1 en cada zona |
| `zone` | Volúmenes que dan nombre a cada zona | 6 |
| `item_place` | Sitios donde puede aparecer un objeto, en la zona que los contiene | Más que objetos de esa zona |
| `condiment_box` | Cajas de condimentos (`CondimentBox`), en el almacén | 8, una de cada |

Una prueba automática cuenta los mínimos de los puestos de la estación, las tareas y la salida. Los demás se miran al cambiar el nivel.

Los marcadores de las tareas, salvo los del fusible, van en el suelo, a menos de 0,75 m de un muro, que queda a su espalda (−Z). El objeto se coloca con esa orientación, y el jugador lo usa desde +Z.

### 5.5 Interacción

- Todo lo interactuable lleva un nodo `Interactable` con: tipo, tiempo de mantener, número de usuarios y condiciones de uso.
- El jugador lo apunta con un rayo desde la cámara, que va en la cabeza de su cuerpo. El punto tiene que estar a menos de `interact_ray_length` (2 m) de los ojos de las reglas, los de `camera_height`, y sin pared entre los dos: es lo que comprobará el anfitrión. Lo que no puede usar en ese momento no estorba: el rayo lo atraviesa. Así, con los huecos llenos, un objeto del suelo no tapa un panel, y un puesto o una palanca del otro bando, tampoco lo que hay detrás. **Mientras se mantiene la tecla**, la vista cuenta como estaba al pulsar: la animación de usar la mueve, y eso no suelta el objeto. Solo lo sueltan el ratón, los pies y la tecla.
- `Interactable` **no declara RPC**. Lo usa el servicio de interacción de `network/` (`InteractionLink`), que envía la petición al anfitrión (§7.3).
- `Interactor`, en la escena del jugador, lanza el rayo y emite `pressed` y `released`. La barra de progreso empieza cuando el anfitrión confirma, no al pulsar.
- Cada pulsación lleva un número, y el anfitrión lo devuelve al decir quién usa el objeto. Así, con retraso, la respuesta a una pulsación vieja no se toma por la de la nueva.
- Con `keeps_progress`, lo hecho no se pierde al soltar: el anfitrión guarda los segundos y los manda junto a quién lo usa, y el siguiente continúa desde ahí. Es para objetos de un solo usuario a la vez, como la reja.
- El `id` de cada `Interactable` no puede estar vacío ni repetido: `InteractionLink` da un error al empezar la partida.
- La petición lleva el identificador del objeto y el punto apuntado. El anfitrión comprueba que el punto esté en el objeto, a distancia y sin un muro en medio, y lo repite mientras se mantiene la tecla. Los muebles no cuentan para él: el objeto puede estar sobre uno.
- El anfitrión mide desde la última posición que ha recibido del jugador, no desde la que muestra: tras un corte breve, la que muestra va más atrasada (§7.4). Los últimos mensajes pueden llegar tarde o perderse, así que admite, además de `interact_ray_length`, lo que ese personaje corre en 0,1 s más un envío (`B6-D23`). No es un número de balance.
- En las compilaciones de depuración hay un timbre de prueba en el comedor (`levels/dev/test_bell.tscn`). El recorrido `--tour` pone además cinco objetos a su alrededor (`TestItems`).
- El agarre del chef no usa este rayo: tiene su propia comprobación (`GDD.md` §5.2), en `gameplay/capture/` (`B6-D25`):
  - **El PC del chef elige** a quién agarra con lo que ve y con el alcance exacto del GDD. La petición lleva a quién y hacia dónde mira. Si no llega a nadie, no envía nada.
  - **El anfitrión comprueba** ese objetivo con sus propios datos y `grab_latency_margin` más de alcance. Del chef usa el último sitio aceptado, no el que muestra, que es 0,1 s más antiguo, o casi 0,2 s justo después de un corte corto (§7.4).
  - Con alguien en brazos, la misma tecla envía `request_place`. El PC del chef solo la envía si el puesto que mira es el de su presa, y el anfitrión lo comprueba igual que un agarre.
  - **El rescate no tiene petición propia**: cada `StationPost` lleva un `Interactable`, que solo se puede usar mientras su ingrediente está en él. Al acabar de mantenerlo, el anfitrión libera al ingrediente y avisa a todos.
  - **El aliño** (`DressingLink`). `Dressings` es la regla pura: sortea la preparación de cada ingrediente con el número de la partida (§5.6), así que no viaja, y recuerda lo que ya lleva cada uno. Cada máquina tiene la suya, y la del anfitrión es la de `CaptureRules`, que lleva los estados: `PLACED` (le falta algo), `MARINATING` y `READY`. El bote se usa con `UseLink` (§5.12); se cuenta con `notify_ingredient_dressed` y `notify_dish_ready`.
  - **Comer** (`EatingLink`). La tecla de agarre envía `request_eat` si no hay nadie libre al alcance y el puesto de delante tiene un plato listo; si no, sigue el camino de `CaptureLink`. `CaptureRules` decide a quién se come (`eaten`) y cuenta los 3 s, en los que el chef no agarra a nadie. `notify_ingredient_eaten` llega justo antes de la eliminación. Cada máquina pone entonces un modelo del ingrediente en las manos del chef (`Meal`), porque el cuerpo eliminado desaparece en el acto, y lo deja quieto en el estado `Eating`. Los brazos del chef siguen al ingrediente con código (`EatingArms`) sobre la animación de cargar. La campana (`ServingDome`) es de cada `StationPost`.
  - **Atacar al chef** (`StunLink`). El cuchillo va por `UseLink` (§5.12), y el anfitrión comprueba su alcance como el de un agarre. El plato lo oye de `Item.struck`, que solo cuenta en el anfitrión. `CaptureRules.stun_chef` libera a quien lleva, corta la comida y no deja agarrar ni comer mientras dura. `notify_chef_stunned` lleva a quién suelta, cuánto dura y dónde aparece el liberado: el primer sitio alrededor del chef en el que cabe. Cada máquina cuenta el tiempo y enseña las estrellas (`Dizziness`), y la del chef lo deja quieto en el estado `Stunned`, que comparte script con `Eating`.
  - **El libro** (`RecipeBook`) es un `Interactable` de los dos papeles. Solo la máquina de quien lo usa enseña sus páginas (`RecipePages`), con lo que ya sabe y los platos de `data/recipes/`.
  - **Fallar no cuesta nada** (`B3-D13`): si el anfitrión no admite un agarre, solo lo anota en el registro, y el chef puede volver a intentarlo en el acto. Igual con la petición de quien no es el chef o ya carga a alguien.

### 5.6 Tareas

En `gameplay/tasks/` (`B6-D27`):

- **`TaskDraw`** elige los puntos de cada grupo a partir de un número. El anfitrión lo sortea y lo manda con `notify_match_started`: con el mismo número y el mismo nivel, todas las máquinas eligen lo mismo.
- **`TaskLink`** coloca en esos puntos la escena de cada tarea, y es el único con RPC. Cuando el anfitrión ve una tarea hecha, avisa con `notify_task_completed`.
- **`TaskObject`** es la base de esas escenas. Solo dice que los jugadores la han hecho: las teclas y las distancias ya las comprueba la interacción.
- **`TaskBoard`** es la regla pura: qué tareas están completas. Ninguna se deshace.
- **El fusible** es un objeto (§5.12). `TaskLink` da el sitio sorteado, y `FusePanel` pregunta con `carries` si el jugador lo lleva en algún hueco. Al completarse la tarea, desaparece.
- **Orden de los avisos:** si aplicar un aviso puede provocar otro, el anfitrión se lo aplica el último, después de mandarlo a los demás. Así, el uso llega siempre antes que la tarea completada.
- **Los dos interruptores** (`TwinSwitch`): el anfitrión cuenta `twin_switch_window` entre los dos mensajes que recibe, con la regla pura `SwitchPress`. Si se acaba, avisa con `notify_task_reset`, así que todas las máquinas ven las pulsaciones y el reinicio en el mismo orden. La latencia de cada jugador sí cuenta dentro de la ventana.
- **El montacargas** son dos objetos de la misma tarea: `LiftLever` y `FreightLift`. La palanca se mantiene sin límite de tiempo. Cada máquina abre su trampilla según quién dice el anfitrión que la mantiene y según los cuerpos que ve, sin mensajes propios. La trampilla cuenta como mueble (capa 2), así que no protege del agarre.
- **Puertas que se cierran** (`Gate`, hijo del cuerpo sólido, en la trampilla, en la persiana de la salida y en los muebles que se abren): las máquinas no las abren ni las cierran a la vez. Al comprobar un movimiento (§7.4), el anfitrión deja cruzarlas durante 1 s después de cerrarse y, en el montacargas, siempre a quien ya estaba dentro. Quien viene de fuera con la puerta cerrada se corrige como con cualquier pared.
- Un objeto que cae dentro de un área del grupo `no_items` vuelve a su origen, como en cualquier sitio inaccesible.
- `task_progressed` se emite cuando alguien suelta la tarea o la termina, no en cada fotograma.

### 5.7 Salida

En `gameplay/exit/` (`B3-D54`):

- **`ExitRules`** es la regla pura de una salida: sin abrir, abierta o cerrada, y el tiempo que queda. La de cada puerta solo la tiene el anfitrión; la de la trampilla, todas las máquinas. La principal se abre una vez; la de emergencia, las que haga falta, sin límite de tiempo hasta que `close_in` se lo pone.
- **`ExitLink`** enciende las luces, abre la puerta principal con la última tarea y la cierra. Mira cuánto lleva ardiendo el fuego (`FireLink.has_burnt_long`) para abrir y cerrar la de emergencia. Es el único con RPC: `notify_exit_opened`, `notify_exit_closed`, `notify_emergency_opened`, `notify_emergency_closed` y `notify_ingredient_escaped`.
- **`HatchLink`** es la trampilla, y no tiene RPC. `DrawnPlace` la pone en uno de los `Marker3D` del grupo `hatch_place` con la semilla de la partida, como al veterano. Abrirla es usar un `Interactable` (§5.5), así que cada máquina la abre y cuenta sus 30 s al oír `notify_used`. El anfitrión mira quién la pisa y usa `ExitLink.let_out()`. En cada máquina, `HatchLink` mira si quien se ve en pantalla es el chef o lleva el mapa en la mano, o si la Visión de esa máquina la marca (`Hatch.is_spotted`), y la enseña o la esconde.
- **`ExitDoor`** es cada puerta del nivel, y su `id` dice cuál: `main` o `emergency`. Se abre como una persiana, hasta 1,3 m: los ingredientes pasan de pie, y el chef no cabe ni agachado. Es solo geometría, sin capas ni reglas propias. El cartel de la de emergencia sale de `translations.csv`, como cualquier texto.
- El anfitrión da por fugado a quien está libre y tiene el cuerpo bajo la persiana o al otro lado. Detrás hay 4 m de suelo, porque quien cruza sigue corriendo hasta que llega la respuesta.
- Cada máquina cierra su puerta cuando le llega el aviso. Por eso el anfitrión acepta durante 1 s más a quien ya había cruzado para sus propios ojos. No es un número de balance: nadie puede entrar con la puerta ya cerrada.
- La alarma está preparada, pero no tiene sonido por ahora (`B4-D37`).

### 5.8 Último superviviente

- **`FinaleRules`** es la regla pura: cuándo empieza, cuándo toca dar posiciones y cuándo gana. Recibe cuántos ingredientes quedan en juego y si la salida se ha cerrado.
- **`FinaleLink`** la aplica en el anfitrión. `notify_last_survivor` llega a todos; `notify_places`, solo al chef; y `notify_pulse`, solo al último.
- El chef las ve con `Silhouettes`, en su propia escena: siluetas quietas, visibles a través de los muros (`B3-D55`).
- `Countdowns` (`ui/hud/`) muestra las dos cuentas atrás. Solo las enseña: el final lo decide el anfitrión.
- Quien es revelado oye el sonido que eligió el autor. El aviso del último superviviente, por ahora, no suena (`B4-D37`).

### 5.9 Hambre

`HungerRules` (`gameplay/hunger/`) cuenta el tiempo de partida, y `HungerLink` avisa de cada fase con `notify_hunger_phase`. El anfitrión se aplica la fase antes de avisar: cuando el chef empieza a correr más, su nueva velocidad ya está permitida, así que no se corrige.

### 5.10 Habilidades

En `abilities/`, con su nodo de red en `network/` (`B6-D29`):

- **`AbilityLink`** es el único con RPC. El cliente pide con `request_ability`. El anfitrión comprueba que juega, que está libre o que es el chef disfrazado (§5.19), y que no espera, y avisa a todos con `notify_ability_activated` o, si no hay nada sobre lo que usarla, solo a quien la pidió con `notify_ability_failed`.
- **`Ability`** es la base de cada una: un nodo hijo del jugador, en todas las máquinas. `choose` decide en el anfitrión y `start` lo aplica en todas. El número que viaja entre ambos solo lo entiende cada habilidad.
- **`Cooldowns`** cuenta la espera de cada jugador en todas las máquinas. La del anfitrión decide; las demás solo se enseñan.
- **La Visión** (`Vision`) manda el índice de su objetivo en una lista que tiene el mismo orden en todas las máquinas. Solo la Zanahoria pinta el contorno, con `Highlight`: una pasada marca en el *stencil* dónde está el objeto entero y otra pinta el borde fuera de esa marca. El bit 1 del *stencil* queda reservado para ella. La trampilla abierta la enseña ella misma (`Hatch.is_spotted`), porque a los demás no se les dibuja.
- **La Embestida** (`Dash`) la mueve la máquina de quien embiste, en el estado `UsingAbility`, y los demás la ven con su movimiento. El anfitrión la reconoce porque va más rápido de lo que nadie corre, y empuja a quien atraviesa donde él lo muestra. Si se para entre dos mensajes, el último tramo parece más lento: también cuenta, sin pasar de `distance`. Deja de mirar si atrapan al Filete: el salto a los brazos del chef es igual de rápido. Todos reciben `notify_pushed`, y `Knockdown` cuenta en cada máquina el tiempo que el derribado pasa en el suelo. Solo la suya mueve el cuerpo, en el estado `Pushed`, siempre agachado: `FallRules` reparte el empujón y lo que rueda después en el tiempo que pasa en el suelo, frenando sin saltos. Mientras tanto, el anfitrión rechaza su habilidad y los objetos que use. Quien embiste agachado sigue así mientras mantenga la tecla o no quepa de pie: si no, se atascaría en los huecos.
- **Rodar** (`Roll`) la mueve también la máquina de quien rueda, con la regla pura `RollRules`. Al chocar, o si algo le saca de `UsingAbility`, lo dice con `request_ability_end`, y el anfitrión lo cuenta a todos con `notify_ability_ended`. Si ese aviso no llegara, acaba en cada máquina al pasar su tiempo. La cámara de quien rueda gira con su cuerpo (§5.11).
- **El Camuflaje** (`Camouflage`) no tiene duración: `lasts` dice que la misma tecla lo quita y que la espera empieza entonces. El disfraz elegido viaja en `request_ability`. `AbilityKeys` cuenta en su máquina los 1,5 s con la tecla pulsada, ya en el estado `UsingAbility`, y solo entonces lo pide: el anfitrión no mide ese tiempo. `request_ability_hold` es para que los demás la vean prepararse. Solo cambia lo que se ve: el cuerpo, la voz y el agarre siguen igual. El fusible que lleve tampoco se ve mientras tanto. La máquina de la Seta dice cuándo se mueve, y el anfitrión lo quita de todas formas a quien se aleja más de 0,5 m de donde se plantó. Lo mide desde 1 s después de empezar, porque antes pueden estar llegando sus últimos pasos: en ese segundo, un cliente modificado puede andar disfrazado (límite conocido).
- **El Olfato** es del chef y tiene su propio nodo de red, `SmellLink`. El anfitrión cuenta los 2 s, y al terminar manda `notify_smell_revealed`, con los rastros, **solo al chef**. El anfitrión guarda el paso de cada ingrediente (`ScentTrail`) y envía solo la parte que está al alcance del chef, ya desviada, así que no recibe el camino exacto. Donde un rastro sale del alcance y vuelve lleva una marca (`ScentTrail.GAP`, un vector infinito), que cuenta como un sitio más y no se dibuja. Límite conocido: eso vale para un juego sin modificar. El movimiento de todos llega a todas las máquinas (§7.4), así que un cliente modificado ya sabe dónde está cada uno. El chef lo dibuja con `ScentClouds`. A los demás solo les llega que empieza y que acaba. `Smell` es su componente en el cuerpo del chef, en el estado `Smelling`, y hace sonar la inhalación.
- **Hasta dónde llega** lo dice `SmellReach`, igual para lo que revela y para lo que se oye: de la cabeza del chef a cada sitio del rastro, a 0,8 m del suelo, o a la cámara de quien escucha, con el filtro de §8.2.
- **Quedarse quieto** (`Stillness`) es común al Olfato y al Camuflaje. La máquina de cada uno lo sabe por sus teclas. El anfitrión lo comprueba por su posición, pero solo desde 1 s después de empezar: antes pueden estar llegando sus últimos pasos.

Los servicios de una partida (interacción, capturas, aliño, objetos, tareas, salida, hambre, último superviviente, habilidades, Disfraz, olfato y final) cuelgan de `MatchServices`, que vive con la sesión.

### 5.11 Aspecto de los personajes

`CharacterLook` es lo que los demás ven de un jugador: el nodo `Visual` de `PlayerBase`. No cambia nada del juego: la cápsula de colisión es otra y no se entera del modelo.

- **Modelo.** `CharacterData.model` y, para quien ha sido rescatado, `cooked_model`. Con `half_cooked_model`, que solo tiene el Filete, el primer rescate pone ese y el segundo, el otro. Si a un personaje le falta alguno, `CharacterData.find_problems` lo dice al arrancar. El origen está en los pies y mira hacia -Z.
- **Tamaño de los ingredientes** (`B3-D69`). `GameConfig` pone en los cuatro `CharacterData` el cuerpo y la cámara de un `IngredientSize`: al arrancar, el de `ingredient_size`. En depuración, `debug_ingredient_size` dice cuál quiere quien crea la partida, y se cambia en la sala o con `--local-size=N` (`python tools/instances.py 5 --start --size 50`). Las demás máquinas lo reciben con `notify_match_started`, junto a los personajes. `LevelGaps` pone los huecos a la altura de ese tamaño al empezar: el nivel está guardado, y su luz calculada, con el de por defecto. El modelo se escala con `CharacterData.model_scale`, y anda más deprisa cuanto más pequeño es, para que los pies no resbalen.
- **Animaciones.** `LookMoves` elige cuál se ve, como regla pura, con la velocidad, la postura y lo que hace el jugador. Esto último lo pone `Gestures` en cada fotograma, para todos los cuerpos que se ven, con lo que esa máquina ya sabe. El único mensaje para una animación es `notify_ability_hold`, que enseña a la Seta preparándose (§5.10). Lo que pasa una vez (agarrado, rescatado, mirar lejos) se pide con `CharacterLook.do_once`. El cambio de una a otra dura siempre lo mismo (`CharacterLook.BLEND`): mientras tanto, la nueva va a su velocidad normal, porque el motor también acelera o frena el cambio. Un modelo que no tiene la que toca sigue con lo que hace en el suelo: es el caso del chef, que no salta ni aterriza. Con alguien en brazos no lo suelta ni agachado ni al caer. El chef no esprinta: camina más deprisa cuanta más hambre tiene.
- **La vista de cada jugador** (`OwnView`, `B4-D12`). Es solo para los ojos. Las reglas siguen midiendo desde `Head`, que no se mueve con las animaciones: desde ahí mira, habla, alumbra y agarra. Lo que oye sí gira, porque Godot escucha desde la cámara.
  - Cuando el esqueleto ya está en su sitio (`CharacterLook.drawn`), la cámara va a donde esté el hueso de la cabeza (`head_pose`), a `camera_height` del suelo cuando el cuerpo está recto.
  - De pie gira con el vaivén de los pasos y de los golpes, pero no con las posturas que duran: quien corre inclinado o se agacha (`Squat.turned`) sigue mirando recto. Tumbado gira tanto como el cuerpo, salvo con `does_view_roll` apagado.
  - Una bola de 9 cm, desde el centro del cuerpo, la para antes de cada pared.
  - `SeenFromInside` quita de la malla la parte que va con la cabeza. En los ingredientes, que no tienen cuello, es todo el cuerpo menos brazos y piernas. Tampoco da sombra: taparía la linterna propia.
  - El espectador usa lo mismo en el cuerpo de quien sigue. En el disfraz no hay cabeza, y la cámara se queda en `Head`.
- **Lo que se lleva en la mano** (`HoldingArm`). Otro modificador lleva el brazo derecho hasta el objeto y, si no llega, lo estira. Su dueño lo ve más lejos de los ojos que los demás, y delante de las paredes.
- **Agachado** (`Squat`, `B4-D44`). Un modificador del esqueleto baja e inclina el cuerpo entero, sin escalarlo, y coloca pies y manos en el suelo después de la animación, que sigue dando los pasos. Cada personaje tiene su `SquatPose` en `entities/player_base/squats/`: es solo para la vista, y no son valores de balance. Si el modelo o la altura de los huecos cambian, hay que mirar que nada asome por el dintel.
- **Tumbado.** Quien rueda o ha sido derribado va atravesado en su camino y gira lo mismo que avanza, mire donde mire su jugador. Cada máquina lo calcula con lo que ve avanzar. Tarda 0,2 s en caer y en levantarse, sin saltos.
- **Cuerpo inerte** (`LimpLimbs`, `B3-D67`). Brazos y piernas de un derribado son palos que cuelgan del cuerpo, caen y chocan con el nivel. Lo calcula cada máquina sobre el esqueleto, después de la animación, y es solo para la vista: no ocupa sitio ni viaja por la red. No son huesos físicos de Godot, que serían diez cuerpos más por derribado.
- **Material.** Uno para todos, `character_material.tres`: `character_toon` con el contorno en su siguiente pasada (§11.2). El color va en los vértices, y su alfa es la parte del contorno que lleva cada pieza: los ojos, menos que el cuerpo.
- **Sombra propia** (`B4-D29`). Un personaje no se da sombra a sí mismo, para que la cabeza no le tape la cara, pero sí al suelo y a las paredes, y recibe la de la cocina. En los mapas de sombras, `own_shadow.gdshaderinc` aleja su cuerpo 0,6 m de la luz, sin bajar del suelo. Límites: a menos de esa distancia de una pared, u otro personaje, la sombra que les da sale cortada o no sale; y tumbado o rodando, el cuerpo se aleja menos y aún puede oscurecerse algo la cara. `levels/dev/character_light.tscn` lo enseña con la luz desde seis sitios.
- **De dónde sale.** `art_source/characters/build_<personaje>.py` crea el `.blend` y el `.glb` desde cero con `blender --background --factory-startup --python <script>`. Lo que comparten los cuatro ingredientes (extremidades, esqueleto y animaciones) está en `ingredient.py`: si cambia, hay que volver a crear todos. El chef tiene su esqueleto y sus animaciones en `build_chef.py`, y de ese módulo solo usa cómo se hacen y se exportan las mallas. Un cambio de aspecto se hace en el script. `levels/dev/character_view.tscn` los enseña todos, y las flechas los giran.

---

### 5.12 Objetos

En `gameplay/items/` (`B6-D28`):

- **`ItemData`** (`data/items/`) es cada objeto del catálogo. `GameConfig.items` los tiene por el nombre de su archivo, y su texto es `ITEM_` más ese nombre.
- **`Item`** es uno de los de la partida: en su sitio, llevado, en el aire o gastado. Como el cuerpo de un capturado, lo coloca cada máquina en la mano de quien lo lleva (§5.11), sin mensajes de posición. En la mano no se puede apuntar, para que no tape nada.
- **`Pockets`** es la regla pura de los huecos, y **`ThrowRules`**, la de la distancia y la velocidad de salida. **`ItemBoard`** sabe qué lleva cada jugador en cada máquina. El número de un objeto es su puesto en la lista de la partida, el mismo en todas.
- **`ItemLink`** y `UseLink` son los únicos con RPC. Coger va por la interacción de siempre (§7.3): cada máquina lo aplica al oír `notify_used`. Lo demás se pide con `request_slot`, `request_drop`, `request_charge` y `request_throw`, y se cuenta con `notify_slot`, `notify_item_dropped`, `notify_item_thrown`, `notify_item_broken` y `notify_item_returned`.
- **La carga la mide el cliente**, pero el anfitrión no acepta más tiempo del que ha pasado desde `request_charge`, con 0,25 s de margen.
- **El vuelo** (`Flight`) lo calcula cada máquina con la misma salida. Solo el anfitrión decide dónde termina: lo manda con `notify_item_dropped`, o con `notify_item_broken` si se rompe o mancha a alguien, y mientras tanto el objeto espera donde ha chocado.
- **El ruido** no viaja: cada máquina lo hace cuando ve llegar el objeto al suelo (`item_landed`), en `MatchSounds`.
- **Lo que se rompe o se gasta** queda en `GONE` con su número de siempre. `ItemReturns` cuenta en el anfitrión lo que falta para que vuelva, igual que lo que ha quedado donde nadie llega. El sitio nuevo lo elige `ItemBoard` entre los libres de las zonas de ese objeto.
- **`ItemDraw`** es la regla pura del sorteo: reparte primero los objetos con menos zonas. Sale del mismo número que el de las tareas (§5.6), así que no viaja nada. **`ItemPlaces`** le da los sitios del nivel, los del grupo `item_place`. Al cambiar el nivel, hay que mirar que sigan al alcance de todos: una prueba lo comprueba para los ingredientes.
- **`UseLink`** es el clic izquierdo. Pide con `request_use`, y el anfitrión llama a quien sepa de ese uso (`ItemData.use`, `users`): por ahora, `DressingLink`, `TrapLink`, `StunLink`, `FireLink`, `ExtinguisherLink`, `SkewerLink` y `PrizeLink`. Si el objeto se gasta, lo cuenta con `notify_item_used_up`, y a los 60 s reaparece, salvo los condimentos y, A CONFIRMAR (`B3-D133`), los premios (`ItemData.ONLY_ONCE`). `hints` dice qué haría ahora la tecla, para el HUD (`UseLabel`). Un texto `UI_HUD_CANNOT_…` dice por qué no se puede, y se enseña sin la tecla.
- **`CondimentBox`** no crea objetos: como solo hay un bote de cada condimento, saca el de siempre, con su número, de donde esté o de `GONE`. Cada máquina lo aplica al oír `notify_used`.
- **`ItemLosses`** es lo que un jugador pierde sin querer: escucha al bus en el anfitrión y dice dónde cae cada cosa.
- **La mancha** (`ScreenStain`) es del HUD: la ve quien mira por los ojos del golpeado, también un espectador. Cada máquina guarda la de cada jugador (`Splashes`), para que un golpe a otro no quite la que se ve.
- **`ItemGround`** dice dónde cae un objeto y si alguien puede llegar a él. El grupo `no_items` marca las zonas donde no puede quedarse.
- **`Interactable.roles`** dice si un objeto es de los ingredientes, del chef o de los dos. El chef usa la tecla de agarrar: si la pulsa con alguien a tiro, esa pulsación es del agarre hasta que la suelta.

### 5.13 Muebles que se abren

En `gameplay/furniture/`:

- **`Hideout`** se coloca en el nivel delante del `LevelBlock` que abre (`furniture`): su origen es el centro de la base del hueco, y mira a +Z. Tiene 1 o 2 puertas, o ninguna si es un cajón. Su número es su puesto en el nivel, el mismo en todas las máquinas.
- **`HideoutRules`** es la regla pura: qué hace la tecla y quién está dentro.
- **`HideoutLink`** es el único con RPC. Abrir, cerrar y meterse van por la interacción de siempre (§7.3), pero solo el anfitrión aplica la regla, y cuenta cómo queda el mueble con `notify_hideout`. Salir se pide con `request_leave_hideout`. A quien agarran o eliminan lo saca cada máquina al oír ese evento, sin mensajes propios.
- **El cuerpo de quien se esconde** lo coloca cada máquina, como el de un capturado (`Captivity`, §7.4). `is_sheltered` dice si el mueble está cerrado, y es lo que mira el agarre (§5.1).
- **La tecla que saca no vuelve a meter:** una tecla que ya estaba pulsada cuando el jugador recupera las manos no cuenta como pulsación nueva (`Interactor`). Vale también tras un derribo.
- **`HideoutLeaf`** es la puerta o el cajón. Abierta, está en la capa 2 y lleva una `Gate` (§5.6) que deja pasar siempre a los ingredientes. Sus cuerpos la atraviesan porque la tienen como excepción de choque: así no hace falta otra capa (§10).
- **No se cierra encima del chef:** cada máquina mira al chef que muestra. En la suya, el chef puede haber entrado en el hueco de la puerta antes de saber que está abierta, así que el anfitrión lo deja estar ahí hasta 1 s después de verlo salir. Con la puerta abierta desde hace más tiempo, no lo deja entrar.
- **`HideoutInside`** es lo que ve quien mira desde dentro: una caja oscura con una rendija. Solo existe en su máquina, que mientras tanto no dibuja el mueble, porque sus caras de atrás la taparían.
- `ItemGround` (§5.12) no cuenta las puertas ni los cajones abiertos como sitio donde dejar un objeto.

### 5.14 Trampas

En `gameplay/traps/`:

- **Una trampa es un objeto más** (§5.12): se coge, se lleva, se suelta y se lanza igual. **`Trap`** es su aspecto (`ItemData.model`), y sabe si está cerrada, lista o con alguien. Lleva un `Interactable` para el compañero que ayuda, que solo existe con alguien dentro.
- **`TrapPlace`** dice dónde queda y si puede estar ahí. Lo usan el HUD del chef (`TrapLabel`) y el anfitrión, cada uno con lo que sabe. Las salidas son los `LevelBlock` del grupo `exit_door`, y los huecos, los de `ingredient_gap`.
- **`EscapeSequence`** es la regla pura de las teclas. Usa las acciones de moverse, así que sigue a las teclas remapeadas.
- **`TrapLink`** es el único con RPC. Ponerla va por `UseLink`, y se cuenta con `notify_trap_placed`. El anfitrión mira en cada paso quién ha pisado una, entre el último sitio de cada ingrediente y el de ahora, para que nadie la cruce de un salto entre dos mensajes, y lo cuenta con `notify_trap_sprung`. Salir se cuenta con `notify_trap_released`. A quien agarran o eliminan lo saca cada máquina al oír ese evento.
- **Las teclas** las cuenta primero la máquina del atrapado, para que la barra no espere a la red. Solo envía las que avanzan (`request_struggle`), y el anfitrión lleva su propia cuenta, que es la que libera.
- **El cuerpo del atrapado** lo coloca cada máquina (`Captivity`, §7.4), en el centro de la trampa y en la postura que tenía.

### 5.15 Fuego

En `gameplay/fire/`:

- **`FireRules`** es la regla pura: qué fogones tienen aceite, por dónde va el fuego (`out`, `burning`, `smoke`, `alarm`) y cuánto falta para poder prender otro.
- **`Stove`** es el marcador de cada fogón, en el grupo `stove`. Su número es su puesto en el nivel. Se alcanza como un puesto. El aceite y las llamas (`Flames`) se crean al jugar, con formas del motor y una luz sin sombra, así que no cuentan para la luz calculada (§11).
- **`FireLink`** es el servicio del fuego, con `notify_oil_poured`, `notify_fire_started` y `notify_fire_put_out`. Echar el aceite y prender van por `UseLink` (§5.12). **Cada máquina cuenta el tiempo** desde esos mensajes, así que el humo y la alarma no viajan. `put_out()` lo apaga, en el anfitrión.
- **`ExtinguisherLink`** es el servicio del extintor. El uso llega por `UseLink`, y el anfitrión mira qué hay delante: el fuego o un ingrediente. Apagar se cuenta con `notify_spraying`, y el anfitrión comprueba en cada paso que el chef sigue delante y con él en la mano. `ItemKeys.use_ended` dice que se ha soltado la tecla, y va con `request_stop_spraying`. Contra un ingrediente, `notify_extinguisher_emptied` lo vacía y `AbilityLink.push` derriba, con los números de la Embestida.
- **`ExtinguisherStation`** es la estación del nivel: dice dónde empieza el extintor y es un `Interactable` (§5.5) que solo existe mientras el chef lo lleva vacío. Cada máquina lo llena al oír `notify_used`. **`Extinguisher`** es el aspecto del objeto, su `model`, con el piloto y la espuma.
- **`SmokeView`** pone el humo: una niebla por distancia en la cámara de ahora (`Camera3D.environment`), más cerrada si quien mira es el chef. Depende de la zona (`LevelZone`) donde está la cámara. Las llamas, las siluetas del chef, el rastro del Olfato y lo que marca la Visión se ven a través.
- **La sordera está en un solo sitio**, `AudioManager.is_deaf`, que pone `SmokeView`. Lo miran `PlacedSound` y `VoiceSpeaker` (§8.2), así que un sonido nuevo con sitio la cumple sin hacer nada.
- **`SmellLink`** y **`FinaleLink`** preguntan a `is_alarm_on()` en el anfitrión: el primero avisa solo al chef con `notify_smell_burning`, y el segundo no manda posiciones.

### 5.16 Corte de luz

En `gameplay/power/`:

- **`PowerLink`** es el servicio, y no tiene RPC: el cuadro es un `Interactable` (§5.5), y **cada máquina hace lo mismo** al oír `notify_used`. Gasta la llave y el cuchillo, cambia la luz y avisa con `power_changed`. El anfitrión, además, apaga el fuego con `FireLink.put_out()` y para el macerado con `CaptureRules.is_frozen`. `FireLink.has_power` impide prender otro.
- **`MainPanel`** es el cuadro. Con luz es de los ingredientes, y sin ella, del chef: cambian su texto, su papel y lo que hay que mantener la tecla.
- **`Blackout`** (`levels/kitchen/`) quita la luz precalculada (§11.2), esconde todas las lámparas y pone otro `Environment`, `dark`, con la luz roja. Se retoca en `kitchen.tscn`. Tarda menos de 2 ms. `SmokeView` copia el `Environment` de cada momento.

### 5.17 El veterano y sus misiones

En `gameplay/missions/`:

- **`MissionRules`** (clase pura, solo en el anfitrión) sabe qué misión tiene cada uno, cuántas ha entregado y si puede tener otra. Reparte con la semilla de la partida, y no repite una a nadie mientras le quede otra posible. **`MissionData`** es el recurso de cada misión (`data/missions/`): una nueva de traer algo solo necesita su archivo y su texto, `MISSION_<ID>`.
- **`MissionLink`** es el servicio. Hablar con el veterano es usar un `Interactable` (§5.5), así que no hay `request_*`. El anfitrión contesta con `notify_mission_given` (vacía si no hay más), `notify_mission_done`, `notify_mission_delivered` y `notify_veteran_hidden`. Cada 0,5 s mira si las misiones siguen siendo posibles. Las hazañas le llegan con `achieve()`, desde `FireLink.lit`, `TrapLink.disabled`, `player_hit`, `recipe_trashed` y `power_changed`.
- **`Veteran`** es una escena con el personaje y su armario. `DrawnPlace` lo pone al empezar en uno de los `Marker3D` del grupo `veteran_place`, sorteado con la misma semilla en cada máquina. `sees()` es su vista: la única «detección» del juego, y decorativa (`B2-D02`). Su modelo sale de `build_veteran.py`, con las extremidades de los ingredientes y un esqueleto propio, y el armario y su puerta, de `build_veteran_cupboard.py`: el tirador está en el mismo sitio en los dos, para que la mano caiga en él. Al esconderse y al salir, el paso y la puerta van en la animación: el hueso `door` dice cuánto gira la puerta de la escena. Si el chef vuelve a mitad, termina una animación antes de empezar la otra. Su material brilla un poco (`glow`), para que se le adivine a oscuras.
- **`Skewer`** es el aspecto del pincho, con lo que lleva, y **`SkewerLink`**, quien pincha: pide con `request_use`, como los demás usos (§5.12), y avisa con `notify_pierced`.

`UseLink.spend()` gasta un objeto desde cualquier regla del anfitrión.

**Los premios** (`gameplay/prizes/`). Son objetos de `ItemBoard` desde el principio, pero gastados: no están en ningún sitio hasta que `PrizeLink`, al oír la tercera `mission_delivered` de alguien, saca uno con `notify_prize_given`. El mapa de la trampilla sale igual, con la séptima del equipo. El orden sale de la semilla, y solo lo tiene el anfitrión. Usarlos va por `UseLink`, y se cuentan con `notify_wrapped`, `notify_preserved`, `notify_buttered`, `notify_slipped` y `notify_slashed`. Cada máquina cuenta sus segundos.

- **El film** apaga el cuerpo y lo que lleva en las otras máquinas (`PlayerBase.is_invisible`). La colisión y las posiciones no cambian, así que el agarre y el Olfato funcionan igual.
- **El conservante** sube el límite de esa persona en `CaptureRules.limits`.
- **`Butter`** (clase pura, dentro de `CaptureRules`) decide si un agarre resbala, antes de contar la captura.
- **El jamonero** es `StunLink.attack()` con sus segundos.

### 5.18 Los platos del chef

En `gameplay/cooking/`:

- **`Cooking`** (clase pura) es lo que tiene dentro un aparato: vacío, a medias, cocinando o a punto. Dice si acepta una cosa: tiene que haber un plato de ese aparato que la lleve junto con lo que ya hay. **`RecipeData`** es el recurso de cada plato (`data/recipes/`): uno nuevo solo necesita su archivo y sus textos, `RECIPE_<ID>` y `RECIPE_<ID>_EFFECT`.
- **`Appliance`** es la escena de cada aparato, con un `Interactable` que cambia según lo que tenga: el chef lo vacía o se lo come, y un ingrediente lo tira. Todas las máquinas tienen los mismos, en el orden del nivel.
- **`CookingLink`** es el servicio. Meter algo va por `UseLink`, que le pregunta antes que a nadie (`cook`), sea cual sea el uso del objeto: así un tomate se cocina, y la sal, delante de un aparato, también. Se cuenta con `notify_put_in`. Cada máquina cuenta los 60 s, y para cuando no hay luz, pero solo el anfitrión dice que está a punto, con `notify_dish_cooked`. Vaciar, tirar y comer son usos del `Interactable` (§5.5), sin mensajes propios.
- **`ChefBusy`**, dentro de `CaptureRules`, lleva lo que ocupa al chef: una comida, de lo que sea, o estar aturdido.
- **`Dish`** es lo que el chef se lleva a la boca (`Meal`).
- **`ChefPerks`** (clase pura) son las ventajas que tiene el chef, en `Chef.perks`. Todas las máquinas oyen qué se come, así que todas lo saben sin mensajes. Lo que cambia lo que alguien puede hacer se pregunta donde se decide: la velocidad y el alcance, en `Chef`; los ataques, en `StunLink`; el humo, en `SmokeView`; los muebles, en `HideoutLink`; las siluetas, en `SmellLink` (`notify_smell_places`, solo para el chef), y el caldo, en `CookingLink`.
- **`PerkLink`** es el servicio de las que cambian algo una vez, al oír `recipe_eaten`: el macerado, los huecos, el sonido de las tareas, el fogón que se apaga con las manos y la tercera trampa. Esa existe desde el principio, gastada, como los premios (§5.17), y sale con `notify_trap_given`.

### 5.19 El Disfraz del chef

- **El nodo sigue siendo `Chef`**, así que lo que es de su bando no cambia: no hace tareas, no sale y las trampas no lo cogen. `put_mask_on` y `take_mask_off` cambian en todas las máquinas su `CharacterData`, y con él el cuerpo, la cámara, la linterna, la resistencia y el modelo (`CharacterLook.start`, con el que lleva puesto el imitado). También su capa de colisión, para que los demás lo atraviesen como a uno de ellos.
- **`Chef.is_seen_as(jugador)`** dice si alguien parece el chef. Lo pregunta todo lo que podría delatarlo o que solo hace el chef a la vista: la música, los pasos, el veterano, las puertas de los muebles, el HUD, la cocina y el aliño. `InteractionRules.is_for` solo le deja usar lo que es de los dos bandos, e `Item.would_unmask` esconde lo que un ingrediente no puede llevar.
- **`DisguiseLink`** es el servicio, en `gameplay/disguise/`. El chef pide con `request_disguise`, y el anfitrión lo cuenta con `notify_disguised`. Le pide a `AbilityLink` la habilidad del imitado (`give`), que se va con `forget`. Cada máquina cuenta los 60 s, pero solo el anfitrión lo termina, con `notify_disguise_ended` y el sitio: al acabar el tiempo, al oír `ingredient_grabbed`, o cuando `StunLink` dice que le han dado.
- **`ChefPlace`** busca ese sitio, en círculos cada vez más grandes: un suelo de `world_walls`, donde quepa de pie y al que se llegue sin hacer una tarea.
- Al ponérselo y al quitárselo, `MovementSync.restart` empieza de nuevo con las medidas del otro cuerpo (§7.4).

## 6. EventBus

Lista inicial y cerrada (`B6-D19`). Añadir un evento exige actualizar esta tabla en el mismo PR. Los emite cada máquina **localmente** cuando conoce el hecho: el bus no viaja por la red.

| Evento | Datos |
|---|---|
| `match_phase_changed` | fase anterior, fase nueva |
| `match_finished` | resultados por jugador |
| `match_aborted` | motivo |
| `role_assigned` | jugador, rol, ingrediente |
| `ingredient_grabbed` | ingrediente, número de capturas |
| `ingredient_placed` | ingrediente, puesto |
| `marinating_started` | ingrediente, puesto, duración. Con la preparación completa |
| `dish_ready` | ingrediente |
| `ingredient_eaten` | ingrediente. Justo antes de su eliminación |
| `ingredient_rescued` | ingrediente, rescatador |
| `ingredient_eliminated` | ingrediente, motivo: `captures` (llegó a su límite), `marinated` (el chef se comió su plato), `nobody_free` (no queda nadie libre) o `disconnected` |
| `ingredient_escaped` | ingrediente |
| `ingredient_knocked_down` | ingrediente |
| `chef_stunned` | chef, y a quién suelta, o 0 |
| `chef_disguised` | chef, imitado |
| `chef_unmasked` | chef |
| `task_progressed` | tarea, progreso de 0 a 1 |
| `task_completed` | tarea, jugador o jugadores |
| `item_picked_up` / `item_dropped` | objeto, jugador, posición |
| `item_landed` | objeto, posición |
| `item_broken` | objeto, quién lo ha lanzado, posición |
| `player_hit` | jugador, objeto que se rompe o mancha al darle, quién lo ha lanzado |
| `hideout_moved` | si queda abierto, posición |
| `trap_sprung` | quién ha caído, o 0 si ha saltado sola, y posición |
| `trap_released` | quién ha salido, solo o con ayuda |
| `fire_stage_changed` | `out`, `burning`, `smoke` o `alarm` |
| `extinguisher_used` | posición |
| `power_changed` | si hay luz, quién la ha cambiado, posición del cuadro |
| `mission_delivered` | jugador, cuántas lleva, cuántas lleva el equipo |
| `recipe_eaten` | plato |
| `recipe_trashed` | jugador, plato |
| `exit_opened` / `exit_closed` | duración / —. Solo la puerta principal |
| `emergency_exit_opened` / `emergency_exit_closed` | lo que le queda, o 0 mientras arde el fuego / — |
| `hunger_phase_changed` | fase |
| `ingredients_revealed` | posiciones (solo en el cliente del chef) |
| `ability_activated` / `ability_ended` | jugador, habilidad |
| `smell_started` / `smell_revealed` | — / ingredientes |
| `player_joined` / `player_left` | jugador |
| `player_speaking_changed` | jugador, habla o no |
| `settings_changed` | ajuste |
| `error_reported` | clave de texto |

---

## 7. Red

### 7.1 Transporte

`NetSession` ofrece la misma interfaz sobre dos transportes:

| Transporte | Uso | Disponible en |
|---|---|---|
| `steam` | Salas y conexión de Steam mediante el MultiplayerPeer de GodotSteam | Todas las compilaciones |
| `local` | ENet en el mismo PC, sin Steam | Solo depuración y CI |

El juego no puede distinguir cuál está activo. `python tools/instances.py N` abre N instancias locales que se unen solas a la misma sala; con `--start`, además, empieza la partida. Con `--check` comprueba sin ventanas que todas llegan a la partida, y así lo hace `verify.py`, también en la CI.

El transporte `local` solo escucha en `127.0.0.1` y admite unas pocas conexiones de más, para que quien no cabe reciba el motivo.

### 7.2 Sala

- La crea el **anfitrión** y es de solo amigos o por invitación. Máximo 5 jugadores.
- Datos de la sala: identificador propio del juego, **versión de la build** y estado (en sala o en partida).
- **El código de la sala** es su identificador de Steam, de 18 cifras (`B5-D29`).
- Al pedir la entrada, el cliente envía su versión y su nombre. El anfitrión comprueba la versión, que la partida no haya empezado y que quede sitio, en ese orden, y limpia el nombre. Esa comprobación vale para los dos transportes; en Steam se mira además antes de conectar.
- **Solo se unen jugadores con la misma versión.** Si no coincide, se muestra un aviso claro (`B5-D21`).
- **Expulsar** (`B7-D19`). Solo el anfitrión y solo en la sala. Quien sale recibe el motivo y no puede volver a esa sala: el transporte dice de qué cuenta es (`SessionTransport.account_of`). En el transporte `local` no hay cuentas y sí podría volver. Si su juego no se cierra al recibirlo, el anfitrión lo desconecta tras `disconnect_timeout`.
- Mientras se use el AppID 480 (compartido por todos los desarrolladores), el identificador propio filtra las salas ajenas. Se ofrece también **copiar y pegar el código de la sala**, porque con ese AppID las invitaciones de Steam pueden abrir el programa de ejemplo de Valve si el juego no está ya en marcha.

### 7.3 Autoridad

| Aspecto | Autoridad |
|---|---|
| Fases, victoria, hambre, tareas, salida, capturas, macerado, rescate y enfriamientos | Anfitrión |
| Movimiento, cámara y postura propios | Cada cliente. El anfitrión comprueba que sea verosímil |
| Quién está cargado, macerando, escondido en un mueble o en una trampa, y dónde | Anfitrión. Cada máquina coloca el cuerpo con eso (§7.4), y su cliente deja de enviar movimiento |
| Sorteos (chef, tareas) | Anfitrión |

Nombres de los RPC (`B6-D17`):

| Prefijo | Dirección | Fiable | Ejemplo |
|---|---|---|---|
| `request_` | Cliente → anfitrión | Sí | `request_grab` |
| `notify_` | Anfitrión → uno o todos | Sí | `notify_ingredient_grabbed` |
| `sync_` | Continuo | No | `sync_movement` |

- **Los RPC solo se declaran en `network/` y `gameplay/`** (`B6-D16`). Los componentes de `core/`, `entities/`, `abilities/`, `voice/` y `ui/` se comunican por señales con los nodos de red. El sincronizador de movimiento es un componente de `network/` que se añade a la escena del jugador. El nodo de red de las habilidades cuelga de la sesión, como los demás servicios de la partida (§5.10).
- El anfitrión comprueba siempre quién envía, su rol, su estado, la distancia y el enfriamiento. Una petición no válida se ignora y se registra. **Es para que todos vean la misma partida, no contra tramposos** (`B9-D13`): no se añaden más comprobaciones contra clientes modificados, y las que hay se pueden simplificar si molestan a quien juega bien.
- El anfitrión también juega: sus peticiones siguen el mismo camino que las de un cliente.
- **Un cliente solo habla con el anfitrión** (`B5-D27`). La retransmisión de Godot entre clientes está desactivada: lo que otro deba saber lo reenvía el anfitrión.

### 7.4 Movimiento

Valores INICIALES, se miden en M0 (`B5-D18`):

| Parámetro | Valor |
|---|---|
| Física | 60 pasos por segundo, con interpolación activada |
| Envío de movimiento | 30 veces por segundo, no fiable, por un canal propio. El orden se comprueba **por jugador**, no en el canal |
| Interpolación de los demás jugadores | 100 ms de retraso. Si cambia la estimación del reloj del otro, se le muestra como mucho un 10 % más rápido o más lento hasta corregirla. Tras un corte de hasta unos 0,2 s sigue desde donde se paró y recupera el retraso igual, en 1 s como mucho (`B5-D41`). Uno más largo se ve como un salto |
| Latencia objetivo | Jugable hasta 150 ms de ida y vuelta |
| Validación | Velocidad media en 1 s de hasta `speed_tolerance` (1,25) veces la máxima permitida **en ese momento**. Si se supera, se corrige la posición |
| Margen del agarre por latencia | `grab_latency_margin` (0,5 m) más sobre `grab_range`, solo en la comprobación del anfitrión |

**La máxima permitida no es fija** (`B5-D18`). El anfitrión parte de la velocidad del personaje según su postura (y, de pie, la del chef según la fase de hambre) y añade lo que él mismo ha autorizado en ese segundo: el recorrido de la habilidad activa (Embestida, Rodar) y los empujones recibidos. Así no se corrige una jugada legal.

Lo autorizado son metros, no velocidad (`B6-D30`): solo los gasta quien pasa del límite, una sola vez, y caducan 1 s después de lo que dura la habilidad o, para quien es empujado, el derribo. Quien los pide y no embiste no corre más que el resto: en total, gana esos metros y nada más. Rodar no sabe cuántos metros serán: mientras dura, el anfitrión sube el límite a su `max_speed`, y lo quita 1 s después de que termine, también si termina antes de tiempo. Límite conocido: durante esos segundos, un cliente modificado puede ir a esa velocidad también en llano.

- **Los RPC del movimiento están en `MovementLink`**, un nodo de la sesión, y no en la escena del jugador (`B5-D31`). Así un mensaje que llega antes de cargar la partida, o después de salir, se ignora sin errores.
- **La linterna viaja con el movimiento**, encendida o apagada en cada mensaje (`B5-D35`). Si se pierde uno, el siguiente lo corrige.
- **El orden del canal no sirve aquí**: es común a todos los jugadores. Un paquete adelantado de uno descartaba los de los demás y, con 20 ms de variación, se veían parados en el 6 % de los fotogramas.
- **La hora de cada posición es la de su paso de física**, a ritmo regular (`StepClock`), y no la del momento de enviarla: si no, un fotograma irregular se ve como un acelerón. Tras una pausa, los pasos que el motor recupera seguidos conservan su separación. Nunca va por delante del reloj del sistema.
- **Una corrección no da margen nuevo:** lo recorrido en el último segundo sigue contando. Una pausa sin mensajes cuenta entera, para no castigar un corte de conexión: quien calla 10 s puede aparecer hasta 81 m más allá, pero su velocidad media no supera el límite.
- **La altura también se valida** (`B5-D34`). El anfitrión busca con su propia copia del nivel qué hay bajo los pies. También cuenta como apoyo quedar encajado entre dos cosas, como hace el motor: si al soltar el cuerpo no cae, está apoyado. Desde el último apoyo se puede subir `jump_height` por `speed_tolerance`, y después hay que caer con la gravedad del personaje. Bajo el último suelo no se puede estar. Dentro de un muro o de un mueble, tampoco: si no, parecerían un apoyo a cualquier altura.
  - **Cada mensaje de un cliente lleva también el último sitio donde estuvo apoyado**, con su hora. Un aterrizaje puede durar un solo paso de física, entre dos mensajes, o perderse por el camino. Si el anfitrión no lo conocía, lo trata como un mensaje más: lo comprueba y lo reenvía. Así solo da otro salto a quien ha visto apoyado, sin suponer nada.
  - **Nadie puede apoyarse a más de 2,2 m** del suelo del nivel (`GDD.md` §8.1): es `max_standing_height`, y no depende del tamaño de los ingredientes. La parte de arriba de un techo o de un muro no cuenta.
  - Un mensaje puede llegar 0,25 s tarde. Un silencio mayor puede ser un corte de conexión, y el jugador siguió jugando mientras tanto:
    - Si aparece apoyado, pudo encadenar saltos: vale un salto más por cada 0,38 s de silencio, siempre hasta 2,2 m.
    - Si aparece en el aire, pudo acabar de saltar: se le cree una vez, hasta verlo apoyado, y no más alto que un salto desde el último apoyo.
  - **Límites conocidos** con un cliente modificado:
    - Puede fingir saltos seguidos (`B5-D36`). Nunca pasa de un salto sobre un apoyo de verdad, y al menos cada segundo, más o menos, tiene que decir que ha tocado uno. Pero el anfitrión no comprueba que le diera tiempo a bajar y subir: si lo dice un instante antes de volver arriba, los demás apenas lo ven bajar. La peor consecuencia: sobre una caja de 0,95 m o más, su centro puede quedar por encima de `grab_max_height` y el chef no lo alcanza.
    - Puede atravesar al chef, o el chef a un ingrediente. El anfitrión no lo corrige, porque con el retraso dos cuerpos honrados también se solapan (`B5-D37`).
    - Si salta y deja de enviar, los demás lo ven parado en el aire hasta que vuelva a hablar o se le desconecte. No se distingue de un corte de verdad, y mientras tanto no se mueve.
  - **Con el chef** es la misma regla, con `step_height` en lugar de `jump_height`: no salta, pero sube escalones.
- **Chef e ingredientes no se atraviesan** (`B5-D37`). Cada máquina ve a los demás en el pasado, así que dos cuerpos pueden solaparse. No los separa el motor, que podía hundir a uno en el suelo o en un muro, sino `PlayerBase`: cada máquina aparta a su propio jugador, solo en horizontal y sin cruzar el nivel. Por eso nadie se queda de pie sobre la cabeza de otro. Cerca de otro cuerpo sólido, el anfitrión admite la velocidad máxima del juego, porque puede ser un empujón.
- **El cuerpo de un capturado lo coloca cada máquina** (`B6-D26`), con `Captivity`, un componente de `player_base`. En brazos sigue al chef que esa máquina muestra, así que no hacen falta mensajes de posición y se mueve igual de fluido que él. En su puesto está quieto, y eliminado no se ve. Su cliente no envía movimiento, y el anfitrión ignora lo que llegue. Al rescatarlo, todo lo anterior se olvida: el anfitrión lo comprueba desde el sitio donde aparece.
  - Con un muro delante, la presa se acerca al chef: si no, su cámara vería el otro lado.
- **Una corrección devuelve al último sitio donde el jugador estaba apoyado**, no al aire: si no, volvería a caer y parecería que vuela.
  - Tras ella, el anfitrión no acepta nada hasta ver al jugador apoyado. Quien ignora las correcciones no gana un salto con cada una.
  - El cliente cuenta ese sitio como su último apoyo: así, quien salta nada más volver no se corrige otra vez.
  - Los demás ven al jugador en ese sitio, obedezca o no.
- **Medirlo:** `python tools/instances.py 5 --latency 150 --jitter 20 --measure 10`. Todos recorren una ruta fija, y falla si alguien ve a otro parado más del 1 % de los fotogramas o si se corrige un movimiento válido.
- **Recorrer el nivel:** con `--tour` en lugar de `--measure`, las cinco instancias pasan por las seis zonas de la cocina, usan el timbre de prueba y cogen y lanzan uno de los objetos que lo rodean, unas en un sentido y otras en el contrario. Es una partida sin chef (`--local-no-chef`, solo en depuración): la ruta empieza en el comedor. Tarda un minuto, comprueba lo mismo y falla si a alguna le falta una zona, el timbre o el lanzamiento. Es una ruta fija de teclas (`levels/dev/tour_input.gd`): si cambia el nivel, puede quedar cortada, y se ve al lanzarla.
- **Jugar una partida entera:** `python tools/instances.py 5 --latency 150 --jitter 20 --match`. El chef captura a la patata, la zanahoria la rescata, y después caen los cuatro. Falla si falta una captura, un rescate o una eliminación, si no gana el chef, si las cinco instancias no ven lo mismo y en el mismo orden, o por lo mismo que `--measure`. Tarda menos de un minuto. El reparto se sortea, así que el chef unas veces es el anfitrión y otras un cliente. Es otra ruta fija (`levels/dev/match_route.gd`): cada personaje tiene sus pasos y solo espera a lo que avisa el anfitrión, nunca busca a nadie.
- **Hacer las tareas y escapar:** `python tools/instances.py 5 --latency 150 --jitter 20 --tasks`. Los ingredientes completan las cuatro tareas, la salida se abre y escapan los cuatro; el chef no se mueve. Falla si falta una tarea, si nadie escapa, si las cinco instancias no ven lo mismo y en el mismo orden, o por lo mismo que `--measure`. Tarda un minuto. Es otra ruta fija (`levels/dev/task_route.gd`), así que el anfitrión usa siempre el mismo sorteo de tareas (`--local-seed=N`, solo en depuración). `test_task_route.gd` avisa si está cortada o si el sorteo ya no da los mismos sitios.
- **Usar las habilidades:** `python tools/instances.py 5 --latency 150 --jitter 20 --abilities`. Es la partida de `--match`, y además el Filete embiste a la Patata, la Seta se camufla, el chef huele a los cuatro, la Patata rueda y la Zanahoria busca a quien macera. Falla por lo mismo que `--match`, si falta un uso, si la embestida no empuja a nadie o si las posiciones no llegan solo al chef. Tarda menos de un minuto. Es otra ruta fija (`levels/dev/ability_route.gd`).
- **Jugar varias partidas seguidas:** `python tools/instances.py 5 --latency 150 --jitter 20 --rounds 2`. Las cinco eligen en la sala, juegan la partida de `--match`, vuelven y juegan otra con un personaje distinto cada una. Falla por lo mismo que `--match`, en cada partida, o si alguien no recibe lo que había elegido. Tarda un minuto. En la sala decide `levels/dev/lobby_route.gd`, siempre igual.

### 7.5 Desconexiones

Se aplican las reglas de `GDD.md` §3.4. Un jugador sin respuesta durante `disconnect_timeout` (10 s) se considera desconectado. Para medirlo igual en los dos transportes, anfitrión y clientes se envían una señal de vida diez veces en ese plazo (`B5-D26`).

**Elecciones de la sala** (`B2-D29`). Cada jugador pide su ingrediente, si quiere ser chef y si está listo con `request_ingredient`, `request_chef` y `request_be_ready`. El anfitrión decide y manda a todos el estado completo con `notify_choices`, también cuando alguien entra. En partida se ignoran. `NetSession.choices.current` (`LobbyChoices`) las da en todas las máquinas.

**Reparto** (`B2-D28`). El anfitrión sortea al empezar, con lo que han elegido, y manda el personaje de cada jugador con `notify_match_started`, así que todos lo saben mientras cargan. `NetSession.character_of` lo da después.

**Final de la partida** (`B5-D38`). El anfitrión lo comprueba después de cada paso de las reglas: si no queda nadie en juego y el chef ha acabado de comer, manda un resultado por jugador con `notify_match_finished`; si falta el chef, `notify_match_aborted`. Todos pasan a la fase `finished`, donde nadie se mueve y la voz llega a todos. A los `results_duration` segundos, o cuando lo decide el anfitrión, `notify_returned` los lleva a la misma sala, que vuelve a admitir jugadores. La sesión no se cierra entre partidas, así que los contadores de las correcciones de movimiento tampoco empiezan de cero.

Los resultados son `escaped`, `survived`, `cooked` y `disconnected` para los ingredientes, y `banquet` o `hungry` para el chef.

**Inicio de la partida** (`B5-D33`). Cada jugador avisa al anfitrión con `request_loaded` cuando su partida está lista. Hasta que el anfitrión responde `notify_everybody_loaded`, puede mirar pero no moverse, y ve un aviso. Quien no avisa en `load_timeout` se desconecta y los demás empiezan. El anfitrión no tiene límite: sin él no hay partida. La partida se carga por piezas, unas pocas en cada fotograma (`GradualScene`, `B5-D43`): entre una y otra se envían las señales de vida, así que un PC lento dispone de todo ese plazo. Solo una pieza que tarde ella sola más de `disconnect_timeout` lo cortaría. Godot no dice qué escenas precarga un script, así que `SceneRouter` da la lista (`HIDDEN_IN_THE_MATCH`), con los dos scripts que más tardan. Si falta una, la partida carga igual, pero con un tirón. La pieza mayor es la quinta parte de la carga; sin la lista, casi la mitad. Los modelos de los personajes no están en ella: se cargan al abrir el juego, con sus datos.

---

## 8. Voz y audio

### 8.1 Voz

**Cambio sobre el Bloque 5** (`B5-D16`). El nodo `SteamVoice` no forma parte de GodotSteam, sino de **GodotSteamKit**, un addon aparte. Además, reproduce el sonido sin posición, y nosotros necesitamos voz 3D. Por eso se usa **la API de voz de Steam que expone GodotSteam** para capturar, comprimir y descomprimir, y la reproducción se hace en `voice/`. La decisión de fondo (voz de Steam, sin sistema de captura propio) no cambia.

Recorrido de un paquete de voz:

1. El cliente captura si el micrófono está abierto y supera el umbral, o si se mantiene pulsar para hablar.
2. Envía el audio comprimido al anfitrión por un canal **no fiable** y propio (`B5-D17`, INICIAL).
3. El anfitrión decide a quién lo reenvía:
   - De un jugador activo: a los activos en `voice_max_radius` y a los espectadores que sigan a alguno de ellos o al que habla.
   - De un espectador: **solo a otros espectadores**. El anfitrión sabe quién lo es por la eliminación o la fuga, no porque lo diga el cliente (`B5-D39`). Cada espectador le dice a quién sigue con `request_follow`, y de quien no lo es se ignora.
   - En la sala y en resultados: a todos.
4. Cada cliente descomprime y reproduce en un emisor 3D sujeto al personaje que habla. La voz de otro espectador se reproduce sin posición.

El transporte local no tiene voz de Steam. En su lugar emite un tono de prueba, para comprobar reenvío, distancias y oclusión. Cada jugador tiene el suyo y **solo suena con la tecla de hablar pulsada**, también con el micrófono abierto.

Detalles (`B5-D32`, INICIAL):

- Paquetes de 50 ms, de 1200 bytes como máximo para que la red no los divida, por el canal 2. Los numera quien habla, y uno atrasado se descarta.
- Con el micrófono abierto, se envía mientras el volumen supere `voice_threshold_db` (−45 dB) y 0,4 s más, para no cortar palabras. Con pulsar para hablar, **el micrófono permanece cerrado** hasta que se pulsa la tecla.
- Quien escucha espera 0,1 s antes de empezar a reproducir, para absorber retrasos, y descarta lo que acumule más de 0,5 s.
- El modo se elige en los ajustes o con un botón de la sala, que dice cuál está activo. **El micrófono se elige en Steam**, que es quien graba: los ajustes abren los suyos (`B7-D23`). `MicrophoneMeter` enseña el nivel sin enviar nada. Solo uno a la vez puede leer lo que graba Steam: si hay un `VoiceChat`, le pregunta a él. La sala marca en verde a quien habla.

**Filtro para imitar una voz** (`B3-D123`). Es para el chef disfrazado (§5.19): `VoiceChat` empieza con `chef_disguised` y acaba con `chef_unmasked`. Si aún no conocía una de las dos voces, ajusta el filtro en cuanto la aprende.

- `VoiceProfile` aprende cómo es una voz mientras la oye: su tono, y cuánto pesan sus graves, medios y agudos. Le bastan 4 s de voz. Cada máquina aprende las que oye y la suya, sin mensajes, y las guarda en `VoiceLink` toda la sesión, así que la charla de la sala ya sirve.
- `VoiceFilter` pone dos efectos en el bus de esa voz: uno mueve el tono y otro ajusta las tres partes. Se aplica **al oírla**, en cada máquina, y lo que viaja no cambia. Con `strength` a 0 no hace nada.
- **Límites.** El tono se acerca bien. El timbre, muy poco: al subir el tono también se desplaza. El acento y la forma de hablar no cambian.
- **Para oírlo:** `godot --path . res://levels/dev/voice_booth.tscn -- --voices=<carpeta>`. La carpeta lleva `chef.wav` y una grabación por cada voz imitada, con cualquier nombre, en WAV de 16 bits. Sin `--voices`, busca en `builds/voices/`. Con `--voice-save` las guarda ya filtradas y se cierra.

### 8.2 Atenuación y oclusión

Común a voz, pasos y efectos posicionales (`B5-D19`, INICIAL). Se calcula en el juego; la atenuación propia de Godot se desactiva.

1. Hasta el radio de claridad, volumen completo. Los pasos y efectos no tienen radio de claridad: atenúan desde 0 m.
2. Entre el radio de claridad y el máximo, el volumen baja en línea recta de 0 a −30 dB.
3. Más allá del máximo, silencio.
4. Si un muro (capa `world_walls`) corta la línea entre emisor y oyente, se usan los radios a través de paredes y un filtro paso bajo de 1500 Hz.
5. La oclusión se comprueba 10 veces por segundo y se suaviza en 0,15 s.
6. Con `AudioManager.is_deaf`, silencio, salvo los efectos a menos de 0,6 m de quien oye, o que empezaron ahí: los de su propio cuerpo (§5.15).

`Occlusion` (`core/utils/`) decide si hay muro y cuánto queda del cambio. Una puerta abierta (`Gate.is_open`) no cuenta, aunque la línea toque lo que queda de ella: la persiana de la salida no sube hasta arriba. El filtro de `AudioStreamPlayer3D` no sirve: depende de su volumen y de cerca no hace nada. Por eso cada voz con sitio tiene su propio bus, `MuffledBus`, con el filtro y con salida a `Voice`, que desaparece con ella. Los efectos con sitio son `PlacedSound`, que hace lo mismo con salida a `SFX` y solo tiene bus mientras suena, salvo los que se repiten sin parar, como los pasos, que lo conservan. Sus radios se miden por el suelo: de la diferencia de altura entre el sonido y los ojos de quien oye se descuentan 2 m, los de un cuerpo de pie (`PlacedSound.BODY_HEIGHT`). Si no, el chef no oiría nunca unos pasos agachados.

### 8.3 Buses

`Master` → `Music`, `SFX`, `Voice`, `UI`. Un control de volumen por bus. La voz tiene además volumen y silencio por jugador. Los guarda `PlayerVolumes` en `VoiceLink`: duran toda la sesión, también entre partidas, y solo los conoce quien los elige. El silencio del micrófono propio (`toggle_mute`) está en el mismo sitio, y mientras dura no se graba ni se envía nada.

### 8.4 Música y sonidos sin sitio

- `AudioManager` tiene las tres capas de `GDD.md` §11.1 en un solo `AudioStreamSynchronized`, así que nunca se desfasan. `tension` y `hunger`, de 0 a 1, dicen cuánto suena cada una, y tardan 1 s en entrar o en irse del todo.
- `MatchMusic`, en la escena de partida, calcula la tensión en cada fotograma con el cuerpo cuyos oídos tiene el jugador: el suyo o el de quien sigue. Si es el del chef, es 0.
- Los sonidos sin sitio (la alarma, los avisos) se piden con `AudioManager.play`.
- `MusicSketch` monta las tres capas: la base es la pieza que eligió el autor, y la tensión y el hambre son provisionales, hechas por código con su tempo. Duran 8 pulsaciones y caben un número entero de veces en la pieza (376), así que siguen juntas al repetirse.
- `SoundLibrary` (`data/sounds/`) da cada sonido por su nombre. Los que callan a propósito están en su lista `silent`, y entonces `find` devuelve `null` y no suena nada. Para darles sonido basta con pasarlos a `streams` en `sounds.tres`. Los hechos con código salen de `art_source/audio/make_sounds.py`.
- **Pasos** (`Footsteps`): cada máquina los deduce de cómo se mueve cada cuerpo, sin mensajes de red. Hay uno cada 1,6 m, o cada 0,9 m agachado, solo si el suelo lo sostiene: en el aire, espera a caer. Quien salta nada más caer toca el suelo un instante que la red puede no enseñar, así que subir después de haber bajado también cuenta como caer. Pararse no borra lo ya andado hasta pasados 0,7 s, y un paso solo es agachado si se ha andado entero así; si no, suena como se ha andado la mayor parte: ni soltar la tecla cada poco, ni alternar la postura, ni frenar un instante sirven para no hacer ruido. Salen de 0,5 m de altura, para que un bordillo no los apague. No los hay en brazos, macerando ni rodando. **Saltos y caídas** (`Leaps`) se deducen igual.
- **Lo que pasa en la partida** (`MatchSounds`, en la escena de partida) suena con los eventos del bus: no viaja ningún mensaje para esto. Cada tarea (`TaskObject`) hace sus propios sonidos.
- **Saltar y caer** solo suena en los ingredientes: el chef no salta y sube los escalones solo. Hay salto cuando el cuerpo se separa 0,25 m del suelo, y la caída solo es discreta si ha estado agachado todo el vuelo. Los cuatro comparten los sonidos: para tener uno por ingrediente (`GDD.md` §11.2) hará falta un nombre por cada uno en `SoundLibrary`.
- **Botones:** `AudioManager` hace sonar todos los que entran en el árbol. Los que vuelven atrás o dicen que no están en el grupo `cancel_buttons`.

---

## 9. Sistemas transversales

### 9.1 Ajustes

- Un único archivo, `user://settings.cfg`, con un número de versión del formato.
- Si falta, está dañado o es de una versión desconocida, se usan los valores por defecto y se conserva una copia del archivo anterior.
- `UserSettings` (`core/utils/`) los tiene todos: cada variable suya es un ajuste, con su valor por defecto y sus límites. Un valor fuera de ellos vuelve al de por defecto sin tocar los demás. El campo de visión por defecto es el de `data/`: el ajuste solo lo sustituye si el jugador elige otro.
- Se cambian con `GameConfig.change_setting`, que los aplica al momento (`SettingsEffects`) y los guarda un segundo después, o al cerrar. Los que no necesitan aplicarse, como la sensibilidad, los lee quien los usa.
- Las pruebas, las capturas y las instancias locales (`--no-steam` o sin ventana) usan siempre los valores por defecto, no escriben el archivo y dejan la ventana como la pidió la herramienta. Sin un límite de FPS elegido, queda el de la línea de comandos: `tools/instances.py` pone uno.
- Se empieza a pantalla completa. La resolución solo cuenta en modo ventana: en los otros es la de la pantalla (`B7-D22`).
- `SettingsScreen` (`ui/settings/`) crea sus filas (`SettingRow`) a partir de esos mismos datos: una casilla, un control deslizante o una lista. Se abre desde el menú principal y desde el de la partida.
- Se guardan solo ajustes. No hay partidas guardadas, estadísticas ni Steam Cloud en el MVP.

### 9.2 Acciones y teclas por defecto (`B7-D10`)

| Acción | Tecla | Quién |
|---|---|---|
| `move_forward`, `move_back`, `move_left`, `move_right` | W, S, A, D | Ambos |
| `jump` | Espacio | Ingrediente |
| `sprint` | Mayús izq. | Ingrediente |
| `crouch` | Ctrl izq. | Ambos |
| `interact` | E | Ingrediente |
| `grab` | E | Chef (agarrar, colocar en el puesto y, sin nadie a tiro, coger el objeto apuntado) |
| `use_item` | Clic izq. | Ambos |
| `throw_item` | Clic der. | Ambos |
| `drop_item` | G | Ambos |
| `slot_1` … `slot_5` | 1 a 5 | Ambos: 1 y 2 el ingrediente, y 1 a 3 el chef. 4 y 5, solo el chef con el Cruasán de pinche (`GDD.md` §6.6) |
| `slot_next` / `slot_prev` | Rueda | Ambos |
| `ability` | Q | Ingrediente. La Seta la mantiene para disfrazarse, y un toque abre su rueda (`GDD.md` §4.3) |
| `smell` | Q | Chef |
| `chef_disguise` | R | Chef. Abre la rueda del Disfraz (`GDD.md` §5.6). Disfrazado usa además las teclas del ingrediente: saltar, correr, linterna y habilidad |
| `flashlight` | F | Ingrediente |
| `push_to_talk` | V | Ambos |
| `toggle_mute` | M | Ambos |
| `close_card` | Intro | Ambos |
| `menu` | Esc | Ambos |
| `spectate_next` / `spectate_previous` | Clic izq. / clic der. | Espectador |

Un jugador nunca tiene dos roles a la vez, así que **`grab` e `interact` comparten la E sin chocar**. El detector de conflictos solo avisa si dos acciones **del mismo rol** comparten tecla. Todas son remapeables salvo `menu`.

- `KeyBindings` (`core/utils/`) sabe quién usa cada acción, qué teclas valen y cuáles chocan. Las teclas por defecto están en los ajustes del proyecto; en los del jugador solo se guardan las cambiadas (`keys`), así que una versión nueva puede traer otras.
- Valen las teclas físicas de la lista de `KeyNames`, iguales en cualquier teclado, y los cinco botones del ratón. No valen Esc, la tecla de Windows, Impr Pant, ni las de volumen y multimedia. La rueda vale solo para las acciones que no se mantienen (`KeyBindings.HELD` son las demás).
- Los choques se avisan en las dos acciones, pero no se impiden (`B7-D24`).
- **Todo texto que nombre una tecla la pide a `KeyBindings.name_of`**, que la da en el idioma del jugador y con lo que lleva escrito en su teclado. Las que solo ponen un acento se nombran por la de al lado («Junto a Ñ»), porque el motor no dice cuál es.
- `crouch` se mantiene o se alterna, según el ajuste `is_crouch_toggled`. Alternado, abrir el menú no levanta al personaje.

### 9.3 Localización

- `data/localization/translations.csv`, con las columnas `keys`, `en`, `es`. Inglés como idioma base.
- Claves en mayúsculas y por ámbito: `UI_LOBBY_READY`, `INTERACT_FUSE_PANEL`.
- Idioma inicial: español si Steam o el sistema están en español; si no, inglés.
- `GameConfig` carga las traducciones al arrancar. No van en los ajustes del proyecto: se generan al importar, y un clon limpio empezaría con errores.

### 9.4 Interfaz

- Nodos Control con **un único Theme** (`ui/theme/`). Diseño sobre 1920 × 1080, escalado a otras resoluciones. En otros formatos la interfaz no debe romperse, aunque no se optimiza.
- **Las escenas no llevan colores, fuentes ni tamaños propios**, solo separaciones: eligen un estilo del Theme con `theme_type_variation` (`GameTitle`, `ScreenTitle`, `SectionTitle`, `SmallText`, `NoteText`; `GoodText`, `WarningText`; `HudText`, `HudGood`, `HudWarning`; `QuietButton`, `ChoiceButton`).
- El Theme no nombra la fuente: se genera al importar, como los textos, y un clon limpio empezaría con errores. La pone `GameConfig` al arrancar; en el editor se ve la del motor.
- `MenuBackground` es el fondo de los menús y de la sala.
- `ChoiceWheel` es la rueda para elegir con el ratón. Mientras está abierta, `PlayerInput.is_choosing` le quita al personaje las teclas de las manos, hasta que se sueltan.
- `CreditsScreen` lee `CREDITS.md`, así que siempre dicen lo mismo. Ese archivo y los textos de las licencias no son recursos: se exportan porque están en el `include_filter` de `export_presets.cfg`.
- La interfaz lee el estado y escucha el EventBus. **No contiene reglas ni emite RPC**: llama a `NetSession` y emite señales.

### 9.5 Registro

Registro de errores de Godot activado en `user://logs/`. Los avisos del juego llevan delante el sistema entre corchetes, por ejemplo `[net]`. Las peticiones que rechaza el anfitrión se registran siempre (§7.3); las correcciones de movimiento, solo en depuración.

---

## 10. Colisiones

| N.º | Capa | Contenido | Choca con |
|---|---|---|---|
| 1 | `world_walls` | Muros, suelos, techos y puertas cerradas, menos la trampilla de rejas del montacargas (§5.6) | 3, 4 |
| 2 | `world_props` | Muebles, cajas, encimeras | 3, 4 |
| 3 | `ingredients` | Cuerpos de los ingredientes | 1, 2, 4 (§7.4) |
| 4 | `chef` | Cuerpo del chef | 1, 2, 3 (§7.4) |
| 5 | `interactables` | Volúmenes de interacción | Nada. La consulta el rayo de interacción |
| 6 | `triggers` | Salida, zonas y montacargas | Nada. Detectan 3 y 4 |

- El chef disfrazado está en la capa 3 y pasa por las puertas abiertas, como los ingredientes (§5.19).
- Los ingredientes no chocan entre sí. Un ingrediente cargado, macerando o escondido en un mueble no choca con nada.
- Las puertas y los cajones abiertos (§5.13) están en la capa 2, y los ingredientes los tienen como excepción: solo paran al chef.
- **Muro frente a mueble es una distinción de juego**, no estética: los muros bloquean el agarre, el olfato y la voz; los muebles, no. Cada pieza del nivel va en su capa correcta.
- Los interactuables que también son objetos sólidos tienen, además, un cuerpo en la capa 2.
- El código usa siempre el nombre de la capa, nunca el número.

---

## 11. Render y rendimiento

### 11.1 Objetivos

| Medida | Límite | Estado |
|---|---|---|
| PC de referencia | Clase RTX 3060 (12 GB), 6-8 núcleos, 16 GB de RAM | CERRADA |
| FPS a 1080p, calidad Alta | 120 (8,33 ms por fotograma) | CERRADA |
| Límite al medir en el PC del autor, más potente | 5 ms por fotograma, como margen inicial frente a la RTX 3060 | INICIAL (`B5-D23`) |
| Suelo en hardware débil (clase GTX 1650, 1080p, calidad Baja) | 60 FPS | INICIAL (`B5-D20`) |
| RAM / VRAM en partida | 2 GB / 2 GB | INICIAL |
| Tamaño de instalación | 1 GB | INICIAL |

El autor no tiene por qué disponer de un PC de clase GTX 1650. El suelo es orientativo y se comprueba con algún amigo durante los playtests.

### 11.2 Técnica

- **Contorno:** malla invertida en el material del personaje, sin postproceso. Es la primera opción de M0; si no cumple aspecto o rendimiento, se prueba con postproceso (`B4-D14`). El grosor es constante en pantalla cerca de la cámara y tiene un máximo en metros lejos, para que un personaje distante no sea una mancha negra (`B4-D24`). Los shaders están en `assets/shaders/`: `character_toon` y, en su siguiente pasada, `character_outline`.
- **Luz** (`B4-D41`): precalculada con `LightmapGI` en toda la cocina. **Después de cambiar el nivel o sus lámparas hay que ejecutar `python tools/bake_light.py`**: abre el editor, la calcula en menos de un minuto y lo cierra. `LevelLight` guarda una huella del nivel, y una prueba falla si ya no coincide. Si el editor no llega a calcularla, la herramienta falla y no guarda nada.
- **Quién no la lleva precalculada:** los personajes, los fusibles y los objetos que la Seta puede imitar. Los iluminan las lámparas en tiempo real y las sondas de luz. Un objeto y su disfraz son la misma escena de `levels/kitchen/objects/`: si uno llevara la luz calculada y el otro no, se distinguirían.
- **El almacén** es la única zona oscura, salvo en un corte de luz (§5.16). Lo que queda sin linterna son sus cinco luces `Glow`, muy débiles, para que se adivinen las siluetas cercanas (#108). Una lámpara sin sombras atraviesa los muros, así que las que alcanzan el almacén llevan sombra.
- **Sombras:** dinámicas solo para la linterna, para las lámparas que alcanzan el almacén y para la luna, que alumbra el callejón. Los personajes llevan una sombra redonda, `RoundShadow`, que cae sobre lo que tienen bajo los pies.
- **Calidades:**

| | Baja | Media | Alta |
|---|---|---|---|
| Escala de resolución | 75 % | 100 % | 100 % |
| Antialias | No | MSAA 2× | MSAA 4× |
| Sombra de la linterna | No | Sí | Sí, alta resolución |

El contorno se mantiene en las tres: es la identidad visual. Cada una es un recurso de `data/graphics/`, y `GameConfig.use_quality()` la aplica. Se empieza en Alta.

### 11.3 Medición

Escena fija `levels/dev/perf_reference.tscn`: la cocina completa, 5 personajes animados y una linterna encendida. Se mide al cerrar cada hito, con build exportada, 60 s de recorrido automático y tras cargar. Se anotan la media, el 1 % de fotogramas más lentos, RAM y VRAM. En el PC del autor el límite es de 5 ms por fotograma (`B5-D23`). Si no cumple, el hito no se cierra. La cámara da vueltas a la cocina detrás de los personajes, por la misma ruta que `tour_input.gd`. Los personajes son los del juego.

`python tools/measure.py --exe <juego exportado>` hace la medición y la compara con los límites. Sin `--exe` usa el proyecto sin exportar. **Hay que medir con el PC libre:** otro proceso pesado a la vez casi dobla el resultado.

| Fecha | Escena | PC | Media | 1 % más lento | RAM | VRAM |
|---|---|---|---|---|---|---|
| 2026-12-22 | Sala de prueba de M0, 1080p, Alta, exportado | Autor (RX 9060 XT) | 1,01 ms | 1,39 ms | 398 MiB | 349 MiB |
| 2026-12-23 | Cocina en gris de M1 (v0.2.0), 1080p, Alta, exportado | Autor (RX 9060 XT) | 1,89 ms | 2,54 ms | 547 MiB | 422 MiB |
| 2026-12-24 | La misma, en M2 (v0.3.0, `69e5c86`) | Autor (RX 9060 XT) | 1,89 ms | 2,49 ms | 449 MiB | 422 MiB |
| 2026-12-24 | La misma, en M3 (v0.4.0, `6d42a1d`) | Autor (RX 9060 XT) | 1,90 ms | 2,47 ms | 523 MiB | 422 MiB |
| 2026-12-25 | La misma, en M4 (v0.5.0, `d651a9c`) | Autor (RX 9060 XT) | 1,93 ms | 2,57 ms | 545 MiB | 402 MiB |
| 2026-12-25 | La misma, en M5 (v0.6.0, `6ef3e3a`) | Autor (RX 9060 XT) | 1,94 ms | 2,52 ms | 728 MiB | 402 MiB |
| 2026-12-28 | Cocina con todos sus muebles y su luz, y los cinco modelos, en M6 (`8e5eeb8`) | Autor (RX 9060 XT) | 1,94 ms | 2,74 ms | 829 MiB | 337 MiB |
| 2026-12-31 | La misma, en «Contenido» (`83058ce`) | Autor (RX 9060 XT) | 1,80 ms | 2,48 ms | 1.021 MiB | 330 MiB |

Las de M4 y M5 se hicieron con otras cuatro ventanas del juego abiertas, no con el PC libre: son una cota, y sin ellas no deberían salir peor. La RAM es el máximo de toda la medición: los 728 MiB de M5 fueron un pico que no se repitió, y en pasadas de 15 s las dos versiones se quedaron en 462-464 MiB.

El juego exportado ocupa 123 MiB. En la sala de M0 el contorno costaba 0,1 ms o menos, parecido a la variación entre mediciones. Las mediciones hasta M5 son con las cajas de color y la luz provisional, en tiempo real. La escena no incluye la red, y tampoco el fuego, el humo ni el corte de luz.

---

## 12. Hito M0: comprobaciones

| # | Comprobación | Éxito |
|---|---|---|
| 1 | Godot 4.7.2 con GodotSteam 4.24, o 4.23.2 si falla | Steam se inicia sin errores, y el proyecto también abre sin Steam |
| 2 | Sala privada y unión de otro jugador | Dos cuentas de Steam en dos PC, en la misma sala |
| 3 | Dos jugadores moviéndose en red | Movimiento fluido en ambos con los valores de §7.4 |
| 4 | Voz posicional | Se oye según los radios del Anexo A y se apaga al alejarse |
| 5 | 5 personajes de 20.000 triángulos con contorno | 8,33 ms o menos en el PC de referencia, o 5 ms o menos en el del autor |
| 6 | RAM, VRAM y tamaño exportado | Dentro de §11.1 |

Además, al terminar M0 deben funcionar: transporte local con 5 instancias, CI completa y la confirmación (o el cambio) de Jolt, gdUnit4 y gdtoolkit. Los resultados se anotan en `DECISIONS.md`.

**La comprobación 2 necesita a otra persona**, o una segunda cuenta de Steam en otro PC: el agente no puede hacerla solo.

---

## 13. Compilación y publicación

- Exportación para Windows de 64 bits, con versión SemVer 0.x por hito y etiqueta en git.
- `python tools/export.py` exporta, comprueba que no haya nada cifrado y que el tamaño cumpla §11.1, y abre el juego para ver que arranca sin errores. Solo entonces sustituye a la exportación anterior: si algo falla, la anterior no cambia. La versión sale de `config/version`, en `project.godot`. Necesita las plantillas de exportación de esa versión de Godot. No se ejecuta en la CI.
- El `.exe` de las versiones de prueba es la plantilla oficial de Godot **sin modificar** (`application/modify_resources=false`), así que es el mismo archivo mientras no cambie la versión de Godot, y el juego va en el `.pck`. Smart App Control bloquea en Windows lo que no está firmado ni conoce, y un `.exe` con el nombre y la versión dentro es nuevo cada vez. Es la causa probable de los bloqueos, no una comprobada, y pueden repetirse. A cambio, sus propiedades no llevan el nombre del juego. Antes de M9 se decide cómo son el `.exe` de la tienda y su firma.
- Un juego exportado no acepta una escena por la línea de comandos: abre siempre el menú. Con `-- --measure=<segundos>` pasa a la sala de rendimiento (`B5-D28`).
- Hasta M9 se usa el **AppID 480**. El archivo `steam_appid.txt` acompaña solo a las compilaciones de desarrollo y playtest, nunca a la de la tienda.
- La subida a Steam es manual.
- **No se aplica el envoltorio DRM de Steam** a la build (`B4-D22`). Es opcional, y las licencias CC-BY prohíben añadir medidas técnicas que restrinjan la obra. Por el mismo motivo **no se cifra el archivo `.pck`** al exportar. El juego sigue necesitando Steam para las salas y la voz.
- En M9 se rellena la encuesta de contenido de Steam, que pide declarar el contenido hecho con IA generativa que llega al jugador (`B4-D20`).
