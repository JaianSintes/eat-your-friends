# DECISIONS — Eat your friends!

Registro único de decisiones. Los demás documentos citan estos IDs.

## Cómo se usa

| Estado | Significado | Qué hace el agente |
|---|---|---|
| **CERRADA** | Decidida | La cumple. Para cambiarla, issue `decision-change` |
| **INICIAL** | Punto de partida aceptado | La implementa. Los valores de balance se ajustan tras un playtest |
| **A CONFIRMAR** | Escrita, pendiente de validar | La implementa de forma fácil de cambiar. Con «(M0)», la valida el prototipo |
| **ABIERTA** | Sin decidir | No la implementa. Pregunta |

- **Decide:** «Autor» si la tomó o aprobó él; «Asistente» si se cerró en preproducción con su permiso para decidir los detalles. Estas últimas son las primeras que conviene cuestionar si algo no encaja.
- Los ID no se reutilizan. Una decisión nueva sigue la numeración de su bloque.
- En una decisión CERRADA sobre una mecánica, los **números** siguen siendo ajustables en `data/` tras un playtest. Lo cerrado es la regla.
- Al cambiar una decisión se actualiza su fila y se añade una línea al historial del final.
- **[C]** en una fila: es del hito «Contenido» (`CONTENIDO.md`) y **todavía no está en el juego**. La issue que la hace quita la marca.

## Pendientes

### Del autor

| ID | Qué falta | Antes de |
|---|---|---|
| — | Cuenta de Steamworks y App ID propio | M9 |

### Del prototipo técnico (M0)

Resultados de las comprobaciones de `TECH_SPEC.md` §12. **M0 a M3 están cerrados** desde el 2026-12-24 (#111), y **M4 y M5** desde el 2026-12-26 (#173). Los detalles que faltan siguen en la #3 y no detienen el trabajo.

| ID | Qué se comprueba |
|---|---|
| B5-D04 | GodotSteam 4.24 con Godot 4.7.2. Si falla, 4.23.2, sin preguntar. La 4.24 carga en Windows y en la CI (#15). Steam se inicia en el PC del autor, y el juego también abre sin Steam (#17) |
| B4-D14 | Técnica del contorno. La malla invertida cumple en rendimiento (#20), y el aspecto le parece bien al autor (#3) |
| B5-D05, B5-D08 | Forward+ a 120 FPS. Si no cumple, `decision-change`. En la sala de prueba cumple: 1,01 ms (#21). En la cocina en gris, 1,89 ms en M1 y M2, 1,90 ms en M3, 1,93 ms en M4 y 1,94 ms en M5 (#48, #110, #167) |
| B5-D10, B5-D23 | Presupuesto de memoria y límite de 5 ms en el PC del autor. En la sala de prueba cumple: 398 MiB de RAM, 349 MiB de VRAM y 108 MiB instalado (#21). En la cocina en gris, también: 547, 422 y 108 MiB en M1 (#48), 523, 422 y 109 MiB en M3 (#110), y 728 (un pico que no se repitió), 402 y 110 MiB en M5 (#130) |
| B5-D29 | Sala de Steam. Con una cuenta se crea con sus datos (#17). Entran otras cuentas desde otros PC, con el código y con una invitación (#3) |
| B5-D18 | Sincronización del movimiento. Con 5 instancias y 150 ms de latencia, ningún fotograma se quedó sin datos y no hubo correcciones (#18). El autor ve fluido al otro jugador por Steam (#3) |
| B5-D16, B5-D17 | Voz. Sigue los radios del Anexo A: a 3 m suena entera, a 10 m a −15 dB y a más de 15 m no llega. Cuesta unos 50 µs por paquete de 50 ms (#19). Por Steam, con micrófonos reales, al autor le parece bien (#3) |


## Bloque 1 · Concepto y pilares

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B1-D01 | Nombre | Eat your friends! | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D02 | Género | Party game multijugador asimétrico, «friendslop» | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D03 | Tono | Comedia y caos total; el terror es solo estética | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D04 | Premisa | Cocina de restaurante cerrado, de noche; chef contra ingredientes | CERRADA | GDD §1.2 | Autor | 2026-12-18 |
| B1-D05 | Rol de chef | Lo es desde el inicio; nadie se transforma | CERRADA | GDD §1.2 | Autor | 2026-12-18 |
| B1-D06 | Contexto social | Remoto, cada jugador en su casa | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D07 | Voz integrada | Propia del juego, desde la primera versión jugable | CERRADA | GDD §9 | Autor | 2026-12-18 |
| B1-D08 | Tienda | Steam | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D09 | Público | Un único perfil: amigos casuales y creadores de contenido | CERRADA | GDD §1 | Autor | 2026-12-18 |
| B1-D10 | Posicionamiento | Sin definirse contra competidores | CERRADA | GDD §1.3 | Autor | 2026-12-18 |
| B1-D11 | Pilares | Caos, voz, terror de mentira, cero curva, comer y ser comido | CERRADA | GDD §1.3 | Autor | 2026-12-18 |
| B1-D12 | Explicar el juego | Tarjeta de rol durante la carga y pantalla «Cómo se juega»; sin tutorial | INICIAL | GDD §8.3 | Asistente | 2026-12-22 |

## Bloque 2 · Alcance

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B2-D01 | Composición | 1 chef y 3 o 4 ingredientes | CERRADA | GDD §2.2 | Autor | 2026-12-18 |
| B2-D02 | Bots e IA | No hay, y no se aplazan: se descartan. **Única excepción:** el veterano se esconde cuando ve al chef (#291). Es decorativo, y sigue sin haber detección ni persecución en ningún otro sistema (#250) | CERRADA | GDD §2.1 y §7.9 | Autor | 2026-12-18 |
| B2-D03 | Mínimo | 4 jugadores | CERRADA | GDD §2.2 | Autor | 2026-12-18 |
| B2-D04 | Asignación del chef | Por preferencia; azar entre interesados o entre todos | CERRADA | GDD §2.2 | Autor | 2026-12-18 |
| B2-D05 | Mapa | Uno: cocina, interior y exterior | CERRADA | GDD §8.1 | Autor | 2026-12-18 |
| B2-D06 | Rutas de escape | Tres: puerta principal, salida de emergencia y trampilla | CERRADA | GDD §7.3 | Autor | 2026-12-18 |
| B2-D07 | Victoria | Individual y no excluyente; chef, por eliminar a quienes no escaparon | CERRADA | GDD §3.3 | Autor | 2026-12-18 |
| B2-D08 | Traición | Emergente, sin botón de sabotaje | CERRADA | GDD §1.3 | Autor | 2026-12-18 |
| B2-D09 | Captura | Una fase de macerado con rescate; excepción del Filete | CERRADA | GDD §6 | Autor | 2026-12-18 |
| B2-D10 | Escalada | Hambre por fases acumulativas | CERRADA | GDD §5.4 | Autor | 2026-12-18 |
| B2-D11 | Duración | 15 a 20 minutos | CERRADA | GDD §1.1 | Autor | 2026-12-18 |
| B2-D12 | Salas | Solo privadas en el MVP | CERRADA | GDD §2.1 | Autor | 2026-12-18 |
| B2-D13 | Plataforma | Steam con voz integrada | CERRADA | GDD §1.1 | Autor | 2026-12-18 |
| B2-D14 | Roster | Seta, Patata, Zanahoria y Filete | CERRADA | GDD §4 | Autor | 2026-12-18 |
| B2-D15 | Cosméticos | Después del MVP | CERRADA | GDD §2.1 | Autor | 2026-12-18 |
| B2-D16 | Zonas | Cocina, almacén, cámara frigorífica, comedor, oficina y zona de carga | INICIAL | GDD §8.1 | Asistente | 2026-12-18 |
| B2-D17 | Elección de ingrediente | Libre y sin repetir | CERRADA | GDD §2.2 | Autor | 2026-12-18 |
| B2-D18 | Salida | 30 s, aviso global y cierre definitivo | CERRADA | GDD §7.3 | Autor | 2026-12-18 |
| B2-D19 | Desconexión | Ingrediente: eliminado. Chef o anfitrión: fin de la partida | CERRADA | GDD §3.4 | Autor | 2026-12-18 |
| B2-D20 | Red | Anfitrión autoritativo con salas de Steam | CERRADA | TECH_SPEC §7 | Autor | 2026-12-18 |
| B2-D21 | Roadmap | M0 a M9 en orden, sin fechas, con el hito «Contenido» entre M7 y M8 (`B2-D30`) | CERRADA | GDD §2.3 | Autor | 2026-12-19 |
| B2-D22 | Sala y voz en M0 | M0 deja una sala mínima y voz básica; M5 las completa. Playtests desde M2 | INICIAL | GDD §2.3 | Asistente | 2026-12-22 |
| B2-D23 | Dimensiones y requisitos del mapa | Interior de 45 × 30 m y callejón de 45 × 12 m; lista de requisitos del nivel | INICIAL | GDD §8.1 | Asistente | 2026-12-22 |
| B2-D24 | Ingrediente del chef sorteado | Todos eligen en la sala; el chef libera el suyo para quien no tenga | INICIAL | GDD §2.2 | Asistente | 2026-12-22 |
| B2-D25 | Avance entre hitos | Si solo faltan comprobaciones del autor, se puede empezar el hito siguiente, nunca dos. **Excepción del autor solo para M3** (#78): empieza sin cerrar M1 ni M2. **Otra solo para cerrar M0 a M3** (#111): con detalles pendientes en la #3. **Y otra solo para el modelo de la Patata** (#153): entró antes de M6. **M4 y M5 los cerró el autor también con detalles pendientes en la #3** (#173) | CERRADA | GDD §2.3 | Autor | 2026-12-22 |
| B2-D26 | Planta de la cocina | El chef aparece en el extremo este del callejón y los ingredientes en el comedor. Tabiques sueltos cortan las líneas de visión. La cocina principal tiene un anexo que da al callejón | INICIAL | GDD §8.1 | Asistente | 2026-12-23 |
| B2-D27 | Contenido de la cocina en gris | Cinco huecos para ingredientes, todos entre dos zonas. Tres rampas: dos en el muelle del callejón y una en la tarima del comedor. Hay un interruptor cerca de cada esquina del mapa. Tarima, muelle y rampas son suelo, así que cuentan como muro | INICIAL | GDD §8.1 | Asistente | 2026-12-23 |
| B2-D28 | Reparto | El anfitrión sortea al empezar el chef y los ingredientes de quien no ha elegido. Quien juega solo en depuración es un ingrediente | INICIAL | GDD §2.2, TECH_SPEC §7.5 | Asistente | 2026-12-23 |
| B2-D29 | Detalles de la sala | El anfitrión siempre cuenta como listo, porque es quien empieza. Estar listo no impide cambiar de ingrediente ni de idea sobre ser chef. Tras una partida hay que volver a decir que se está listo, y lo demás se conserva. En depuración, con menos de 4 jugadores no hace falta que nadie esté listo | INICIAL | GDD §2.2, §8.4 | Asistente | 2026-12-24 |
| B2-D30 | Hito «Contenido» | Va entre M7 y M8 sin renumerar los demás, se etiqueta `v0.8.5` y sigue el orden de `CONTENIDO.md` §0.3. Se cierra cuando se cumplen los criterios de su §15 y el autor lo ha jugado | INICIAL | CONTENIDO §0.3 | Asistente | 2026-12-30 |

## Bloque 3 · Mecánicas

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B3-D01 | Cámara | 3D en primera persona en ambos roles | CERRADA | GDD §1.1 | Autor | 2026-12-18 |
| B3-D02 | Voz de proximidad | Universal, chef incluido. Con la alarma de incendios, el chef no oye a los ingredientes | CERRADA | GDD §9 y §7.7 | Autor | 2026-12-18 |
| B3-D03 | Micrófono | Abierto o pulsar para hablar | CERRADA | GDD §9 | Autor | 2026-12-18 |
| B3-D04 | Inicio | Ingredientes juntos, chef lejos, sin periodo de gracia | CERRADA | GDD §3.1 | Autor | 2026-12-18 |
| B3-D05 | Límite de tiempo | No hay | CERRADA | GDD §3.3 | Autor | 2026-12-18 |
| B3-D06 | Quien escapa | Pasa a espectador, sin voz para los activos | CERRADA | GDD §8.5 | Autor | 2026-12-18 |
| B3-D07 | Último superviviente | Revelado cada 10 s; gana a los 90 s; si lo capturan, eliminado al instante. Con la alarma de incendios no se le revela | CERRADA | GDD §3.3 | Autor | 2026-12-18 |
| B3-D08 | Chef con escapes | Puede ganar aunque escapen casi todos | CERRADA | GDD §3.3 | Autor | 2026-12-18 |
| B3-D09 | Movimiento del ingrediente | 4,0 / 6,5 / 2,0 m/s y 4 s de resistencia | INICIAL | GDD §4.1, An. A | Autor | 2026-12-18 |
| B3-D10 | Salto | Normal, 1,3 m; sin vault | CERRADA | GDD §4.1, An. A | Autor | 2026-12-18 |
| B3-D11 | Linterna | Útil solo en el almacén; batería infinita. También durante un corte de luz | CERRADA | GDD §4.2 y §7.8 | Autor | 2026-12-18 |
| B3-D12 | Chef: tamaño y velocidad | Notablemente mayor; 6,5 m/s constantes; no pierde velocidad cargando. El Chili le sube un 15 %. Con el Disfraz tiene el tamaño de un ingrediente | CERRADA | GDD §5.1, §5.6 y §6.6 | Autor | 2026-12-18 |
| B3-D13 | Agarre | Instantáneo, 1,8 m y ±45°. Fallar no tiene espera, animación, sonido ni mensaje | CERRADA | GDD §5.2, CONTENIDO §5.1 | Autor | 2026-12-18 |
| B3-D14 | Olfato | 2 s quieto, 10 m, 30 s de enfriamiento. Muestra el rastro de los últimos 15 s, difuminado y curvo, y no dónde están (#152). Con sonido que se oye hasta el radio que revela en cada fase. Con la alarma de incendios solo sale «Huele a quemado», sin rastro y sin gastar la espera. La Sopa de nariz fina añade siluetas, también tras muros | CERRADA | GDD §5.3 y §7.7, CONTENIDO §10.2 | Autor | 2026-12-18 |
| B3-D15 | Radios de voz y pasos | Voz 5/15 m y 2/6 m con paredes; pasos 2/6/12 m | INICIAL | GDD §9 | Autor | 2026-12-18 |
| B3-D16 | Sistema de tareas | 4: 2 individuales y 2 cooperativas de 2 personas; ubicación variable | CERRADA | GDD §7.1 | Autor | 2026-12-18 |
| B3-D17 | Las cuatro tareas | Fusible, reja, montacargas y dos interruptores | CERRADA | GDD §7.2 | Autor | 2026-12-18 |
| B3-D18 | Macerado | 90 s que empiezan al terminar de aliñar, con rescate manteniendo pulsado. Al acabar, el plato espera listo, y se elimina cuando el chef se lo come | CERRADA | GDD §6.1, CONTENIDO §5.2 y §5.3 | Autor | 2026-12-18 |
| B3-D19 | Estación | Una zona con un puesto independiente por ingrediente | CERRADA | GDD §6.3 | Autor | 2026-12-18 |
| B3-D20 | Excepción del Filete | Se elimina a la 3.ª captura; los demás, a la 2.ª. El conservante da una captura más (`B3-D97`) | CERRADA | GDD §6.2 | Autor | 2026-12-18 |
| B3-D21 | Hambre | Fases a los 0, 6 y 12 min | CERRADA | GDD §5.4 | Autor | 2026-12-18 |
| B3-D22 | Balance por jugadores | Igual con 3 que con 4 ingredientes en el MVP | CERRADA | GDD §2.2 | Autor | 2026-12-18 |
| B3-D23 | Habilidades | Camuflaje, Rodar, Visión y Embestida; activas, no estadísticas | CERRADA | GDD §4.3 | Autor | 2026-12-18 |
| B3-D24 | Nadie libre | Si no queda ningún ingrediente libre, los capturados quedan eliminados al instante | CERRADA | GDD §3.3 | Autor | 2026-12-22 |
| B3-D25 | Tras cerrarse la salida | Con 2 o más en juego, el chef recibe sus posiciones cada 10 s. Se revisará en los playtests | INICIAL | GDD §3.3 | Autor | 2026-12-22 |
| B3-D26 | Olfato y Camuflaje | El Olfato revela a la Seta camuflada, y el chef puede agarrarla | CERRADA | GDD §4.3 | Autor | 2026-12-22 |
| B3-D27 | Salto del chef | No salta; sube escalones de 0,4 m. Disfrazado de ingrediente, sí salta | CERRADA | GDD §5.1 y §5.6 | Autor | 2026-12-22 |
| B3-D28 | «Cono de visión» del chef | Es su campo de visión (120°), no un detector. Los 20 m son un límite del nivel | INICIAL | GDD §5.1 | Asistente | 2026-12-22 |
| B3-D29 | Dimensiones de los cuerpos | Chef, 2,2 × 0,5 m (altura × radio). La de los ingredientes depende de su tamaño (`B3-D69`) | INICIAL | GDD An. A | Asistente | 2026-12-22 |
| B3-D30 | Parámetros de las tareas | 3 s, 20 s, 4 s y ventana de 3 s; interruptores a 25 m | INICIAL | GDD §7.2 | Asistente | 2026-12-22 |
| B3-D31 | Dónde está la salida | Puerta de la zona de carga, con una luz por tarea; tareas en cualquier orden | INICIAL | GDD §7.3 | Asistente | 2026-12-22 |
| B3-D32 | Tiempo de rescate | 2,5 s; se reinicia al soltar | INICIAL | GDD §6.1 | Asistente | 2026-12-22 |
| B3-D33 | Reglas del transporte | Uno a la vez, sin soltar, sin agarrar ni oler; el capturado puede hablar. Un ataque al chef libera a quien lleva | INICIAL | GDD §6.1 y §6.5, CONTENIDO §12 | Asistente | 2026-12-22 |
| B3-D34 | Objetivo de interés (Visión) | La salida de emergencia o la trampilla, si está abierta; después tarea u objeto, quien está en un puesto, la salida abierta, las llaves y el mapa, y al final el veterano. Esas dos van primero porque solo se abren un rato y casi siempre hay una tarea cerca que las taparía. El veterano va el último porque siempre está a la vista y taparía a los demás. Las llaves son la de la trampilla y la del cuadro | INICIAL | GDD §4.3 | Asistente | 2026-12-22 |
| B3-D35 | Linterna y chef | El chef ve la luz y no tiene linterna, salvo la del ingrediente que imita con el Disfraz | INICIAL | GDD §4.2 y §5.6 | Asistente | 2026-12-22 |
| B3-D36 | Señal de hambre | Ninguna propia: ni vapor (`B3-D68`), ni barra, ni texto. El rugido de tripas en todo el mapa no suena por ahora (`B4-D37`). Se nota en el Olfato, que se oye desde más lejos, y en la fase 3 en la velocidad y en la música | INICIAL | GDD §5.4 | Autor | 2026-12-30 |
| B3-D37 | Alcance del Olfato | Atraviesa muebles, no muros, hasta la fase 3. Desde entonces, 6 m tras un muro, también su sonido. Las siluetas de la Sopa de nariz fina también atraviesan muros | INICIAL | GDD §5.3 | Asistente | 2026-12-22 |
| B3-D38 | Objeto caído | Cae al perderlo; vuelve a su origen a los 5 s si es inaccesible | INICIAL | GDD §7.1 | Asistente | 2026-12-22 |
| B3-D39 | Información de tareas | Nadie tiene una lista de las tareas, tampoco el chef: cada uno explora y descubre qué hacer | CERRADA | GDD §5.5 | Autor | 2026-12-25 |
| B3-D40 | Choque entre ingredientes | No chocan entre sí | INICIAL | GDD §4.1 | Asistente | 2026-12-22 |
| B3-D41 | Detalles de habilidades | El disfraz se elige en una rueda (`B3-D108`). Velocidades de Rodar y empuje de Embestida | INICIAL | GDD §4.3, An. A, CONTENIDO §13.1 | Asistente | 2026-12-22 |
| B3-D42 | Pasos del chef | 12 m de pie, 2 m agachado | INICIAL | GDD §9 | Asistente | 2026-12-22 |
| B3-D43 | Resistencia agotada | Hay que soltar la tecla de esprintar para volver a hacerlo | INICIAL | GDD §4.1 | Asistente | 2026-12-22 |
| B3-D44 | Control en el aire | `air_control` es la parte de la velocidad que obedece a las teclas; el resto es la del despegue | INICIAL | GDD §4.1 | Asistente | 2026-12-22 |
| B3-D45 | Ángulo de la linterna | `flashlight_angle` es el ángulo total del haz, de borde a borde | INICIAL | GDD §4.2 | Asistente | 2026-12-23 |
| B3-D46 | Caída del chef | Gravedad de 18 m/s² y control en el aire de 0,8, como los ingredientes. Faltaban en el Anexo A.3: no salta, pero cae del muelle y de la tarima | INICIAL | GDD An. A.3 | Asistente | 2026-12-24 |
| B3-D47 | Colocación y linterna del capturado | El chef alcanza el puesto con la distancia y el ángulo del agarre, y cuenta el puesto más centrado en su mirada. Al capturado se le apaga la linterna | INICIAL | GDD §6.1 | Asistente | 2026-12-24 |
| B3-D48 | Tras el rescate | El rescatado aparece en el suelo, delante de su puesto. Para rescatar vale apuntar al ingrediente o a su encimera. Cada ingrediente tiene su aspecto cocinado | INICIAL | GDD §6.1 | Asistente | 2026-12-24 |
| B3-D49 | Desconexión después del final propio | Quien ya ha escapado conserva su victoria, y quien ya estaba eliminado, su resultado | INICIAL | GDD §3.4 | Asistente | 2026-12-24 |
| B3-D50 | Progreso de la reja | Se ve en ella: pierde un barrote por cada quinta parte serrada. Los demás lo ven cuando quien sierra suelta. Mientras se sierra, suena | INICIAL | GDD §7.2 | Asistente | 2026-12-24 |
| B3-D51 | Sitio inaccesible para un objeto | Lo es si no hay suelo ni mueble debajo o si un ingrediente agachado no cabe ni allí ni a un lado desde el que lo alcance (como junto a una encimera). También se suelta a propósito, con G | INICIAL | GDD §7.4 | Asistente | 2026-12-24 |
| B3-D52 | Aviso de los interruptores | Al pulsar uno, el botón se hunde y su luz pasa a ámbar, solo en ese. Quien está en el otro tiene que enterarse por la voz. Con los dos, verde. No se puede volver a pulsar para ganar tiempo | INICIAL | GDD §7.2 | Asistente | 2026-12-24 |
| B3-D53 | Montacargas | Está en el muro norte del callejón, a la vista de las dos palancas, con 1,4 m de fondo. La trampilla es una reja: el chef agarra a través de ella, así que dentro nadie está a salvo. Se abre sola cuando alguien se acerca desde dentro, y no se cierra encima de nadie. El mecanismo solo funciona estando dentro, y soltar la palanca reinicia sus 4 s. El fusible no se queda dentro | INICIAL | GDD §7.2 | Asistente | 2026-12-24 |
| B3-D54 | Puerta de la salida | Es una persiana que sube hasta 1,3 m: los ingredientes pasan de pie y el chef no cabe. Escapa quien está libre y tiene el cuerpo bajo ella o al otro lado. Quien la cruza justo al cerrarse, por la latencia, también escapa | INICIAL | GDD §7.3, TECH_SPEC §5.7 | Asistente | 2026-12-24 |
| B3-D55 | Avisos del final | La cuenta atrás del último superviviente la ven todos, y la suya lleva un texto distinto. El primer revelado llega al pasar el primer intervalo, no al empezar. Tras cerrarse la salida se revela también a los capturados que siguen en juego, y los ingredientes no reciben aviso: solo lo recibe el último. Las siluetas no se mueven | INICIAL | GDD §3.3, §8.2 | Asistente | 2026-12-24 |
| B3-D56 | Detalles de la Visión | El radio se mide en línea recta desde los pies, sin contar paredes. Todos los objetos de una tarea pendiente cuentan, como el cuadro o la palanca. Marca el objeto entero y, en el puesto, a quien está en él, aunque espere el aliño o su plato esté listo. Elige al usarla: el contorno no cambia de objetivo mientras dura, aunque la tarea se complete | INICIAL | GDD §4.3 | Asistente | 2026-12-24 |
| B3-D57 | Detalles de la Embestida | Va hacia donde mira el Filete, también en el aire, y sigue cayendo mientras dura. Quien va agachado embiste agachado, y así cruza los huecos. Empuja en su misma dirección, una vez a cada uno por embestida, y solo a quien está libre y a su altura. El chef también frena al empujado, que se para antes de tocarlo: ninguno de los dos lo mueve | INICIAL | GDD §4.3 | Asistente | 2026-12-24 |
| B3-D58 | Detalles de Rodar | La pendiente tira siempre cuesta abajo, también de quien sube. Al volver al llano recupera poco a poco la velocidad de llano, con la misma aceleración. Las teclas desvían una quinta parte de la velocidad, sin acumularse. Choca si pierde más de la mitad de su avance, o contra el chef. En el aire mantiene la velocidad, y las teclas la desvían igual. El enfriamiento cuenta desde que empieza. | INICIAL | GDD §4.3 | Asistente | 2026-12-24 |
| B3-D59 | Detalles del Camuflaje | Las teclas de andar que ya estaban pulsadas al prepararse no lo cancelan ni lo quitan: hay que soltarlas y volver a pulsar. Saltar lo quita siempre. Agacharse o mirar tampoco. Disfrazada no usa objetos ni linterna. Si lleva el fusible, tampoco se ve mientras dura. Un empujón o una captura lo quitan. En el aire no empieza a prepararse hasta que toca el suelo, ni mientras dura la espera. Los disfraces son iguales a los objetos parecidos de la cocina. Se activa manteniendo Q 1,5 s (`B3-D108`) | INICIAL | GDD §4.3, CONTENIDO §13.1 | Asistente | 2026-12-24 |
| B3-D60 | Detalles del Olfato | Revela también el rastro de quien está macerando. El radio y la espera son los de la fase en la que termina, y la espera empieza entonces, también si no encuentra nada, y entonces un texto lo dice. En el aire no se puede oler. Las teclas de andar que ya estaban pulsadas no lo cancelan, y saltar sí, como en el Camuflaje. Agarrar a alguien lo cancela sin gastar nada. El rastro se queda quieto, sin seguirlos | INICIAL | GDD §5.3 | Asistente | 2026-12-24 |
| B3-D61 | Derribo de la Embestida | Quien es empujado sale volando 3,5 m, cae y sigue rodando en la misma dirección, poco a poco, hasta que se levanta. Durante 1,5 s, desde el empujón, no puede hacer nada. El chef puede agarrarlo, y suelta solo lo que lleva en la mano: el fusible guardado en otro hueco no se cae. El cuerpo inerte, con las extremidades sueltas, llega con los modelos de M6 | CERRADA | GDD §4.3, An. A | Autor | 2026-12-25 |
| B3-D62 | Detalles del derribo | Sale a la velocidad de la Embestida y frena sin saltos: tras los 3,5 m rueda 1,5 m más (`tumble_distance`) y se para justo al levantarse. El cuerpo va atravesado en su camino y gira lo que avanza, también al Rodar, y no con la vista de su jugador. Sube 0,4 m, salvo si ya iba agachado. En el suelo ocupa lo mismo que agachado, puede mirar y hablar, y se le apaga la linterna | INICIAL | GDD §4.3, An. A | Asistente | 2026-12-25 |
| B3-D63 | Detalles del rastro | Huele los sitios por donde han pasado, no los cuerpos: enseña la parte de cada rastro que está en el radio, aunque quien lo dejó esté ya lejos (#168). No va más allá de donde estaba cada uno cuando el chef empezó a oler. Va desviado 1 m hacia un lado al azar, que gira poco a poco. Se ve a través de muebles y muros, y con quien lleva rato quieto queda una mancha cerca de su sitio. Si el rastro sale del radio y vuelve, queda cortado, y no se dibuja nada entre los dos trozos | INICIAL | GDD §5.3, An. A | Asistente | 2026-12-25 |
| B3-D64 | Utilidad de la Visión | Se mantiene como está, aunque ahora parezca floja: mejora con el número de objetivos que haya en el mapa | CERRADA | GDD §4.3 | Autor | 2026-12-25 |
| B3-D65 | Cámara de Rodar | La cámara sigue la vista de quien rueda (#151). Los detalles, en B3-D66 | CERRADA | GDD §4.3 | Autor | 2026-12-25 |
| B3-D66 | Vueltas de la cámara | Da las mismas que el cuerpo, sin límite, porque va en su cabeza: en llano casi tres por segundo, y cuesta abajo más de cinco. A quien derriban le gira igual. Un ajuste lo quita (`does_view_roll`) | INICIAL | GDD §4.3 | Autor | 2026-12-28 |
| B3-D67 | Detalles del cuerpo inerte | Solo cuelgan los brazos y las piernas, que chocan con el suelo, las paredes y los muebles, no con otros jugadores. El cuerpo va rígido, porque los modelos no tienen cintura. Cierra los ojos. Cada máquina lo calcula, así que puede no caer idéntico en todas; dónde está el jugador sí es igual | INICIAL | GDD §4.3 | Asistente | 2026-12-25 |
| B3-D68 | Vapor del chef | No hay. El chef no echa vapor en ninguna fase | CERRADA | GDD §5.4 | Autor | 2026-12-30 |
| B3-D69 | Tamaño de los ingredientes | Tres tamaños, al 75, 65 y 50 %, con un ajuste de depuración. El autor elige jugando. Mientras tanto, 65 % | CERRADA | GDD §4.1, CONTENIDO §2 | Autor | 2026-12-29 |
| B3-D70 | Qué cambia con el tamaño | Altura, radio y cámara a la vez, no velocidades ni salto. Los disfraces de la Seta tampoco cambian, y la altura máxima pisable sigue en 2,2 m. Altura de los huecos: 0,55, 0,49 y 0,40 m | INICIAL | GDD §4.1, An. A.5 | Asistente | 2026-12-29 |
| B3-D71 | Huecos de ingredientes | Hay que agacharse para cruzarlos | CERRADA | GDD §8.1 | Autor | 2026-12-29 |
| B3-D72 | Objetos | El ingrediente lleva 2 y el chef 3. Se cogen con E, se usan con clic izquierdo, se sueltan con G, se lanzan manteniendo clic derecho (3 s para el máximo) y se cambia con 1-5 o la rueda. Llegan a 15 m, o 25 m con una goma. Un impacto solo tiene el efecto propio del objeto. Un derribo suelta solo el activo. Una captura los suelta todos. Quien carga a alguien los conserva, pero no los usa. Hacen ruido al caer: 6 m los pequeños y 12 m metal y vajilla. Los platos se rompen | CERRADA | GDD §7.4, An. A, CONTENIDO §3.1 | Autor | 2026-12-29 |
| B3-D73 | Detalles de los objetos | El chef primero agarra y, si no hay nadie a tiro, coge. Solo se ve el objeto activo. Con los huecos llenos no se coge nada. El fusible ocupa uno. No se cogen las sartenes de los puestos ni lo que imita la Seta. En un sitio inaccesible, vuelve a su origen a los 5 s. Eliminación, desconexión y fuga lo sueltan todo | INICIAL | GDD §7.4 | Asistente | 2026-12-29 |
| B3-D74 | Goma elástica | No se gasta al lanzar, ocupa su hueco y vale para el objeto activo, que tiene que ser otro | INICIAL | GDD §7.4 | Asistente | 2026-12-29 |
| B3-D75 | Catálogo de objetos | Los del Anexo A.6, con quién puede llevar cada uno. Un plato lanzado se rompe, y un tomate o un huevo lanzados manchan la pantalla 2 s. Lo que se gasta reaparece en otro sitio a los 60 s, salvo los condimentos. El cuchillo se gasta al atacar al chef (`B3-D106`), y el aceite, el trapo y el soplete, al prender fuego (`B3-D89`). El extintor se vacía, y se recarga (`B3-D90`). El cuchillo y la llave del cuadro se gastan al cortar la luz (`B3-D93`). El pincho, al entregarlo (`B3-D113`), y sus piezas, al pincharlas (`B3-D131`). La llave de la trampilla, al abrirla (`B3-D99`). Lo que se cocina, incluida la goma elástica, al meterlo (`B3-D101`) | CERRADA | GDD §7.4 y An. A, CONTENIDO §3.2 | Autor | 2026-12-29 |
| B3-D76 | Condimentos | Un bote de cada uno, y cajas en el almacén de las que sacar otro. Aliñar gasta el bote, y si no hay otro a mano se va a buscar al almacén. Cocinar también lo gasta | CERRADA | GDD §7.4 y §6.6, CONTENIDO §3.3 | Autor | 2026-12-29 |
| B3-D77 | Detalles de los condimentos | Las cajas son infinitas y solo las usa el chef. Al sacar un bote, el anterior desaparece de donde esté, también de las manos de otro. Hace falta un hueco libre | INICIAL | GDD §7.4, CONTENIDO §3.3 | Asistente | 2026-12-29 |
| B3-D78 | Muebles que se abren | Se abren y cierran con E. Abiertos cortan el paso al chef y no a los ingredientes. Un ingrediente que cabe salta dentro y cierra desde dentro, sin animación propia. A los cajones altos se llega subiendo a encimeras o cajas | CERRADA | GDD §7.5, CONTENIDO §4 | Autor | 2026-12-29 |
| B3-D79 | Esconderse en un mueble | Cabe uno por hueco. Cerrado protege del agarre, y el Olfato lo sigue revelando | INICIAL | GDD §7.5, CONTENIDO §4 | Asistente | 2026-12-29 |
| B3-D80 | Reparto de los objetos | Se sortean por zonas al empezar, con mínimos garantizados | CERRADA | GDD §7.4, CONTENIDO §4 | Autor | 2026-12-29 |
| B3-D81 | Zonas y cantidades | En la cocina principal, ingredientes de receta, cubiertos y herramientas de cocina. En el comedor, solo cubiertos y condimentos, con el aceite. Las demás zonas y las copias mínimas, en GDD An. A.6. Cuentan como cubiertos el cuchillo, el pincho y el plato, y como herramienta, el trapo. Si no está claro dónde va un objeto, se pregunta sin parar el trabajo | INICIAL | GDD §7.4 y An. A.6, CONTENIDO §4 | Autor | 2026-12-30 |
| B3-D82 | Aliño | Un libro de recetas en la cocina, que puede leer cualquiera, dice qué preparación le toca a cada ingrediente. Los 90 s empiezan al completarla; antes, el capturado espera sin límite. Lo aliñado se conserva tras un rescate. Al acabar, el plato queda listo, y se le puede rescatar hasta que el chef se lo coma | CERRADA | GDD §6.1, CONTENIDO §5.2 | Autor | 2026-12-29 |
| B3-D83 | Preparaciones | Dos condimentos distintos de los ocho, sorteados en cada partida | INICIAL | GDD §6.1, CONTENIDO §5.2 | Asistente | 2026-12-29 |
| B3-D84 | Cómo se aliña | Clic izquierdo sobre el puesto con el bote activo, que se gasta (`B3-D76`). El puesto se alcanza como para colocar a alguien (`B3-D47`). Uno que no le toca, o que ya lleva, no se gasta | INICIAL | GDD §6.1, CONTENIDO §5.2 | Asistente | 2026-12-29 |
| B3-D85 | Comer | Todo eliminado acaba comido por el chef, con animación, sin sangre ni heridas. Está 3 s quieto. En la captura que llega al límite, se lo come en el acto | CERRADA | GDD §3.3 y §6.1, CONTENIDO §5.3 | Autor | 2026-12-29 |
| B3-D86 | Detalles de comer | El plato listo se come con E en su puesto y cuenta desde el primer bocado. Si no queda nadie libre, se eliminan todos al instante (`B3-D24`) y se ve comer al último. A quien se desconecta no se lo come. La campana se levanta cuando el plato queda listo | INICIAL | GDD §3.3 y §6.1, CONTENIDO §5.3 | Asistente | 2026-12-29 |
| B3-D87 | Trampas | Dos iguales, solo del chef, a 3 m o más de puestos y salidas y nunca dentro de un hueco. Casi invisibles para los ingredientes. Se sale con ayuda, o solo con 15 secuencias W-A-S-D. El atrapado solo mira, habla y se libera. Cualquier objeto lanzado la desactiva. El chef oye desde dónde salta | CERRADA | GDD §7.6, CONTENIDO §6 | Autor | 2026-12-29 |
| B3-D88 | Detalles de las trampas | El compañero mantiene E 2,5 s, y el progreso propio no se pierde. El atrapado cuenta como libre y el chef puede agarrarlo. El chef no cae en las suyas. Rodando o embistiendo se cae. Tras atrapar queda desactivada | INICIAL | GDD §7.6, CONTENIDO §6 | Asistente | 2026-12-29 |
| B3-D89 | Fuego | Aceite y algo que arda, en un fogón. A los 15 s, humo en la cocina principal; a los 30 s, en todo el interior, con la alarma. El humo casi no afecta a los ingredientes. Con la alarma, el chef no oye pasos, objetos ni voces, no recibe avisos ni posiciones y, al oler, lee «Huele a quemado». Tampoco la del último superviviente (`B3-D07`). Apagado, pasan 2 min hasta poder prender otro. A los 2 min se abre la salida de emergencia, en el comedor, que se bloquea 15 s después de apagarlo | CERRADA | GDD §7.3 y §7.7 | Autor | 2026-12-29 |
| B3-D90 | Extintor | Hay que ir a buscarlo. Apaga el fuego. Contra un ingrediente, lo derriba y se gasta, y se recarga en su estación | CERRADA | GDD §7.7 | Autor | 2026-12-29 |
| B3-D91 | Detalles del fuego | Uno a la vez. El chef ve unos 6 m entre el humo. Oler con la alarma no gasta la espera. Humo y alarma acaban al instante. Apagar no gasta el extintor. Recargarlo, 5 s | INICIAL | GDD §7.7 | Asistente | 2026-12-29 |
| B3-D92 | Números del fuego | Se prende con clic izquierdo: primero el aceite y después lo que arda. El chef lo apaga en 2 s a menos de 2 m. El extintor alcanza a un ingrediente a 3 m y lo derriba 1,5 s | INICIAL | GDD §7.7 | Asistente | 2026-12-29 |
| B3-D93 | Corte de luz | Cuadro general en el almacén, con su llave y un cuchillo, que se gastan. Sin límite de veces ni espera. Queda una luz roja tenue, se congela el macerado y se apagan los fogones. El chef la devuelve en 8 s | CERRADA | GDD §7.8 | Autor | 2026-12-29 |
| B3-D94 | Detalles del corte de luz | Cortar, 3 s. También se paran los platos del chef, sin perder lo cocinado | INICIAL | GDD §7.8 | Asistente | 2026-12-29 |
| B3-D95 | El veterano y sus misiones | La ruta es opcional. Su sitio se sortea y no cambia. Se esconde cuando ve al chef, y no se le puede atrapar. Una misión activa por ingrediente, distinta de las demás y que no se puede cambiar, y tres como máximo. Si se vuelve imposible, la cambia. Si por las eliminaciones ya no se llega a 7, los demás pueden hacer más de 3, con un solo premio | CERRADA | GDD §7.9 | Autor | 2026-12-29 |
| B3-D96 | Detalles del veterano y las misiones | Se esconde si ve al chef a 8 m o menos: tiene que estar en su campo de visión y sin muro en medio, y por la espalda no se entera. Ve 60° a cada lado de donde mira. Escondido no atiende, y sale cuando el chef se aleja. Las misiones se entregan hablando con él. Las diez, y cuándo se cumple cada una, en su tabla. Disfrazado no lo asusta | INICIAL | GDD §5.6 y §7.9 | Asistente | 2026-12-29 |
| B3-D97 | Premios del veterano | Uno al azar al entregar la tercera misión, sin repetir en la partida: film transparente (invisible 10 s, un uso), bote de conservante (una captura más antes de ser eliminado), barra de mantequilla (en uno mismo o en un aliado: el siguiente agarre resbala y da 3 s sin poder ser agarrado) o cuchillo jamonero (aturde al chef 4 s, con 20 s de espera, y no se gasta) | CERRADA | GDD §7.10 | Autor | 2026-12-29 |
| B3-D98 | Detalles de los premios | Ocupan un hueco, se caen, y otro ingrediente puede cogerlos. El jamonero también hace soltar al capturado y corta cables. El conservante da una captura más a quien lo usa (`B3-D20`) | INICIAL | GDD §7.10, TECH_SPEC §5.17 | Asistente | 2026-12-29 |
| B3-D99 | Mapa y trampilla | La séptima misión del equipo da el mapa, y quien lo tiene en la mano ve la trampilla. El chef la ve siempre. Se abre con su llave, aunque no se tenga el mapa, 30 s para cualquier ingrediente | CERRADA | GDD §7.3 | Autor | 2026-12-29 |
| B3-D100 | Detalles de la trampilla | Su sitio se sortea entre puntos del nivel. Se abre con E y la llave activa. No se oye al abrirse | INICIAL | GDD §7.3 | Asistente | 2026-12-29 |
| B3-D101 | Recetas del chef | Doce, en un apartado del libro que puede leer cualquiera. 60 s de cocinado, y acabada espera sin estropearse. Un ingrediente puede tirar un plato en 3 s, y se pierde lo que lleva. La ventaja se consigue al comer, dura toda la partida y se acumula, una de cada; las de un uso se consiguen cocinando de nuevo | CERRADA | GDD §6.6, CONTENIDO §10 | Autor | 2026-12-29 |
| B3-D102 | Detalles de las recetas | Los ingredientes se meten uno a uno con clic izquierdo, y hay un plato por aparato. Aparatos: sartén, horno, olla, microondas y nevera; las sartenes de los puestos no cuentan. Comer son 3 s quieto | INICIAL | GDD §6.6 | Asistente | 2026-12-29 |
| B3-D103 | Disfraz del chef | Un uso de 60 s. Se mueve, salta y usa la habilidad del ingrediente que elige, y no hace tareas ni misiones. Habla con un filtro de voz, sin frases grabadas ni conversión con IA. Se cancela si le atacan o agarra a alguien. Puede coger y usar objetos. Si al volver a ser chef está sobre un mueble, baja al suelo más cercano | CERRADA | GDD §5.6, TECH_SPEC §5.19 | Autor | 2026-12-29 |
| B3-D104 | Detalles del Disfraz | Con R y una rueda de ingredientes libres. Con el Estofado, el ataque no le aturde, pero se lo quita. Tiene el tamaño del ingrediente, y sus trampas no le afectan. Al volver a ser chef en un hueco o donde no quepa, también baja al suelo más cercano. El filtro solo se aproxima a la voz del imitado. Es un prototipo, y el autor tiene que oírlo (`B3-D123`) | INICIAL | GDD §5.6 | Asistente | 2026-12-29 |
| B3-D105 | Para no delatar el Disfraz | La música lo ignora, sus pasos suenan como los del ingrediente y el veterano no se esconde. Conserva sus objetos, y los que un ingrediente no puede llevar no se ven ni se usan | INICIAL | GDD §5.6 | Asistente | 2026-12-29 |
| B3-D106 | Atacar al chef | Con cuchillo, de cerca, o con un plato lanzado: 2 s aturdido, y suelta todo, también al capturado. Sin inmunidad después. El cuchillo se gasta | CERRADA | GDD §6.5, CONTENIDO §12 | Autor | 2026-12-29 |
| B3-D107 | Detalles de los ataques | El liberado aparece a los pies del chef, y la captura le cuenta. El cuchillo alcanza 1,5 m, y el aturdido puede mirar y hablar | INICIAL | GDD §6.5, CONTENIDO §12 | Asistente | 2026-12-29 |
| B3-D108 | Rueda del Camuflaje | Un toque de Q abre la rueda; mantenerla 1,5 s disfraza; disfrazada, un toque lo quita | CERRADA | GDD §4.3, CONTENIDO §13.1 | Autor | 2026-12-29 |
| B3-D109 | Detalles de la rueda | Moverse, saltar, soltar Q o un golpe lo cancelan sin gastar la espera. Un toque dura menos de 0,2 s. Sin elegir, sale la roca. En la rueda se apunta con el ratón o con su rueda, se elige con clic izquierdo o Q y se cancela con clic derecho o Esc. Mientras se prepara da saltitos, y los demás los ven | INICIAL | GDD §4.3, CONTENIDO §13.1 | Asistente | 2026-12-29 |
| B3-D110 | Objetivos de la Visión | Tareas y sus objetos, llaves de ruta, mapa, veterano, quien macera y salidas abiertas | CERRADA | GDD §4.3 | Autor | 2026-12-29 |
| B3-D111 | Salidas y finales | Puerta principal, 30 s y una sola vez; emergencia, mientras arda y 15 s más; trampilla, 30 s cada vez. Cerrada la principal, el chef recibe posiciones cada 10 s, salvo con la alarma | CERRADA | GDD §3.2 y §7.3 | Autor | 2026-12-29 |
| B3-D112 | Detalles de los finales | El último superviviente puede escapar por cualquiera, y todas ganan igual. La de emergencia mide lo mismo que la principal | INICIAL | GDD §3.2 y §7.3 | Asistente | 2026-12-29 |
| B3-D113 | Quién lleva cada objeto | El chef también coge los utensilios y lo que sirve para el fuego. El extintor y las trampas son solo suyos; fusible, llaves, mapa y premios, solo de los ingredientes. Aceite, trapo y soplete se gastan al prender, y el pincho, al entregarlo | INICIAL | CONTENIDO §3.2 | Asistente | 2026-12-29 |
| B3-D114 | El chef y sus trampas | Las ve con normalidad. Los 3 m cuentan para las tres salidas | INICIAL | GDD §7.6 | Asistente | 2026-12-29 |
| B3-D115 | A la vez que el corte de luz | Cuenta como apagar el fuego, también para la salida de emergencia y la espera de 2 min. Se puede seguir aliñando y comiendo | INICIAL | GDD §7.8 | Asistente | 2026-12-29 |
| B3-D116 | Límites de los premios | Con el film, los pasos se oyen, el Olfato lo revela y se le puede agarrar. El conservante se usa en uno mismo. Conservante y mantequilla se gastan al usarlos | INICIAL | GDD §7.10, TECH_SPEC §5.17 | Asistente | 2026-12-29 |
| B3-D117 | Lo que atasca la Tarta | El chef sí puede abrirlo; los ingredientes no, ni desde dentro | INICIAL | GDD §7.5 | Asistente | 2026-12-29 |
| B3-D118 | Detalles del tamaño | El anfitrión lo cambia en la sala, solo en depuración, y vale para toda la partida. Con las piernas más cortas, la animación de andar va más deprisa. El chef lleva a su presa por la mitad del cuerpo, a la altura de siempre. El marco de los huecos se aplasta hasta tener un modelo propio | INICIAL | GDD §4.1, TECH_SPEC §5.11 | Asistente | 2026-12-29 |
| B3-D119 | Detalles de llevar y lanzar | Lo que se coge pasa a la mano: a su hueco si está vacío o, si no, al primero libre. Lo soltado cae medio metro por delante, y lo que se pierde de golpe se separa 35 cm. Lo lanzado sale 12° por encima de la mirada, con la velocidad justa para caer a su distancia en suelo llano, y nunca más rápido que mirando al frente. Se para contra jugadores, paredes y muebles, salvo contra quien lo lanza. Cambiar de objeto, esconderse o ser capturado anula la carga. Con los huecos llenos, la E del chef sobre un objeto no hace nada. | INICIAL | GDD §7.4, TECH_SPEC §5.12 | Asistente | 2026-12-29 |
| B3-D120 | Detalles de los golpes y del ruido | El tomate y el huevo solo manchan y se gastan si dan a alguien, también al chef; contra el suelo o una pared caen enteros. Un plato solo se rompe lanzado: soltarlo con G o perderlo no lo rompe. La mancha tapa cerca de un tercio de la pantalla, con pepitas la del tomate y yema la del huevo, para que no parezca sangre (`B4-D13`), y también la ve quien mira a ese jugador. Lo que vuelve a su sitio o reaparece no hace ruido. «Otro sitio» es uno al azar y libre de sus zonas | INICIAL | GDD §7.4, TECH_SPEC §5.12 | Asistente | 2026-12-29 |
| B3-D121 | Detalles de los muebles que se abren | Son 20: 6 armarios bajos, 4 colgados, las 8 taquillas y los 2 cajones del escritorio. Se reconocen por su tirador rojo. Un ingrediente que usa uno abierto con alguien dentro lo cierra, igual que el chef. Quien está dentro de uno abierto asoma y se le puede agarrar. Al salir, el mueble queda abierto. Dentro se descansa, se habla y se lleva lo que se tenía, pero no se usan objetos ni habilidades, y se mira por una rendija. No se cierra el paso encima del chef: espera a que se aparte. Los colgados, solo desde encima de algo. Lo que cae sobre una puerta abierta va al suelo. Las puertas son formas provisionales hasta tener modelos (`B4-D45`) | INICIAL | GDD §7.5, TECH_SPEC §5.13 | Asistente | 2026-12-29 |
| B3-D122 | Detalles del aliño y del libro | Delante de un puesto ocupado, el HUD dice qué le falta, si macera o si está listo. El libro está en un atril junto al último puesto. E pasa la página, y se cierra con Esc o al alejarse; no para la partida ni suelta el ratón. El chef se ríe al colocar a alguien, y el sonido de macerar suena al completar el aliño. Quien es rescatado sin aliñar también sale con su aspecto cocinado | INICIAL | GDD §6.1 y §8.2 | Asistente | 2026-12-30 |
| B3-D123 | Filtro de voz del Disfraz | Mueve el tono de la voz hasta el del imitado, 9 semitonos como mucho, y acerca un poco sus graves, medios y agudos. Cada máquina aprende las voces mientras las oye, también en la sala, y filtra al reproducir. Si aún no ha oído al imitado, sube 4 semitonos. Es un prototipo, ya conectado al Disfraz (`B3-D103`): el autor tiene que oírlo | A CONFIRMAR | TECH_SPEC §8.1, An. A.7 | Asistente | 2026-12-30 |
| B3-D124 | Detalles de comer y de la campana | Se come donde esté, en tres bocados de 1 s, a un ingrediente ya cocinado que se hace más pequeño. Si caen varios a la vez, a quien lleva en brazos y, si no, al primero de ellos. Un ingrediente libre a su alcance va antes que un plato listo, porque podría rescatarlo. La campana tapa el plato un momento, se levanta y se queda encima hasta que lo rescatan o se lo come. Es provisional, de formas del motor. La postura de comer también es provisional, hecha con código, hasta que el autor apruebe la de Blender (#299). Si el chef se va cuando ya no queda nadie en juego, los resultados valen igual | INICIAL | GDD §6.1 y §6.4 | Asistente | 2026-12-30 |
| B3-D125 | Más detalles de las trampas | Son ratoneras con queso, con formas del motor hasta tener modelo (`B4-D45`). Empiezan en el almacén. Se ponen con clic izquierdo, 1 m por delante, y el HUD dice si ahí se puede. Soltadas con G quedan cerradas. Se pisan a menos de 40 cm, y saltando no. Los 3 m se miden hasta la sartén del puesto y hasta el borde de la salida. Un ingrediente las ve al 8 % de opacidad; las que ya han saltado, enteras. Mientras hay alguien dentro, el chef no la puede coger: primero lo agarra. Los espectadores las ven como los ingredientes | INICIAL | GDD §7.6, TECH_SPEC §5.14 | Asistente | 2026-12-30 |
| B3-D126 | Más detalles de los ataques | El cuchillo se gasta solo si acierta, y el HUD avisa cuando alcanza. Los 1,5 m se miden de centro a centro, como el agarre, y hay que mirar hacia el chef. Vale también desde encima de un mueble. Un ataque corta el Olfato, que no gasta su espera, y la comida, sin devolver al comido. Atacarlo aturdido empieza otra vez los 2 s. El liberado aparece delante del chef, o alrededor si no cabe, sin aspecto cocinado. Se ve con estrellas alrededor de la cabeza y un tambaleo, con formas del motor. Con la opción «La cámara gira al rodar o caer» apagada, el chef no ve su propio tambaleo: su cámara se queda quieta, y los demás lo ven igual | INICIAL | GDD §6.5, TECH_SPEC §5.5 | Asistente | 2026-12-30 |
| B3-D127 | Más detalles del fuego | Arden solo los 3 fogones de la cocina principal, no las sartenes de los puestos. Solo prenden los ingredientes, y el chef no puede quitar el aceite. Con la alarma, el chef no oye ningún efecto con sitio, salvo los de su propio cuerpo, tampoco las habilidades ni las tareas. Quien mira por sus ojos, tampoco. El humo es una niebla en la cámara de quien mira: aparece y se va en 2,5 s, y depende de en qué zona está. El fuego se ve a través. La alarma suena en todo el mapa, por ahora sin sonido, y la dice el HUD. La silueta que ya se veía al empezar la alarma dura lo que le quede | INICIAL | GDD §7.7, TECH_SPEC §5.15 | Asistente | 2026-12-30 |
| B3-D128 | Más detalles de la salida de emergencia | Está en la pared oeste del comedor, delante de donde aparecen los ingredientes, con la misma persiana y un cartel verde. Todos, también el chef, leen que está abierta, y ven la cuenta atrás desde que se apaga el fuego. No tiene sonido propio. Abrirla no cambia la fase de la partida: solo lo hace la principal | INICIAL | GDD §7.3, TECH_SPEC §5.7 | Asistente | 2026-12-30 |
| B3-D129 | Más detalles del extintor | Hay uno. Su estación está en la pared sur del callejón, entre las dos puertas: un soporte con un cartel rojo, con formas del motor hasta tener modelo (`B4-D45`). Con el fuego y un ingrediente delante, vale lo que esté más centrado. Apagar a medias no cuenta: si para, empieza de cero. Empuja lo mismo que una Embestida. No alcanza a quien está dentro de un mueble o en una trampa, y no se gasta si no le da a nadie. El HUD no dice que derribaría a la Seta camuflada, pero la derriba. Un piloto verde o amarillo dice si está lleno, y todos lo ven. Se oye a 12 m, por ahora sin sonido. Solo se recarga en la estación y llevándolo encima | INICIAL | GDD §7.7, TECH_SPEC §5.15 | Asistente | 2026-12-30 |
| B3-D130 | Más detalles del corte de luz | El cuadro está en la pared este del almacén, con formas del motor hasta tener modelo (`B4-D45`), un piloto verde o rojo y el dibujo de la llave y el cuchillo. La llave se sortea en la oficina y vestuario. La luz roja llega a todo el mapa, también al callejón, donde se apaga la luna. Sin luz se puede echar aceite, pero no prender. Todos leen que no hay luz. Se oye a 12 m, por ahora sin sonido. Una captura, un derribo o soltar la tecla empiezan de cero | INICIAL | GDD §7.8, TECH_SPEC §5.16 | Asistente | 2026-12-30 |
| B3-D131 | Más detalles del veterano | Es una cebolla morada vieja delante de su armario (`B4-D48`). Hay cuatro sitios: comedor, almacén, cámara fría y oficina y vestuario. Su bigote y sus ojos se adivinan a oscuras. Una vez escondido, basta con que el chef siga a menos de 8 m, aunque ya no lo vea. No repite misión a nadie mientras le quede otra. Cada pieza se gasta al pincharla. Al entregar una da la siguiente, y cambia la imposible al momento, sin tener que volver. Lo que se ha cumplido queda cumplido. Pide piezas de pincho que se puedan pinchar: tomate, carne, pimiento, queso, ajo, cebolla o pan. Manchar al chef vale aunque ya esté manchado, y un huevo a un capturado también cuenta. Entregar se oye a 6 m, por ahora sin sonido | INICIAL | GDD §7.9, TECH_SPEC §5.17 | Asistente | 2026-12-30 |
| B3-D132 | Más detalles de los premios | Son formas del motor hasta tener modelo (`B4-D45`). El film tapa también lo que se lleva en la mano, se termina si el chef agarra a quien lo usa, y no apaga su linterna. La mantequilla va al compañero libre que se tiene delante, a la distancia de un agarre, o a uno mismo si no hay nadie. Untar a quien ya lleva no la gasta. El agarre que resbala no cuenta como captura, y el chef lee que se le ha resbalado. Sin hueco libre, el premio aparece a los pies. El jamonero empieza a esperar solo si acierta, también si lo coge otro, y vale en el cuadro general sin gastarse. Más de 3 misiones no dan otro premio | INICIAL | GDD §7.10, TECH_SPEC §5.17 | Asistente | 2026-12-30 |
| B3-D133 | Los premios usados | El film, el conservante y la mantequilla no vuelven en la partida: no tienen zonas donde reaparecer (`B3-D75`), y cada premio sale una sola vez (`B3-D97`). La pregunta está en #309 | A CONFIRMAR | GDD §7.10 | Asistente | 2026-12-30 |
| B3-D134 | Más detalles de la trampilla | Son tablas de madera con un aro, formas del motor hasta tener modelo (`B4-D45`). Hay cinco sitios: comedor, cocina, almacén, cámara fría y oficina y vestuario. Su llave se sortea en la oficina y vestuario. Quien lleva el mapa en la mano ve también su contorno a través de las paredes. Abierta tampoco la ven los demás, ni se avisa a nadie; solo la Visión la marca, si está abierta (`B3-D110`). Si conviene que la vean todos, está en la pregunta #310. No hay que caer por ella: basta con pisarla. | INICIAL | GDD §7.3, TECH_SPEC §5.7 | Asistente | 2026-12-30 |
| B3-D135 | Más detalles de los platos del chef | Los aparatos están en la cocina principal, con formas del motor hasta tener modelo (`B4-D45`): sartén, microondas y olla sobre la encimera del norte, el horno en la del este y la nevera junto a la cámara fría. Lo que se mete se ve, con su color, y un piloto dice si cocina o si está a punto. Empieza solo al estar completo. Solo entra lo que siga siendo de algún plato de ese aparato, y meter algo va antes que cualquier otro uso del objeto. El chef puede vaciarlo en 3 s, y lo de dentro se pierde. Un plato acabado ya no se puede tirar. Si lo aturden mientras come, el plato se pierde igual. El libro reparte los platos en tres páginas, por dificultad. Cocinar y tirar un plato no suenan por ahora | INICIAL | GDD §6.6, TECH_SPEC §5.18 | Asistente | 2026-12-30 |
| B3-D136 | Detalles de las ventajas del chef | Se consiguen al empezar a comer: si lo aturden a medias, la conserva. El Adobo no cambia a quien ya macera. El Estofado evita también la mancha, y el cuchillo que no hace nada no se gasta. La Sopa enseña a los libres, también escondidos o camuflados, donde estaban al acabar de oler, y nada con la alarma. Los Espaguetis solo alargan el agarre. El Helado quita el humo, pero no lo que hace la alarma: sigue sin oír y oliendo a quemado. El Caldo se gasta con el primer plato que empieza a cocinarse. Lo que atasca la Tarta se ve, con una tira de masa, y deja de estarlo si lo abre el chef. El HUD y el libro dicen cada ventaja con las mismas palabras, menos el Disfraz, que en el HUD lleva su tecla | INICIAL | GDD §6.6 | Asistente | 2026-12-30 |
| B3-D137 | Más detalles del Disfraz | Copia el aspecto que el imitado tiene en ese momento, también cocinado. La Embestida lo derriba y su habilidad funciona entera: si no, se delataría. Agarra con su alcance de chef. No puede esconderse, cocinar, aliñar, comer, oler ni atrancar muebles, y solo coge lo que pueden llevar los dos bandos. El cuchillo lo alcanza, pero el HUD no avisa; con el Estofado se gasta si le quita el Disfraz. Si capturan al imitado o se va, sigue disfrazado. No se lo puede quitar él. No puede usarlo con alguien en brazos, comiendo, oliendo ni aturdido | INICIAL | GDD §5.6 | Asistente | 2026-12-30 |

## Bloque 4 · Arte, audio y assets

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B4-D01 | Estilo | Cartoon 3D, tipo Pixar y Overcooked | CERRADA | GDD §10.1 | Autor | 2026-12-18 |
| B4-D02 | Shader | Cel-shading con contorno negro en personajes | CERRADA | GDD §10.1 | Autor | 2026-12-18 |
| B4-D03 | Iluminación | Vibrante; el almacén, único lugar oscuro. Un corte de luz lo oscurece todo | CERRADA | GDD §7.8 y §10.1 | Autor | 2026-12-18 |
| B4-D04 | Resolución | 16:9: 1080p, 1440p y 4K | CERRADA | GDD §10.1 | Autor | 2026-12-18 |
| B4-D05 | Esqueleto de ingredientes | Compartido por los cuatro | CERRADA | GDD §10.2 | Autor | 2026-12-18 |
| B4-D06 | Esqueleto del chef | Propio | CERRADA | GDD §10.2 | Autor | 2026-12-18 |
| B4-D07 | Música | De cocina, juguetona y dinámica por capas | CERRADA | GDD §11.1 | Autor | 2026-12-18 |
| B4-D08 | Sonidos de personaje | Propios y no verbales | CERRADA | GDD §11.2 | Autor | 2026-12-18 |
| B4-D09 | Formato 3D | glTF 2.0, entregado como .glb | CERRADA | CODING_GUIDELINES §5.2 | Autor | 2026-12-18 |
| B4-D10 | Presupuesto de arte | 15.000-20.000 triángulos, texturas 2K y 1K, 30 fps | INICIAL | GDD §10.4 | Autor | 2026-12-18 |
| B4-D11 | Cuerpo de los ingredientes | Cuerpo casi rígido con cara y extremidades comunes | INICIAL | GDD §10.2 | Asistente | 2026-12-22 |
| B4-D12 | Primera persona | La cámara va en la cabeza del mismo cuerpo que ven los demás, siempre y también para el chef. No hay unas manos que solo vea su dueño | INICIAL | GDD §10.2, TECH_SPEC §5.11 | Autor | 2026-12-28 |
| B4-D13 | Límite gore | Comida cocinada, sin sangre, vísceras ni heridas | INICIAL | GDD §6.4 | Asistente | 2026-12-22 |
| B4-D14 | Contorno | Solo personajes; malla invertida como primera opción | INICIAL | TECH_SPEC §11.2 | Asistente | 2026-12-22 |
| B4-D15 | Capas de música | Base, tensión (solo la oyen los ingredientes) y hambre. Con el chef agachado, la tensión va de 6 a 2 m. Ignora al chef disfrazado | INICIAL | GDD §5.6 y §11.1 | Asistente | 2026-12-22 |
| B4-D16 | Lista de efectos | Mínimos por grupo | INICIAL | GDD §11.2 | Asistente | 2026-12-22 |
| B4-D17 | Paleta | Seis colores base y uno por personaje | INICIAL | GDD §10.1 | Asistente | 2026-12-22 |
| B4-D18 | Origen del arte | Assets con licencia permitida y modelos hechos en Blender con un agente de IA | CERRADA | GDD §10.3 | Autor | 2026-12-22 |
| B4-D19 | Licencias de assets | Lista verde, ámbar y roja; ficha obligatoria y CREDITS.md para los de terceros | CERRADA | CODING_GUIDELINES §10 | Autor | 2026-12-22 |
| B4-D20 | Contenido con IA | Blender con agente, aprobado; otros generadores, caso a caso. Marcado en su ficha y declarado en Steam | CERRADA | CODING_GUIDELINES §10.5 | Autor | 2026-12-22 |
| B4-D21 | Selección de audio | El agente propone 3 opciones; el autor escucha y elige | CERRADA | CODING_GUIDELINES §10.4 | Autor | 2026-12-22 |
| B4-D22 | DRM de Steam | No se usa ni se cifra el .pck, por las condiciones de CC-BY | INICIAL | TECH_SPEC §13 | Asistente | 2026-12-22 |
| B4-D23 | Piloto de arte | La Seta completa, de Blender al juego, antes de cerrar M4 | INICIAL | GDD §10.3 | Asistente | 2026-12-22 |
| B4-D24 | Grosor del contorno | Constante en pantalla cerca de la cámara y limitado a 2,5 cm lejos | INICIAL | TECH_SPEC §11.2 | Asistente | 2026-12-22 |
| B4-D25 | Luz provisional del nivel | Ambiente mínimo en todo el nivel y lámparas en cada zona menos el almacén, hasta la luz precalculada. **Sustituida por `B4-D41`** | INICIAL | TECH_SPEC §11.2 | Asistente | 2026-12-23 |
| B4-D26 | Aspecto de la Seta | El autor aprueba la Seta, cruda y cocinada, y le pide un cambio menor: los ojos parecían bizcos. Ahora las dos pupilas miran al frente | CERRADA | GDD §10.3 | Autor | 2026-12-24 |
| B4-D27 | Detalles del aspecto en el juego | La animación sale de la velocidad a la que se ve moverse al personaje, no de un mensaje de red | INICIAL | TECH_SPEC §5.11 | Asistente | 2026-12-24 |
| B4-D28 | Forma de hacer los demás personajes | Con el estilo de la Seta, ojos incluidos: un script de Blender los crea desde cero, con los mismos brazos, piernas y esqueleto, y los colores en los vértices en vez de textura | CERRADA | TECH_SPEC §5.11 | Autor | 2026-12-25 |
| B4-D29 | Sombra propia de los personajes | Un personaje no se da sombra a sí mismo, pero sí al suelo y a las paredes. Lo pidió el autor (#149); la forma de hacerlo, en los shaders, es del asistente | INICIAL | TECH_SPEC §5.11 | Asistente | 2026-12-25 |
| B4-D30 | Detalles de las animaciones | Las dos reacciones cómicas son aburrirse y bailar, al azar, tras 10 s quieto. «Plantarse» se ve mientras la Seta se prepara y al salir del disfraz. «Mirar lejos» se corta al andar. Usar algo una vez tampoco se ve al andar, y agachado no se ve ninguno de los dos: gana la postura de sigilo. Agacharse y levantarse dura 0,2 s, sin saltos. El chef, con alguien en brazos, no lo suelta ni agachado ni al caer. Dejar a alguien en su puesto se corta al andar, para que no resbale con los pies quietos. | INICIAL | TECH_SPEC §5.11 | Asistente | 2026-12-25 |
| B4-D31 | Detalles de la Zanahoria y el Filete | La Zanahoria lleva gafas y dientes de conejo; cocinada, sin tallo y pelada, con una tira de piel de falda. El Filete lleva una cinta de deportista. Con el primer rescate se le hace la espalda (`half_cooked_model`), y con el segundo, todo, con mantequilla en lugar de la cinta | CERRADA | GDD §6.3, §6.4 | Autor | 2026-12-26 |
| B4-D32 | Aspecto del chef | Panza grande, gorro alto, bigote rizado, cejas de enfado y antebrazos de carnicero. Chaqueta blanca remangada, pañuelo tomate y delantal azul noche | CERRADA | GDD §10.2, TECH_SPEC §5.11 | Autor | 2026-12-26 |
| B4-D33 | Aspecto de las manos | Guantes blancos con tres costuras y manga azul noche para los ingredientes; manos desnudas y antebrazos gruesos para el chef. Son las del cuerpo que ven los demás | INICIAL | GDD §10.2 | Asistente | 2026-12-29 |
| B4-D34 | Volumen de la música | La base a −14 dB, la tensión a −8 dB y el hambre a −12 dB, con entradas y salidas de 1 s. Suena en la partida y se calma con los resultados; en el menú y la sala no hay música todavía. La base es la pieza que eligió el autor; las otras dos capas son provisionales (`B4-D38`) | INICIAL | TECH_SPEC §8.4 | Asistente | 2026-12-26 |
| B4-D35 | Detalles de los pasos | Un paso cada 1,6 m, o cada 0,9 m agachado. Los propios suenan 14 dB más bajo, para no tapar los de los demás, y también los del jugador al que mira un espectador. El radio de los sonidos con sitio se mide por el suelo, sin contar hasta 2 m de altura. Quien rueda no da pasos | INICIAL | TECH_SPEC §8.4 | Asistente | 2026-12-26 |
| B4-D36 | Hasta dónde se oye lo que pasa | Lo que se grita o se nota (agarrar, macerar, rescatar, derribar, una habilidad, una tarea completada) llega a 12 m, como esprintar. Lo discreto (saltar, el Camuflaje, el fusible, la palanca, la trampilla, un interruptor, un mueble que se abre o se cierra) a 6 m, como andar; saltar agachado, a 2 m. Un objeto que cae, a 6 m, o a 12 m si es de metal o vajilla (`B3-D72`). El chef aturdido, a 12 m. Una trampa que salta, a 12 m, y el chef la oye desde cualquier sitio (`B3-D87`). En todo el mapa: el cierre de la salida, el resultado y, si algún día suena, el rugido de tripas (`B4-D37`). La tarea completada solo se oye cerca para no decirle al chef dónde mirar desde lejos. Rescatar y la trampilla no suenan por ahora (`B4-D37`). Con las Palomitas chivatas, el chef oye desde cualquier sitio cada tarea completada | INICIAL | GDD §9 y §11.2 | Asistente | 2026-12-26 |
| B4-D37 | Sonidos elegidos | El autor eligió la música, 19 efectos de OpenGameArt en #194 y 8 más en #196, seis de ellos hechos con código. No suenan por ahora: rescatado, el rugido de tripas (hambre y hambre voraz), Rodar, la trampilla, el reinicio de los interruptores, la alarma de salida y el aviso del último superviviente. Más adelante se revisarán | CERRADA | GDD §11.2 | Autor | 2026-12-26 |
| B4-D38 | Capas sobre la música elegida | La tensión y el hambre siguen siendo provisionales, hechas con código al tempo de la pieza (119,3 pulsaciones por minuto) y con notas de su tono, que es do: sol y do | INICIAL | TECH_SPEC §8.4 | Asistente | 2026-12-26 |
| B4-D39 | Muebles de la cocina | KayKit: Restaurant Bits, de Kay Lousberg (CC0), elegido por el autor en la #185 | CERRADA | GDD §10.3 | Autor | 2026-12-26 |
| B4-D40 | Aspecto de las zonas | Los muebles que el paquete trae enteros son sus modelos, y cada uno llena su colisión, que no cambia. Los que no trae (estanterías, mesas con mantel, taquillas, banco, escritorio, contenedores, cubo, roca, maceta, puerta de la salida, marcos, lámparas, cuadros y relojes) se hacen en Blender con sus mismos colores; el autor los aprobó el 28 de diciembre (#185). Las mesas llevan mantel hasta el suelo porque las del paquete están abiertas por debajo y no llenarían su colisión. Las puertas llevan un marco de madera, y los huecos para ingredientes, uno amarillo. Suelos y muros se dibujan con un shader, con un aspecto por zona, y cada cara de un muro lleva el de la zona desde la que se ve. Las campanas, los armarios altos y las lámparas, que cuelgan a 3,05 m para que el chef pase por debajo también desde el escenario, paran a los jugadores: saltando desde una encimera la cabeza llega casi al techo. Lo que no tiene colisión está pegado a una superficie y sobresale menos de 13 cm, también los marcos, salvo las cuatro luces de encima de la salida | INICIAL | GDD §10.3 | Asistente | 2026-12-27 |
| B4-D41 | Luz de la cocina | Precalculada con `LightmapGI` y una herramienta que la repite sin tocar el editor a mano. Lo que la Seta puede imitar se ilumina como los personajes, para que no se la distinga. Al almacén le quedan cinco luces casi apagadas | INICIAL | TECH_SPEC §11.2 | Asistente | 2026-12-26 |
| B4-D42 | Aspecto de los objetos de las tareas | Hechos en Blender con los colores de la cocina, y cada tarea con el suyo: panel de fusibles gris, rejilla con barras naranjas, montacargas y palancas azules, interruptores amarillos. El pomo de la palanca y el botón del interruptor, que se usan con las manos, son rojos | INICIAL | GDD §10.3 | Asistente | 2026-12-26 |
| B4-D43 | Sonidos sin candidatos | El error de la interfaz entró en el juego después de que el autor eligiera los sonidos. Calla, como los que dejó sin sonido, hasta que oiga opciones. También callan los objetos al caer, los platos al romperse, los muebles al abrirse y cerrarse, el plato listo, el chef al comer y al quedar aturdido, y la trampa al saltar y al soltar a alguien, que tienen opciones en la #279 | INICIAL | GDD §11.2 | Asistente | 2026-12-26 |
| B4-D44 | Postura agachada | Los ingredientes van en cuclillas, casi a ras de suelo, con las piernas abiertas y los brazos apoyando. El chef también tiene su animación. El modelo no se aplasta | CERRADA | GDD §10.2, CONTENIDO §2 | Autor | 2026-12-29 |
| B4-D45 | Sonidos y modelos del hito | [C] Los de ese apartado. Los sonidos callan hasta que el autor elija, y los modelos son formas provisionales | A CONFIRMAR | CONTENIDO §13.5 | Asistente | 2026-12-29 |
| B4-D46 | Detalles de la postura agachada | Provisional, hecha con código sobre las animaciones que ya había (`SquatPose`, una por personaje), hasta que el autor diga si se hace en Blender. Como el cuerpo es rígido y mide casi lo mismo que el personaje entero, se inclina hacia delante hasta caber bajo el dintel. La Seta se cala el sombrero, y a la Zanahoria se le pliegan las hojas, que son lo único que se aplasta. El chef va encorvado, con las manos libres, y su gorro sobresale unos 20 cm de su cuerpo de juego | A CONFIRMAR | TECH_SPEC §5.11 | Asistente | 2026-12-29 |
| B4-D47 | Detalles de la vista propia | Tras rodar se endereza con el cuerpo, en 0,2 s, y lo que lleva en la mano gira con ella. Solo gira la cámara, y con ella de qué lado llegan los sonidos: la linterna, su voz y hacia dónde mira el jugador no cambian. La cabeza propia no se ve ni da sombra, y en los ingredientes eso es todo el cuerpo menos brazos y piernas. De pie, la vista se mueve con los pasos, pero no se queda inclinada con las posturas que duran, como correr o ir a cuatro patas. Una pared para la cámara a 9 cm. Se usa lo que hay en el centro de la vista, si las reglas también llegan desde los ojos fijos. Con la tecla mantenida, el balanceo del cuerpo no suelta lo que se usa. El brazo que lleva algo se estira hasta ello, y su dueño lo ve más lejos y delante de las paredes. Disfrazada, la Seta ve desde el sitio fijo | INICIAL | TECH_SPEC §5.11 | Asistente | 2026-12-29 |
| B4-D48 | Aspecto del veterano | Una cebolla morada con bastón, barba y bigote blancos, gafas antiguas y marcas de la edad: la piel se le cae y enseña la primera capa. En reposo respira y a veces mira a los lados, cierra y abre su armario con la mano, y se pone contento al entregarle una misión. Al salir, la mano acompaña la puerta casi hasta el final, y un empujoncito abre el resto. Arriba tiene el cuello seco, con tallos rotos y un brote. Todo eso lo pidió el autor, que aprobó el resultado con su armario nuevo (#321). El morado, además, evita confundirla con la Patata. Del asistente: lleva zapatillas de casa y le queda un diente, y su armario es viejo y torcido, con la puerta verde en arco, un cajón que no cierra y sus cosas dentro. La puerta del armario gira con un hueso de su esqueleto, para que la mano no la suelte. Mide como los ingredientes, y con otro tamaño que no sea el 65 % la mano no cae justo en el tirador | INICIAL | GDD §7.9, TECH_SPEC §5.17 | Autor | 2026-12-31 |

## Bloque 5 · Técnica

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B5-D01 | Lenguaje | GDScript con tipado estático; sin C# | CERRADA | TECH_SPEC §1 | Autor | 2026-12-18 |
| B5-D02 | Dimensión | 3D en primera persona | CERRADA | TECH_SPEC §1 | Autor | 2026-12-18 |
| B5-D03 | Motor | Godot 4.7.2-stable, edición estándar | CERRADA | TECH_SPEC §2 | Autor | 2026-12-18 |
| B5-D04 | Steam | GodotSteam GDExtension 4.24, de Codeberg. 4.23.2 aprobada como plan B si falla en M0 | CERRADA | TECH_SPEC §2 | Autor | 2026-12-18 |
| B5-D05 | Render | Forward+. Cambiarlo exige `decision-change`, también si M0 no cumple | CERRADA | TECH_SPEC §1 | Autor | 2026-12-18 |
| B5-D06 | Física | Jolt. Comprobado en M0 | INICIAL | TECH_SPEC §1 | Asistente | 2026-12-22 |
| B5-D07 | Sistema | Windows de 64 bits | CERRADA | TECH_SPEC §1 | Autor | 2026-12-18 |
| B5-D08 | FPS | 120 a 1080p. Cambiarlo exige `decision-change`, también si M0 no cumple | CERRADA | TECH_SPEC §11.1 | Autor | 2026-12-18 |
| B5-D09 | PC de referencia | Clase RTX 3060, 6-8 núcleos, 16 GB | CERRADA | TECH_SPEC §11.1 | Autor | 2026-12-18 |
| B5-D10 | Recursos | 2 GB RAM, 2 GB VRAM, 1 GB instalado | INICIAL | TECH_SPEC §11.1 | Autor | 2026-12-18 |
| B5-D11 | Modelo de red | Anfitrión autoritativo, sin servidores | CERRADA | TECH_SPEC §7 | Autor | 2026-12-18 |
| B5-D12 | Desconexión | Ver B2-D19; sin reconexión ni migración | CERRADA | GDD §3.4 | Autor | 2026-12-18 |
| B5-D13 | Voz | Voz de Steam, reproducida en 3D. **Modificada por B5-D16** | CERRADA | TECH_SPEC §8.1 | Autor | 2026-12-18 |
| B5-D14 | Prototipo técnico | Aprobado como M0 | CERRADA | TECH_SPEC §12 | Autor | 2026-12-18 |
| B5-D15 | Godot 4.8 | No se migra durante el MVP. Reconsiderado al cerrar M5: seguimos en la 4.7.2, porque nada de lo que falta necesita la 4.8, y cambiar obligaría a repetir las pruebas de Steam, voz y red. Se vuelve a mirar después de la v1.0, o antes si un fallo de la 4.7 nos bloquea | INICIAL | TECH_SPEC §2 | Asistente | 2026-12-22 |
| B5-D16 | Implementación de la voz | API de voz de GodotSteam y reproducción propia, sin GodotSteamKit | INICIAL | TECH_SPEC §8.1 | Asistente | 2026-12-22 |
| B5-D17 | Transporte de la voz | Canal no fiable a través del anfitrión, que filtra por distancia | INICIAL | TECH_SPEC §8.1 | Asistente | 2026-12-22 |
| B5-D18 | Sincronización | 30 envíos por segundo, 100 ms de interpolación, hasta 150 ms de latencia. El orden se comprueba por jugador. El límite de velocidad cuenta la habilidad activa y los empujones | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-22 |
| B5-D19 | Atenuación y oclusión | De 0 a −30 dB en línea recta; filtro de 1500 Hz tras un muro | INICIAL | TECH_SPEC §8.2 | Asistente | 2026-12-22 |
| B5-D20 | Suelo de rendimiento | 60 FPS en clase GTX 1650, 1080p y calidad Baja | INICIAL | TECH_SPEC §11.1 | Asistente | 2026-12-22 |
| B5-D21 | Versión en la sala | Solo se unen builds iguales | INICIAL | TECH_SPEC §7.2 | Asistente | 2026-12-22 |
| B5-D22 | AppID | 480 hasta M9; después, propio | INICIAL | TECH_SPEC §13 | Asistente | 2026-12-22 |
| B5-D23 | Medir en el PC del autor | 5 ms por fotograma, como margen inicial frente a la RTX 3060 | INICIAL | TECH_SPEC §11.1 | Autor | 2026-12-22 |
| B5-D24 | Plataformas de GodotSteam | Solo las librerías de Windows y Linux de 64 bits | INICIAL | TECH_SPEC §2 | Asistente | 2026-12-22 |
| B5-D25 | Cuándo no se inicia Steam | Sin ventana o con `--no-steam` | INICIAL | TECH_SPEC §4 | Asistente | 2026-12-22 |
| B5-D26 | Detectar una desconexión | Señal de vida propia, diez veces por `disconnect_timeout` | INICIAL | TECH_SPEC §7.5 | Asistente | 2026-12-22 |
| B5-D27 | Mensajes entre clientes | Desactivados: todo pasa por el anfitrión | INICIAL | TECH_SPEC §7.3 | Asistente | 2026-12-22 |
| B5-D28 | Escena principal | El menú. La sala de rendimiento se abre con `--measure` | INICIAL | TECH_SPEC §13 | Asistente | 2026-12-22 |
| B5-D29 | Sala de Steam | Solo para amigos e invitados. Su código es el identificador de Steam | INICIAL | TECH_SPEC §7.2 | Asistente | 2026-12-22 |
| B5-D30 | Partidas pequeñas al probar | `debug_allow_small_matches` está activo en las compilaciones de depuración | INICIAL | GDD §2.2 | Asistente | 2026-12-22 |
| B5-D31 | Mensajes del movimiento | En un nodo de la sesión, no en la escena del jugador | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-22 |
| B5-D32 | Detalles de la voz | Paquetes de 50 ms, umbral de −45 dB, 0,1 s de espera; el modo se elige en la sala hasta que haya ajustes | INICIAL | TECH_SPEC §8.1 | Asistente | 2026-12-22 |
| B5-D33 | Espera a que todos carguen | Se puede mirar, pero no moverse, con un aviso en pantalla. `load_timeout` no se aplica al anfitrión | INICIAL | TECH_SPEC §7.5 | Asistente | 2026-12-23 |
| B5-D34 | Validación de la altura | Un salto desde el último apoyo, con 0,25 s de margen por retraso. Cada mensaje lleva el último sitio donde el jugador estuvo apoyado. No se puede estar dentro de algo sólido, ni apoyado a más de 2,2 m. Las correcciones devuelven al último apoyo, y hasta verlo ahí no se acepta nada más | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-23 |
| B5-D35 | Estado de la linterna en red | Viaja en cada mensaje de movimiento | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-23 |
| B5-D36 | Saltos fingidos por un cliente modificado | Se aceptan como límite conocido: nunca pasa de un salto sobre un apoyo de verdad, pero puede parecer que flota ahí | CERRADA | TECH_SPEC §7.4 | Autor | 2026-12-23 |
| B5-D37 | Choque entre chef e ingredientes | Cada máquina aparta a su jugador, en horizontal, a 10 m/s como máximo. Nadie se queda sobre la cabeza de otro | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-24 |
| B5-D38 | Final y vuelta a la sala | La sesión sigue abierta entre partidas y la sala vuelve a admitir jugadores. En los resultados nadie se mueve | INICIAL | TECH_SPEC §7.5 | Asistente | 2026-12-24 |
| B5-D39 | Voz de los espectadores en red | El anfitrión decide quién es espectador. Cada uno envía a quién sigue, y así recibe lo que oye ese jugador | INICIAL | TECH_SPEC §8.1 | Asistente | 2026-12-24 |
| B5-D40 | Corrección del reloj de los demás | Al cambiar la estimación, el otro jugador se ve como mucho un 10 % más rápido o más lento hasta corregirla. Una diferencia de más de 0,1 s se corrige de golpe | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-24 |
| B5-D41 | Cortes breves de conexión | Tras un corte de hasta unos 0,2 s, el otro jugador sigue desde donde se paró, un 10 % más rápido, hasta recuperar el retraso. A cambio, durante ese segundo se le ve hasta 0,1 s más tarde, y un agarre que parecía bueno puede fallar | INICIAL | TECH_SPEC §7.4 | Autor | 2026-12-24 |
| B5-D42 | `.exe` de las versiones de prueba | La plantilla oficial de Godot sin modificar, igual en todas las versiones, para que Smart App Control la bloquee menos (#136). El de la tienda y su firma se deciden antes de M9 | CERRADA | TECH_SPEC §13 | Autor | 2026-12-25 |
| B5-D43 | Carga de la partida | Por piezas, unas pocas en cada fotograma, con la sala a la vista hasta que termina. No en otro hilo: en Godot 4.7.2 una de cada veinte cargas de la partida no terminaba nunca. Si la sesión acaba mientras carga, se vuelve al menú en el acto y lo cargado se descarta. El menú y la sala, que son pequeños, se cargan como antes. Mientras carga, la sala lo dice y no deja cambiar nada, salvo salir (#159) | INICIAL | TECH_SPEC §7.5 | Asistente | 2026-12-25 |

## Bloque 6 · Arquitectura

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B6-D01 | Carpetas | Híbridas, por funcionalidad | CERRADA | TECH_SPEC §3 | Autor | 2026-12-18 |
| B6-D02 | Nombres | Guía oficial de GDScript | CERRADA | CODING_GUIDELINES §1 | Autor | 2026-12-18 |
| B6-D03 | Comunicación | Señales locales y un EventBus | CERRADA | TECH_SPEC §6 | Autor | 2026-12-18 |
| B6-D04 | Autoloads | Seis, lista cerrada | CERRADA | TECH_SPEC §4 | Autor | 2026-12-18 |
| B6-D05 | Estados | Un nodo por estado | CERRADA | TECH_SPEC §5.3 | Autor | 2026-12-18 |
| B6-D06 | Personajes | Escena base y habilidades como nodos | CERRADA | TECH_SPEC §5.2 | Autor | 2026-12-18 |
| B6-D07 | Datos | Recursos .tres tipados | CERRADA | GDD An. A | Autor | 2026-12-18 |
| B6-D08 | Autoridad | El anfitrión, las reglas; cada cliente, su movimiento | CERRADA | TECH_SPEC §7.3 | Autor | 2026-12-18 |
| B6-D09 | Nivel | Subescenas por zona y marcadores por grupo | CERRADA | TECH_SPEC §5.4 | Autor | 2026-12-18 |
| B6-D10 | Interacción | Interactable y rayo corto | CERRADA | TECH_SPEC §5.5 | Autor | 2026-12-18 |
| B6-D11 | Colisiones | Capas con nombre y tabla fija | CERRADA | TECH_SPEC §10 | Autor | 2026-12-18 |
| B6-D12 | Flujo | Menú, sala, partida, resultados, sala | CERRADA | GDD §8.4 | Autor | 2026-12-18 |
| B6-D13 | Árbol y reglas de código | Aprobados. **Nombres modificados por B6-D15** | CERRADA | TECH_SPEC §3 | Autor | 2026-12-18 |
| B6-D14 | Ajustes del jugador | En GameConfig | CERRADA | TECH_SPEC §4 | Autor | 2026-12-18 |
| B6-D15 | Carpetas en inglés | Se traducen las que estaban en español y se añaden addons/, docs/, art_source/ y _candidates/ | INICIAL | TECH_SPEC §3 | Asistente | 2026-12-22 |
| B6-D16 | RPC e Interactable | Interactable no declara RPC. `Interactor` pide, y los nodos de network/ envían la petición y avisan a todos | INICIAL | TECH_SPEC §7.3 | Asistente | 2026-12-22 |
| B6-D17 | Nombres de RPC | request_, notify_ y sync_ | INICIAL | TECH_SPEC §7.3 | Asistente | 2026-12-22 |
| B6-D18 | Tabla de capas | Seis capas; se separan muros y muebles | INICIAL | TECH_SPEC §10 | Asistente | 2026-12-22 |
| B6-D19 | Eventos del EventBus | Lista inicial | INICIAL | TECH_SPEC §6 | Asistente | 2026-12-22 |
| B6-D20 | Reglas puras | La lógica de juego va en clases sin nodos ni red | INICIAL | TECH_SPEC §5.1 | Asistente | 2026-12-22 |
| B6-D21 | Entorno del agente | `.claude/` (hooks, skills y revisor) y `tools/` (verificación, capturas e instancias) | CERRADA | TECH_SPEC §3 | Autor | 2026-12-22 |
| B6-D22 | Herramientas de Python | uv instala las versiones fijadas en `tools/uv.lock`. `builds/` guarda lo generado | INICIAL | TECH_SPEC §2 | Asistente | 2026-12-22 |
| B6-D23 | Comprobación de la interacción | El cliente envía el punto apuntado, y el anfitrión mide desde la última posición recibida. Margen por retraso: lo que corre el personaje en 0,1 s más un envío. El progreso empieza al confirmar el anfitrión | INICIAL | TECH_SPEC §5.5 | Asistente | 2026-12-23 |
| B6-D24 | Motivos de eliminación | `captures`, `marinated`, `nobody_free` y `disconnected` | INICIAL | TECH_SPEC §6 | Asistente | 2026-12-23 |
| B6-D25 | Comprobación del agarre | El PC del chef elige el objetivo con el alcance exacto y lo envía con su mirada. El anfitrión lo comprueba con `grab_latency_margin` más de alcance; el ángulo y la altura no tienen margen | INICIAL | TECH_SPEC §5.5 | Asistente | 2026-12-24 |
| B6-D26 | Cuerpo del capturado | Cada máquina lo coloca a partir del chef que muestra, sin mensajes de posición. Con un muro delante se acerca al chef | INICIAL | TECH_SPEC §7.4 | Asistente | 2026-12-24 |
| B6-D27 | Tareas en red | El anfitrión sortea un número al empezar y cada máquina coloca las tareas con él. `TaskLink` es el único con RPC, y cada tarea es una escena `TaskObject`. Los servicios de la partida cuelgan de `MatchServices` | INICIAL | TECH_SPEC §5.6 | Asistente | 2026-12-24 |
| B6-D28 | Objetos en la mano y en el aire | Cada máquina coloca el activo en la mano de quien lo lleva y calcula el vuelo de lo lanzado. El anfitrión decide quién coge, qué se suelta, cuánto se ha cargado y dónde cae | INICIAL | TECH_SPEC §5.12 | Asistente | 2026-12-29 |
| B6-D29 | Habilidades en red | `AbilityLink` es el único con RPC y cuelga de `MatchServices`. Cada habilidad es un componente `Ability` de `abilities/`: el anfitrión elige con `choose` y todas las máquinas lo aplican con `start` | INICIAL | TECH_SPEC §5.10 | Asistente | 2026-12-24 |
| B6-D30 | Embestida y empujones en red | Quien embiste y quien es empujado mueven su propio cuerpo cuando les llega el aviso del anfitrión. Los metros autorizados se gastan una sola vez y caducan. El anfitrión reconoce la embestida por su velocidad y decide a quién ha empujado | INICIAL | TECH_SPEC §5.10, §7.4 | Asistente | 2026-12-24 |
| B6-D31 | Datos del hito | Los nombres de `CONTENIDO.md` §14, y las carpetas `data/items/`, `data/missions/` y `data/recipes/` | INICIAL | CONTENIDO §14 | Asistente | 2026-12-29 |

## Bloque 7 · Sistemas transversales e interfaz

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B7-D01 | Guardado | Solo ajustes, en un archivo con versión | CERRADA | TECH_SPEC §9.1 | Autor | 2026-12-18 |
| B7-D02 | Controles | Teclado y ratón, con remapeo completo | CERRADA | TECH_SPEC §9.2 | Autor | 2026-12-18 |
| B7-D03 | Idiomas | Español e inglés, desde tablas | CERRADA | TECH_SPEC §9.3 | Autor | 2026-12-18 |
| B7-D04 | Buses | Master, Música, Efectos, Voz e Interfaz | CERRADA | TECH_SPEC §8.3 | Autor | 2026-12-18 |
| B7-D05 | Modos de micrófono | Abierto con umbral (por defecto) o pulsar para hablar | CERRADA | GDD §9 | Autor | 2026-12-18 |
| B7-D06 | Interfaz | HUD minimalista, un Theme, sin pausa. Con huecos de objetos (`B7-D29`). También el progreso al liberarse y las ventajas activas | CERRADA | GDD §8.2 | Autor | 2026-12-18 |
| B7-D07 | Avisos del último superviviente | Aviso, cuenta atrás y pulso al ser revelado | CERRADA | GDD §8.2 | Autor | 2026-12-18 |
| B7-D08 | Espectador | Sigue a jugadores vivos | CERRADA | GDD §8.5 | Autor | 2026-12-18 |
| B7-D09 | Voz de los eliminados | No los oyen los activos | CERRADA | GDD §8.5 | Autor | 2026-12-18 |
| B7-D10 | Teclas por defecto | Tabla completa; E y Q compartidas entre roles. Los objetos usan el ratón, la G, del 1 al 5 y la rueda, que solo vale para lo que no se mantiene. La Seta elige su disfraz en una rueda, sin teclas propias (`B3-D108`). La R es la del Disfraz del chef | INICIAL | TECH_SPEC §9.2 | Asistente | 2026-12-22 |
| B7-D11 | Pantalla de sala | Lista, preferencia de chef, ingredientes, Listo, invitar y expulsar | INICIAL | GDD §8.4 | Asistente | 2026-12-22 |
| B7-D12 | Pantalla de resultados | Una fila por jugador, con desenlace y victoria | INICIAL | GDD §8.4 | Asistente | 2026-12-22 |
| B7-D13 | Lista de ajustes | Ver tabla | INICIAL | GDD §8.4 | Asistente | 2026-12-22 |
| B7-D14 | Silenciar jugadores | Volumen y silencio por persona | INICIAL | GDD §8.4 | Asistente | 2026-12-22 |
| B7-D15 | Voz entre espectadores | Se oyen entre sí | INICIAL | GDD §8.5 | Asistente | 2026-12-22 |
| B7-D16 | Detalles de los resultados | Cada fila dice el jugador, su personaje, cómo acabó y si gana, con los ganadores en verde. Si se va el chef, solo se dice el motivo | INICIAL | GDD §8.4 | Asistente | 2026-12-24 |
| B7-D17 | Orden del espectador | Empieza por el primer jugador en juego, en el orden de llegada a la sala, y pasa al siguiente si ese deja la partida | INICIAL | GDD §8.5 | Asistente | 2026-12-24 |
| B7-D18 | Indicador de la habilidad | Abajo a la derecha: la tecla y el nombre o, mientras espera, los segundos que faltan | INICIAL | GDD §8.2 | Asistente | 2026-12-24 |
| B7-D19 | Detalles de la pantalla de sala | Quien es expulsado no puede volver a esa sala, pero sí a otra. Los nombres de más de 16 letras se recortan. El botón de empezar dice cuántos jugadores faltan o quién no está listo | INICIAL | GDD §8.4, TECH_SPEC §7.2 | Asistente | 2026-12-24 |
| B7-D20 | Detalles del menú en partida | El volumen de cada jugador va de 0 a 100 % y no se puede subir más. Los volúmenes y los silencios se olvidan al salir de la sesión, y también los de quien sale y vuelve a entrar. Con el micrófono silenciado, la tecla de hablar tampoco envía nada. Con los resultados en pantalla no hay menú, solo el botón de abandonar, y el anfitrión recibe el mismo aviso. El icono del micrófono se ve tenue mientras espera la tecla de hablar, se dibuja con código y también está en la sala y para los espectadores, que siguen hablando entre ellos | INICIAL | GDD §8.2, §8.4, TECH_SPEC §8.3 | Asistente | 2026-12-24 |
| B7-D21 | Tarjetas de rol | La tarjeta no retrasa la partida: cuando han cargado todos, la partida empieza detrás y la tarjeta se cierra con Intro o sola a los 10 s. Ninguna tecla de juego la cierra, para que nadie la pierda sin leerla. Quien está fuera de la partida no la ve | INICIAL | GDD §8.3, §8.5, TECH_SPEC §9.2 | Asistente | 2026-12-24 |
| B7-D22 | Detalles de los ajustes | Se empieza a pantalla completa, con el idioma de Steam o del sistema y sin límite de FPS. Modos: ventana, pantalla completa y exclusiva. La resolución solo cambia el tamaño de la ventana. Un archivo dañado o de otra versión se guarda aparte y se usan los valores por defecto | INICIAL | TECH_SPEC §9.1 | Asistente | 2026-12-26 |
| B7-D23 | Elegir el micrófono | En los ajustes de voz de Steam, que se abren desde los del juego. La voz la graba Steam (`B5-D16`) y no deja que el juego elija el dispositivo | INICIAL | GDD §8.4, TECH_SPEC §8.1 | Asistente | 2026-12-26 |
| B7-D24 | Cambiar las teclas | Dos acciones del mismo rol pueden acabar con la misma tecla: se avisa en las dos, y no se impide ni se intercambian. Esc no se puede dar a nada y cancela la espera. Tampoco valen las teclas del sistema, de volumen y multimedia. Una tecla que solo pone un acento se nombra por la de al lado («Junto a Ñ»). Por defecto, agacharse se mantiene | INICIAL | TECH_SPEC §9.2 | Asistente | 2026-12-26 |
| B7-D25 | Aspecto de la interfaz | Los colores de `B4-D17`: paneles azul noche con borde crema, tomate para lo principal, azul claro para lo demás y amarillo para títulos y lo elegido. Fuente: `B7-D27`. Fondo de mantel a cuadros en los menús. La resistencia es una barra abajo en el centro | INICIAL | TECH_SPEC §9.4 | Asistente | 2026-12-26 |
| B7-D26 | Créditos | Firma «el equipo de Eat your friends!», sin nombres de personas, hasta que el autor diga otra cosa. Debajo, todo lo de `CREDITS.md` y los textos de las licencias | INICIAL | GDD §8.4, CODING_GUIDELINES §10.3 | Asistente | 2026-12-26 |
| B7-D27 | Fuente de la interfaz | Grandstander, de Tyler Finck (OFL), entre tres opciones | CERRADA | TECH_SPEC §9.4 | Autor | 2026-12-27 |
| B7-D28 | Tarjetas de rol nuevas | Los dos textos de ese apartado, también en «Cómo se juega» | INICIAL | GDD §8.3 | Asistente | 2026-12-29 |
| B7-D29 | Huecos en el HUD | Una línea por hueco abajo a la derecha, con su número y el nombre del objeto. La del activo va en verde. Encima, la barra de la carga, solo mientras se carga | INICIAL | GDD §8.2 | Asistente | 2026-12-29 |

## Bloque 8 · Control de versiones

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B8-D01 | Alojamiento | GitHub, privado | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-18 |
| B8-D02 | Ramas | main estable y una rama por tarea | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-18 |
| B8-D03 | Commits | Conventional Commits en inglés | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-18 |
| B8-D04 | Archivos pesados | Git LFS | CERRADA | CODING_GUIDELINES §5.2 | Autor | 2026-12-18 |
| B8-D05 | CI | Formato, lint y pruebas, obligatorias para fusionar. **Aprobación modificada por B8-D13** | CERRADA | CODING_GUIDELINES §6 | Autor | 2026-12-18 |
| B8-D06 | Tareas | Una issue por tarea, con criterios | CERRADA | CODING_GUIDELINES §8 | Autor | 2026-12-18 |
| B8-D07 | Versiones | SemVer 0.x por hito; subida manual | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-18 |
| B8-D08 | Paralelismo | Como mucho, un PR en revisión y una issue en desarrollo que no dependa de él ni comparta sus escenas, cada una en su copia | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-27 |
| B8-D09 | Origen de GodotSteam | Repositorio oficial en Codeberg | CERRADA | TECH_SPEC §2 | Autor | 2026-12-18 |
| B8-D10 | Extensiones de LFS | Lista cerrada; 50 MB por archivo | INICIAL | CODING_GUIDELINES §5.2 | Asistente | 2026-12-22 |
| B8-D11 | Plantillas | task, decision-change, question, bug y PR | INICIAL | CODING_GUIDELINES §8 | Asistente | 2026-12-22 |
| B8-D12 | Archivos versionados | Incluye .uid, .import y addons/ | INICIAL | CODING_GUIDELINES §5.1 | Asistente | 2026-12-22 |
| B8-D13 | Fusión | La hace un agente revisor distinto de quien escribe, con CI en verde. **Excepciones modificadas por B8-D16** | CERRADA | CODING_GUIDELINES §9.5 | Autor | 2026-12-22 |
| B8-D14 | Quién fusiona las excepciones | El autor, a mano, en la web de GitHub. **Sustituida por B8-D16** | CERRADA | CODING_GUIDELINES §9.5 | Autor | 2026-12-22 |
| B8-D15 | Protección de main | Solo barreras locales, sin plan de pago de GitHub | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-22 |
| B8-D16 | Trabajo sin supervisión | El revisor fusiona todos los PR. Solo la barrera de fusión, los hooks y la CI exigen dos revisiones independientes. Solo impiden fusionar los problemas graves: lo que impide jugar o estropearía casi todas las partidas. Los menores se anotan si se notan jugando. El revisor no repite `verify.py`, y en `main` no se repiten las pruebas. Un PR se aparta tras cinco rondas rechazadas. Lo que solo decide el autor se pregunta en una issue, sin detener la sesión | CERRADA | CODING_GUIDELINES §6 y §9.5 | Autor | 2026-12-30 |
| B8-D17 | Permisos | Modo automático de Claude Code, sin reglas que pregunten. La autorización para fusionar está en los ajustes personales del autor | CERRADA | CODING_GUIDELINES §9.5 | Autor | 2026-12-22 |
| B8-D18 | Qué se deniega siempre | El push a `main`, el push forzado, saltarse los hooks, `gh pr merge` y borrar el repositorio. Del resto decide el modo automático | INICIAL | CODING_GUIDELINES §9.5 | Asistente | 2026-12-22 |
| B8-D19 | Límites del hook de comandos | Se aceptan como límite conocido: hay formas de escribir un comando que no reconoce | CERRADA | CODING_GUIDELINES §5 | Autor | 2026-12-23 |

## Bloque 9 · Pruebas y calidad

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B9-D01 | Framework | gdUnit4 6.2.3, con gdtoolkit 4.8.0. Comprobados en M0 con Godot 4.7.2 | INICIAL | TECH_SPEC §2 | Autor | 2026-12-22 |
| B9-D02 | Cobertura | Pocas pruebas automáticas: solo de lo frágil o de lo que es muy probable que falle e impida jugar. Lo demás, jugando. El tope de 100 lo pone el asistente y es INICIAL | CERRADA | CODING_GUIDELINES §7 | Autor | 2026-12-30 |
| B9-D03 | Pruebas de red | Transporte local; Steam real en hitos | CERRADA | TECH_SPEC §7.1 | Autor | 2026-12-18 |
| B9-D04 | Definición de terminado | Seis comprobaciones. **Ampliada a siete por B9-D07.** La quinta ya no pide probar con instancias locales, sino no añadir pruebas ni protecciones de más. Quien escribe el PR comprueba todas; solo impide fusionar lo que B8-D16 considera grave | CERRADA | CODING_GUIDELINES §9.1 y §9.5 | Autor | 2026-12-30 |
| B9-D05 | Playtests | Con amigos al cierre de cada hito, desde M2 (ver B2-D22). **Excepciones del autor, solo para estos hitos:** una partida con la 0.4.0 vale para M2 y M3 (#111), y la del 2026-12-25, para M4 y M5 (#165) | CERRADA | GDD §12 | Autor | 2026-12-18 |
| B9-D06 | Rendimiento | Escena de referencia en cada hito | CERRADA | TECH_SPEC §11.3 | Autor | 2026-12-18 |
| B9-D07 | Séptima comprobación | Todo asset nuevo, con ficha y en CREDITS.md | CERRADA | CODING_GUIDELINES §9.1 | Autor | 2026-12-22 |
| B9-D08 | Formato de criterios | GIVEN / WHEN / THEN con valores medibles | INICIAL | CODING_GUIDELINES §8 | Asistente | 2026-12-22 |
| B9-D09 | Plantilla de playtest | Tabla por partida y preguntas del hito | INICIAL | CODING_GUIDELINES §9.4 | Asistente | 2026-12-22 |
| B9-D10 | Avisos de GDScript | Los activos por defecto y los de tipado cuentan como errores, salvo `inferred_declaration` | INICIAL | CODING_GUIDELINES §6 | Asistente | 2026-12-22 |
| B9-D11 | Avisos inevitables del motor | Lista corta de ignorados, con versión y motivo; la comprobación no se relaja | CERRADA | CODING_GUIDELINES §6 | Autor | 2026-12-22 |
| B9-D12 | Mentalidad | Es un juego casual: los fallos son normales, se encuentran jugando y se arreglan cuando molestan. En cada issue, solo `verify.py`. Las partidas con 5 instancias, el rendimiento y las capturas, una vez al cerrar el hito | CERRADA | CODING_GUIDELINES §7 | Autor | 2026-12-30 |
| B9-D13 | Tramposos | No se prueba ni se blinda nada contra tramposos ni clientes modificados. El anfitrión sigue decidiendo las reglas, para que todos vean lo mismo | CERRADA | CODING_GUIDELINES §2 y §7, TECH_SPEC §7.3 | Autor | 2026-12-30 |

## Bloque 10 · Documentación

| ID | Decisión | Valor | Estado | Documento | Decide | Fecha |
|---|---|---|---|---|---|---|
| B10-D01 | Registro | Un único DECISIONS.md con IDs fijos | CERRADA | DECISIONS | Autor | 2026-12-18 |
| B10-D02 | Ubicación | docs/ y CLAUDE.md en la raíz | CERRADA | CLAUDE | Autor | 2026-12-18 |
| B10-D03 | Cambios | El agente propone, el autor aprueba | CERRADA | CODING_GUIDELINES §9.3 | Autor | 2026-12-18 |
| B10-D04 | Ambigüedad | Lo menor se decide y se anota; lo demás se pregunta | CERRADA | CLAUDE | Autor | 2026-12-18 |
| B10-D05 | Idiomas de trabajo | Código en inglés, documentos en español | CERRADA | CODING_GUIDELINES §4 | Autor | 2026-12-18 |
| B10-D06 | Glosario | Nombres oficiales en inglés | INICIAL | CODING_GUIDELINES §3 | Asistente | 2026-12-22 |
| B10-D07 | Prioridad entre documentos | DECISIONS, después GDD o TECH_SPEC, después CODING_GUIDELINES | INICIAL | CLAUDE | Asistente | 2026-12-22 |

## Contradicciones resueltas al redactar

| Contradicción | Resolución |
|---|---|
| El chef tenía un «cono de visión» de 120° y 20 m, pero es una persona y no hay IA que detecte | Es su campo de visión y un límite para el nivel (B3-D28) |
| Los identificadores van en inglés, pero el árbol aprobado tenía carpetas en español | Carpetas en inglés (B6-D15) |
| Los playtests por Steam son en cada hito, pero la sala y la voz llegaban en M5 | Sala mínima y voz básica en M0 (B2-D22) |
| Los RPC solo pueden ir en dos carpetas, e Interactable está en otra | Interactable no declara RPC (B6-D16) |
| La música avisa de que el chef está cerca, y el chef también la oiría | La capa de tensión es solo para los ingredientes, y se reduce si el chef va agachado (B4-D15) |
| `SteamVoice` se daba por incluido en GodotSteam y con sonido 3D | Es de otro addon y no es posicional. Se usa la API directamente (B5-D16) |
| El Olfato no atravesaba paredes: solo revelaba lo que ya se ve | Atraviesa muebles y disfraces, no muros (B3-D37) |
| Dos ingredientes escondidos tras cerrarse la salida podían alargar la partida sin fin | Revelado periódico (B3-D25) |

## Historial de cambios

| Fecha | ID | Antes | Después | Motivo |
|---|---|---|---|---|
| 2026-12-18 | B5-D04 | GodotSteam 4.23.2 | 4.24 | Versión vigente en la tienda oficial |
| 2026-12-22 | B5-D13 | Nodo SteamVoice | API de voz y reproducción propia (B5-D16) | El nodo no es de GodotSteam ni es posicional |
| 2026-12-22 | B6-D13 | Carpetas en español | En inglés (B6-D15) | Contradecía B10-D05 |
| 2026-12-22 | B9-D04 | Seis comprobaciones | Siete (B9-D07) | Política de licencias |
| 2026-12-22 | B3-D24, B3-D26, B3-D27 | A CONFIRMAR | CERRADAS | Confirmadas por el autor |
| 2026-12-22 | B3-D25 | A CONFIRMAR | INICIAL | Aceptada; el autor prevé cambiarla en la fase de pruebas |
| 2026-12-22 | B8-D05, B8-D13 | Solo fusiona el autor | Fusiona un agente revisor | El autor prefiere automatizar y probar por tramos |
| 2026-12-22 | B9-D01 | gdUnit4, A CONFIRMAR | gdUnit4 6.2.3 y gdtoolkit 4.8.0, INICIAL | Funcionan con Godot 4.7.2 |
| 2026-12-22 | B8-D14 | «Solo fusiona el revisor» (CLAUDE.md) | Las excepciones las fusiona el autor | Contradecía CODING_GUIDELINES §9.5 |
| 2026-12-22 | B8-D14, B8-D16, B8-D17 | Las excepciones las fusiona el autor a mano | Las fusiona el revisor; el autor contesta en issues | El autor necesita sesiones largas sin pausas |
| 2026-12-22 | B2-D25 | No se empieza un hito con comprobaciones pendientes del anterior | Se puede avanzar un hito | La prueba de Steam de M0 necesita dos personas y pararía el trabajo |
| 2026-12-22 | B3-D14, B3-D37 | El Olfato se oía a 8 m | Se oye hasta el radio que revela: 10 / 13 / 13 m, y 6 m tras un muro en la fase 3 | Revelaba a quien no podía oírlo |
| 2026-12-22 | B4-D15 | Con el chef agachado, la tensión solo tenía inicio (6 m) | De 6 a 2 m | Faltaba la transición |
| 2026-12-22 | B5-D04 | 4.23.2, plan B sin aprobar | Aprobada de antemano | No parar M0 si falla la 4.24 |
| 2026-12-22 | B5-D05, B5-D08 | Se reabrían si M0 no cumplía | Cambiarlas exige `decision-change` | Constaban como CERRADAS y a la vez por validar |
| 2026-12-22 | B5-D18 | Límite fijo de 1,25 veces la velocidad máxima | Cuenta la habilidad activa y los empujones | Corregía jugadas legales |
| 2026-12-22 | B4-D18 | ABIERTA | CERRADA | El autor define el origen del arte |
| 2026-12-22 | B4-D19 | Solo CC0, CC-BY y similares; SA y licencias propias rechazadas | Niveles verde, ámbar y rojo | No cerrar la puerta a licencias utilizables |
| 2026-12-22 | B5-D18 | El canal ordenaba los paquetes | Se ordenan por jugador | El orden del canal es común a todos y cortaba el movimiento (#18) |
| 2026-12-22 | B5-D28 | La sala de rendimiento, hasta que exista el menú | El menú | Ya existe el menú (#17) |
| 2026-12-22 | B5-D06 | Jolt, A CONFIRMAR | Jolt, INICIAL | El salto y las velocidades cumplen el Anexo A del GDD, y 5 instancias se mueven sin correcciones (#18) |
| 2026-12-23 | B8-D19 | Sin decidir | Los huecos del hook se aceptan como límite conocido | Cuatro rondas de revisión rechazaron cada intento de taparlos (#33) |
| 2026-12-23 | B5-D36 | El criterio de la #35 no los permitía | Se aceptan como límite conocido | Una comprobación más estricta puede corregir a jugadores honrados con mala conexión (#35) |
| 2026-12-24 | B2-D25 | Nunca dos hitos por delante | Excepción del autor solo para M3: puede empezar sin cerrar M1 ni M2. La regla sigue igual para los demás | No parar el desarrollo mientras el autor no puede hacer sus comprobaciones (#78) |
| 2026-12-24 | B2-D25, B9-D05 | Un hito no se cierra con comprobaciones pendientes (lo decía la #3), y cada uno tiene su playtest (B9-D05) | Excepción del autor: M0 a M3 se cierran con detalles pendientes, y una partida con la 0.4.0 vale para M2 y M3. La regla sigue igual para los demás | Todos sus criterios se cumplen, y lo que falta se mira en las próximas partidas (#111) |
| 2026-12-24 | B2-D28 | Hasta M5 se sortean el chef y los ingredientes, sin preguntar | Se sortea entre lo que han elegido en la sala | Ya se elige en la sala (#127) |
| 2026-12-24 | B6-D23 | El anfitrión mide la interacción desde el cuerpo que muestra | Desde la última posición recibida | Tras un corte corto lo muestra más atrás y rechazaba usos válidos (#105) |
| 2026-12-25 | B3-D39, B7-D21 | Panel de tareas con Tab: a los ingredientes les decía qué hacer, y al chef le diría la zona de cada tarea | Se quita, también el del chef | El autor lo probó y no le gustó: cada jugador debe explorar e investigar qué hacer (#147) |
| 2026-12-25 | B3-D41, B3-D57, B3-D61 | La Embestida empujaba 2 m, sin perder el control | Derriba: 3,5 m y 1,5 s sin control | El autor lo probó y el empujón no hacía gracia (#148) |
| 2026-12-25 | B3-D14, B3-D60 | El Olfato mostraba la silueta de cada ingrediente en su sitio | Muestra su rastro de los últimos 15 s, difuminado y curvo | El autor lo probó y daba la posición exacta (#152) |
| 2026-12-25 | B4-D28 | A CONFIRMAR | CERRADA | El autor aprueba el estilo de la Seta para los demás (#150) |
| 2026-12-25 | B2-D25 | M6 no empieza sin cerrar M4 y M5 | Excepción del autor para el modelo de la Patata, hecho por un segundo agente en paralelo (#153). La regla sigue igual para el resto de M6 | Probar si un segundo agente puede hacer los personajes (#153) |
| 2026-12-25 | B3-D65 | La cámara no gira nunca al rodar | Seguirá la vista de quien rueda cuando haya animación | El autor quiere que la cámara haga lo que ve quien rueda. Si gira, falta comprobar que no maree (#150, #151) |
| 2026-12-25 | B9-D05 | Una partida con amigos por hito; la única excepción era la de M2 y M3 | Excepción del autor: la partida del 2026-12-25 vale para M4 y M5. La regla sigue igual para los demás | Lo aprobó el autor tras jugarla. Lo que cambió después lo prueba él con la 0.6.0, y con amigos en la partida de M6 (#165) |
| 2026-12-25 | B3-D60, B3-D63 | El Olfato buscaba a quien estaba en el radio en ese momento, y enseñaba su rastro entero | Enseña la parte de cualquier rastro que está en el radio | El autor lo probó: solo salía mirando a un ingrediente, y ahí no tiene sentido (#168) |
| 2026-12-25 | B3-D63 | Un rastro que salía del radio y volvía se dibujaba seguido, aunque fuera a través de un muro | Queda cortado ahí | Señalaba sitios a los que no llega el olfato (#174) |
| 2026-12-25 | B3-D61 | El derribado resbalaba hasta 3,5 m en total y se quedaba tirado | Tras los 3,5 m sigue rodando en la misma dirección, poco a poco, hasta que se levanta | El autor lo probó y faltaba la inercia (#169) |
| 2026-12-26 | B2-D25 | M4 y M5, abiertos con detalles por comprobar | El autor los cierra con esos detalles pendientes, y empieza M6. La regla sigue igual para los demás | Todos sus criterios se cumplen, y lo que falta se mira en las próximas partidas (#173) |
| 2026-12-26 | B4-D37 | La señal de hambre (B3-D36) era un rugido en todo el mapa, la salida se abría con una alarma y el aviso del último superviviente (B7-D07) sonaba | Las tres señales se quedan solo con lo que se ve: el vapor, la cuenta atrás y el texto | El autor: «Los demas que se queden sin sonido. Hay varias cosas que considero no necesitan sonido, y más adelante probablemente revisitemos» (#196) |
| 2026-12-26 | B5-D15 | Godot 4.8 se reconsidera tras M5 | Seguimos en la 4.7.2 hasta después de la v1.0 | Nada de lo que falta la necesita, y cambiar obligaría a repetir las pruebas de Steam, voz y red (#195) |
| 2026-12-26 | B8-D16 | Un PR se apartaba tras dos rondas rechazadas (CODING_GUIDELINES §9.5) | Tras cinco | El autor quiere menos interrupciones (#197) |
| 2026-12-26 | B4-D27 | Agachado se aplastaba y tumbado se giraba entero, sin animación propia | Cada postura tiene su animación (`B4-D30`) | Era así solo hasta M6 (#178) |
| 2026-12-27 | B8-D08 | Una tarea a la vez por defecto | Un PR en revisión y una issue en desarrollo | El agente pasaba cerca de un tercio del tiempo parado, esperando al revisor (#224) |
| 2026-12-27 | B8-D16, B9-D04 | Dos revisiones para cualquier control, cualquier comprobación incumplida impedía fusionar, y el revisor y `main` repetían la verificación | Dos solo para la barrera, los hooks y la CI; solo impide fusionar lo grave; la verificación no se repite | De 30 segundas revisiones, una encontró algo grave, y la CI de `main` salió verde 99 veces de 99 (#224) |
| 2026-12-29 | B2-D02 | Sin excepciones | El veterano se esconde del chef | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B2-D06 | Una ruta | Tres | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B2-D21 | M0 a M9 | Con «Contenido» entre M7 y M8 | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D02 | Voz de proximidad universal, chef incluido | Con la alarma de incendios, el chef no oye a los ingredientes | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D11 | Linterna útil solo en el almacén | También durante un corte de luz | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D12 | 6,5 m/s constantes y siempre grande | El Chili le sube un 15 %, y con el Disfraz tiene el tamaño de un ingrediente | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D13 | 1 s de espera al fallar | Sin espera ni animación al fallar | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D14, B3-D37 | El Olfato enseña rastros y nunca posiciones; tras un muro, solo en la fase 3 y a 6 m | La Sopa de nariz fina añade siluetas, también tras muros | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D18 | 90 s desde que se coloca, y al acabar queda eliminado | Empiezan al terminar de aliñar, y se elimina cuando el chef se lo come | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D27 | El chef no salta | Disfrazado de ingrediente, sí | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D33 | No se libera a nadie durante el transporte | Un ataque al chef libera a quien lleva | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D41, B3-D59 | Disfraz con las teclas 1-4, y activación instantánea con Q | Rueda con un toque de Q, y 1,5 s manteniéndola | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D51 | No se puede soltar un objeto a propósito | Se suelta con G | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B4-D03 | El almacén, único lugar oscuro | Un corte de luz lo oscurece todo | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B4-D15 | La tensión sigue siempre al chef | Ignora al chef disfrazado | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B4-D36 | Una tarea completada se oye a 12 m | Con las Palomitas chivatas, el chef la oye desde cualquier sitio | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B7-D06 | HUD minimalista, sin huecos de objetos | Huecos de objetos, progreso al liberarse y ventajas activas | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B7-D10 | Tabla sin teclas de objetos, y la rueda no se podía asignar | Teclas nuevas para los objetos y el Disfraz, y se puede asignar la rueda | El autor aprueba el hito «Contenido» (#250) |
| 2026-12-29 | B3-D29 | Ingrediente de 1,0 × 0,3 m | El de su tamaño: 0,65 × 0,20 m por ahora | El autor pidió tres tamaños más pequeños (`B3-D69`) |
| 2026-12-29 | B4-D30 | Agachado, el cuerpo se aplastaba | Se inclina y baja entero, con las manos en el suelo (`B4-D44`) | El autor lo pidió: «Ya no vale aplastar el modelo» |
| 2026-12-29 | B3-D66 | La cámara daba como mucho una vuelta por segundo, y no giraba al ser derribado | Gira tanto como el cuerpo, también derribado | El autor lo aprobó el 2026-12-28 (#256) |
| 2026-12-29 | B4-D12 | Solo se veían unas manos, un modelo para los ingredientes y otro para el chef | La cámara va en la cabeza del cuerpo que ven los demás | El autor lo aprobó el 2026-12-28 (#256): se ve lo que le pasa a tu cuerpo, y cada animación se hace una sola vez |
| 2026-12-29 | B4-D33 | Unas manos aparte, colgadas de la cámara | Las manos del propio cuerpo | Consecuencia de `B4-D12` |
| 2026-12-29 | B6-D28 | Solo se llevaba el fusible | El fusible es un objeto más, y todos se llevan, se sueltan y se lanzan igual | Hito «Contenido» (#257) |
| 2026-12-29 | B7-D10 | Los disfraces usaban del 1 al 4 | Del 6 al 9, de forma provisional: el 1 al 5 son los huecos de objetos | Hito «Contenido» (#257) |
| 2026-12-29 | B4-D30, B4-D36, B4-D43 | Al fallar, el chef abrazaba el aire a la vista de todos, y se reservaba un sonido | Un agarre que falla no se ve ni se oye | Consecuencia de `B3-D13` (#261) |
| 2026-12-30 | B9-D02 | Reglas y datos, automáticas; una prueba por cada fallo corregido | Solo lo frágil o muy probable, con un tope de 100. Quedan unas 70 de 1153 | Es un juego casual entre amigos y las pruebas se llevaban casi la mitad del tiempo (#287) |
| 2026-12-30 | B9-D04 | La quinta comprobación pedía probar la red con 2 o más instancias locales | Pide no añadir pruebas ni protecciones de más | Es un juego casual entre amigos y las pruebas se llevaban casi la mitad del tiempo (#287) |
| 2026-12-30 | B8-D16 | Impedía fusionar todo fallo que notaría un jugador normal | Solo lo que impide jugar o estropearía casi todas las partidas | Es un juego casual entre amigos y las pruebas se llevaban casi la mitad del tiempo (#287) |
| 2026-12-30 | B2-D30 | Cada criterio de `CONTENIDO.md` §15, con su prueba automática | Sin prueba obligatoria | Es un juego casual entre amigos y las pruebas se llevaban casi la mitad del tiempo (#287) |
| 2026-12-30 | B2-D02, B3-D95, B3-D96 | El veterano se escondía al acercarse el chef, aunque no lo viera | Solo si lo ve, a 8 m o menos | Lo pidió el autor (#291) |
| 2026-12-30 | B3-D07, B3-D89 | Al último superviviente se le revelaba también con la alarma de incendios | Con la alarma, no | El autor: «usa lo del CONTENIDO.md» (#252) |
| 2026-12-30 | B3-D14 | Oler gastaba siempre la espera | Con la alarma, no: solo sale «Huele a quemado» | El autor: «usa lo del CONTENIDO.md» (#252) |
| 2026-12-30 | B3-D20, B3-D98 | El límite de capturas no cambiaba nunca | El conservante da una más | El autor: «usa lo del CONTENIDO.md» (#252) |
| 2026-12-30 | B3-D61, B3-D72 | Un derribo soltaba el fusible en cualquier hueco | Solo suelta el objeto activo | El autor: «usa lo del CONTENIDO.md» (#252) |
| 2026-12-30 | B3-D36, B3-D68 | El chef echaba vapor, más en cada fase del hambre | No echa vapor, y el cambio de fase no tiene señal propia | Lo pidió el autor (#291) |
| 2026-12-30 | B3-D76, B3-D77, B3-D84 | Aliñar no gastaba el bote | Lo gasta | Lo pidió el autor (#291) |
| 2026-12-30 | B3-D81 | Cocina: utensilios, condimentos, aceite y trapo. Comedor: platos y condimentos | Cocina: ingredientes, cubiertos y herramientas. Comedor: solo cubiertos y condimentos | Lo pidió el autor (#291) |
| 2026-12-30 | B3-D100 | La trampilla sonaba a 12 m | No se oye | Lo pidió el autor (#291) |
| 2026-12-30 | Las demás del hito | A CONFIRMAR | INICIAL, menos los sonidos y modelos (`B4-D45`) y la postura agachada (`B4-D46`), que elige el autor | El autor dio el OK a las que no comentó (#291) |
| 2026-12-30 | B3-D34 | Tarea u objeto, después quien está en un puesto, después salida | Primero la salida de emergencia o la trampilla abiertas; las llaves, el mapa y el veterano, al final | Los objetivos nuevos de `B3-D110` (#294) |
| 2026-12-30 | B3-D96 | Los 60° a cada lado del veterano, A CONFIRMAR | INICIAL | El autor: «Veterano: ok» (#270) |
| 2026-12-30 | B3-D35 | El chef no tiene linterna | Sin cambios, salvo la del ingrediente que imita con el Disfraz | Es parte del Disfraz (`B3-D103`) (#275, #317) |
| 2026-12-30 | B3-D126 | No decía si el cuchillo alcanza desde encima de un mueble, y no alcanzaba | Alcanza también desde encima de un mueble | Se notaba jugando (#317) |
| 2026-12-31 | B3-D131 | El veterano era una pasa | Es una cebolla morada, y su armario tiene modelo | Lo pidió el autor (#321) |

Los PDF de los bloques 1 a 10 son el historial de la preproducción. Si no coinciden con estos documentos, valen estos.
