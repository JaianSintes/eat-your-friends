# GDD — Eat your friends!

Documento de diseño del juego. Dice **qué** se construye y **con qué valores**. El **cómo** está en `TECH_SPEC.md` y `CODING_GUIDELINES.md`. El estado de cada decisión está en `DECISIONS.md`, y aquí se cita por su ID (por ejemplo, `B3-D14`).

Estados: **CERRADA** (no se cambia sin aprobación del autor), **INICIAL** (se implementa así; ajustable tras playtest), **A CONFIRMAR** (se implementa así mientras el autor no diga otra cosa) y **ABIERTA** (sin decidir; no se implementa).

**[C]** marca un cambio ya aprobado del hito «Contenido» que **todavía no está en el juego**. Las reglas completas están en `CONTENIDO.md`, y su apartado va entre paréntesis. Hasta que se haga, vale el texto sin marca. La issue que lo hace quita la marca y deja aquí la regla nueva.

Los nombres en inglés entre paréntesis son los identificadores oficiales en el código. El glosario completo está en `CODING_GUIDELINES.md` §3.

---

## 1. Concepto

### 1.1 Ficha

| Campo | Valor |
|---|---|
| Nombre | Eat your friends! |
| Género | Party game multijugador asimétrico, «friendslop» |
| Jugadores | 4 o 5: 1 chef contra 3 o 4 ingredientes |
| Perspectiva | 3D en primera persona para ambos roles |
| Tono | Comedia y caos total. El terror es solo estética y broma |
| Contexto | Remoto: cada jugador en su casa, con voz de proximidad integrada en el juego |
| Público | Un único perfil: grupos de amigos casuales y creadores de contenido |
| Plataforma | Steam, Windows de 64 bits |
| Duración | 15 a 20 minutos por partida |

### 1.2 Premisa

En la cocina de un restaurante cerrado por la noche, un chef decidido a preparar su plato estrella persigue a unos ingredientes con vida propia que preferirían no acabar en él. Los ingredientes deben completar tareas y escapar de la cocina antes de convertirse en la cena.

El chef lo es desde el inicio de la partida. Nadie se transforma en chef a mitad de partida.

### 1.3 Pilares

Toda idea nueva pasa por estos cinco filtros. Si no apoya ninguno, no entra. Si contradice uno, se descarta o se consulta al autor.

| # | Pilar | Entra si… | Se descarta si… |
|---|---|---|---|
| P1 | **El caos es el contenido** | Genera situaciones imprevisibles que alguien contaría o clipearía | Solo mejora el equilibrio competitivo a costa de la diversión |
| P2 | **La voz es el mando principal** | Obliga o premia hablar, o convierte la voz en riesgo o ventaja | Resuelve con interfaz lo que debería resolverse hablando |
| P3 | **Terror de mentira** | Añade atmósfera o gracia sin frustrar ni dificultar la lectura | Hace la escena ilegible o decide la partida sin margen de reacción |
| P4 | **Cero curva de aprendizaje** | Se entiende en una frase | Necesita un tutorial largo o añade varias reglas a la vez |
| P5 | **Comer y ser comido** | Solo tendría sentido en este juego | Es genérica y valdría en cualquier juego asimétrico |

El juego no se define contra ningún competidor. El objetivo es hacer el mejor juego posible dentro de su identidad.

---

## 2. Alcance

### 2.1 Dentro y fuera del MVP

| Dentro del MVP | Fuera del MVP |
|---|---|
| Salas privadas de 4 o 5 jugadores por Steam | Emparejamiento público |
| 1 mapa: cocina de restaurante, interior y exterior conectados | Más mapas |
| 4 ingredientes: Seta, Patata, Zanahoria y Filete | Más ingredientes, otros tipos de criatura |
| 1 ruta de escape con 4 tareas (2 individuales y 2 cooperativas). Y dos salidas más: la de emergencia, que abre un fuego, y la trampilla, que abre una llave (§7.3) | Más rutas de escape que esas |
| Captura, macerado y rescate | Cosméticos (confirmados para después del MVP) |
| Hambre del chef en 3 fases | Progresión, rangos y eventos |
| Voz de proximidad integrada | Mando, Linux y Mac |
| Español e inglés | Más idiomas |

**Descartado, no aplazado:** bots, IA y dificultad seleccionable. Todos los jugadores son humanos. En consecuencia, ningún sistema del juego «detecta» a nadie: el chef ve y oye con los ojos y oídos de una persona.

**Única excepción** (`B2-D02`): el veterano, un ingrediente viejo que da misiones, se esconde cuando ve al chef a 8 m o menos. Es decorativo: no decide nada, no persigue y no se le puede atrapar (§7.9).

### 2.2 Salas

- Una sala tiene 1 chef y 3 o 4 ingredientes. Con 3 jugadores o menos no se puede empezar.
- El balance (tareas y umbrales de hambre) es el mismo con 3 y con 4 ingredientes.
- La sala se bloquea al empezar: nadie entra a mitad de partida.
- Solo en compilaciones de depuración, el ajuste `debug_allow_small_matches` permite empezar con menos jugadores para probar.

**Asignación del chef** (`B2-D04`). Cada jugador marca en la sala si quiere ser chef.

| Situación | Resultado |
|---|---|
| Se ofrece uno | Es el chef |
| Se ofrecen varios | Azar entre los que se ofrecen |
| No se ofrece nadie | Azar entre todos |

**Elección de ingrediente** (`B2-D17`). Libre y sin repetir. El primero que lo elige se lo queda. Como nadie sabe aún quién será el chef, todos eligen ingrediente en la sala, y quien salga chef libera el suyo. Con 5 jugadores y 4 ingredientes, uno se queda sin elegir: si no resulta ser el chef, recibe el ingrediente que el chef libera.

### 2.3 Roadmap

Once hitos en orden, **sin fechas** (`B2-D21`): el autor desarrolla según su tiempo libre. Un hito termina cuando cumple sus criterios, no en una fecha. No se empieza un hito sin haber terminado el anterior; si solo le faltan comprobaciones del autor, se puede avanzar **un hito** como máximo (`B2-D25`). Dos excepciones, aprobadas por el autor: M3 empezó sin cerrar M1 ni M2 (#78), y el modelo de la Patata, que es de M6, entró antes que el resto de ese hito (#153). **El autor cerró M0, M1, M2 y M3 el 2026-12-24**, con detalles pendientes en la #3 y una sola partida como playtest de M2 y M3 (#111), **y M4 y M5 el 2026-12-26**, también con detalles pendientes en la #3 (#173).

| Hito | Versión | Contenido | Se cierra cuando… |
|---|---|---|---|
| **M0** Prototipo técnico | v0.1.0 | Repositorio, CI, estructura de carpetas, transporte local y las 6 comprobaciones de `TECH_SPEC.md` §12. Deja una sala mínima (crear, invitar, empezar) y voz posicional básica | Pasan las 6 comprobaciones con dos cuentas de Steam en dos PC |
| **M1** Base jugable | v0.2.0 | Escena base de jugador, cocina en gris con sus zonas, capas de colisión, componente Interactable y linterna | 5 instancias locales recorren el mapa y activan un interactuable de prueba, validado por el anfitrión |
| **M2** Bucle de captura | v0.3.0 | Chef, agarre, transporte, estación, macerado, rescate, eliminación, victoria del chef y espectador mínimo | Se juega una partida completa de captura y rescate de principio a fin por Steam |
| **M3** Tareas y salida | v0.4.0 | Las 4 tareas, salida de 30 s, fases de hambre y último superviviente | Todos los finales del §3.3 son alcanzables |
| **M4** Ingredientes | v0.5.0 | Las 4 habilidades, la excepción del Filete, el Olfato y el piloto de arte (§10.3) | Cada habilidad cumple los parámetros del Anexo A y funciona en red, y el autor ha valorado el piloto |
| **M5** Voz y sala | v0.6.0 | Voz completa (oclusión, silenciar, espectadores), sala con roles e ingredientes, espectador completo y resultados | Un grupo de 4 o 5 amigos juega varias rondas seguidas sin ayuda del autor. **Fin del MVP jugable** |
| **M6** Arte y audio | v0.7.0 | Modelos, animaciones, cel-shading, iluminación, música por capas y efectos | No queda ningún placeholder a la vista y todo asset tiene ficha de licencia |
| **M7** Interfaz y ajustes | v0.8.0 | HUD y menús finales, ajustes, remapeo, créditos y revisión de textos en los dos idiomas | Todo ajuste del §8.4 persiste entre sesiones y no hay textos sin traducir |
| **Contenido** | v0.8.5 | Lo que dice `CONTENIDO.md`, en el orden de su §0.3: tamaño y cámara, objetos, muebles, captura, trampas, fuego y apagón, veterano y trampilla, recetas del chef y Disfraz (`B2-D30`) | Se cumplen los criterios de `CONTENIDO.md` §15 y el autor lo ha jugado |
| **M8** Pulido y balance | v0.9.0 | Playtests, ajuste del BalanceConfig y rendimiento | Se cumple el presupuesto de rendimiento y no quedan fallos graves conocidos |
| **M9** Lanzamiento | v1.0.0 | App ID propio, página de Steam, encuesta de contenido, build final | Build publicada |

Reglas del roadmap:

- **La sala mínima y la voz básica se hacen en M0 y se conservan.** Sin ellas no habría playtests por Steam hasta M5. M5 las completa, no las crea (`B2-D22`).
- **El código de M0 se queda en el repositorio** con la arquitectura definitiva. No es código desechable.
- De M0 a M5 se usan **placeholders**: formas simples y assets libres sencillos.
- Los textos salen de las tablas de traducción **desde M0**. M7 revisa, no migra.
- Los playtests con el grupo empiezan en **M2**. M0 y M1 se validan con pruebas técnicas.

---

## 3. Estructura de la partida

### 3.1 Inicio

- Los ingredientes aparecen **juntos** en un punto fijo. El chef aparece lejos, a **35 m o más de recorrido**.
- **No hay periodo de gracia.** El tiempo de traslado del chef hace esa función.
- El anfitrión sortea las ubicaciones de las tareas con una semilla y la comparte con todos.
- La partida arranca cuando todos los clientes han cargado. Quien no cargue en 30 s se considera desconectado.
- Durante la carga cada jugador ve la tarjeta de su rol (§8.3).

### 3.2 Fases de la partida

| Fase (`identificador`) | Qué ocurre | Pasa a la siguiente cuando… |
|---|---|---|
| Espera (`waiting`) | Carga, asignación de roles y aparición | Todos han cargado |
| En curso (`playing`) | Tareas, caza, captura y rescate | Se completan las 4 tareas, queda un solo ingrediente o no queda ninguno |
| Salida abierta (`exit_open`) | La salida está abierta 30 s | Pasan los 30 s, queda un solo ingrediente o ninguno |
| Salida cerrada (`exit_closed`) | La salida no vuelve a abrirse. El chef recibe la posición de quienes quedan | Queda un solo ingrediente o ninguno |
| Último superviviente (`last_survivor`) | Un único ingrediente intenta aguantar 90 s | Sobrevive, escapa o es capturado |
| Fin (`finished`) | Resultados | — |

La fase de último superviviente puede empezar con la salida sin abrir, abierta o cerrada. Si está abierta, el último puede escapar por ella. Si aún no se ha abierto y logra completar la última tarea, se abre con normalidad.

Las fases hablan solo de la **puerta principal**. La salida de emergencia y la trampilla (§7.3) no las cambian, y el último superviviente también puede escapar por ellas.

### 3.3 Victoria y final

**En juego** significa: ni escapado ni eliminado. Incluye a quien va cargado por el chef y a quien está en un puesto, aunque su plato esté listo. **Libre** significa: en juego y sin capturar.

| Quién | Gana si… |
|---|---|
| Ingrediente | Cruza una salida mientras está abierta, la que sea |
| Último ingrediente | Es el único en juego y sobrevive 90 s |
| Chef | Al terminar la partida, todos los que no escaparon han sido eliminados, y hay al menos uno eliminado |

- Las victorias son individuales y **no se excluyen**: pueden ganar a la vez el chef y quienes escaparon.
- La partida termina cuando no queda nadie en juego o cuando el último superviviente cumple sus 90 s. **No hay límite de tiempo.**

**Reglas de eliminación:**

1. Un ingrediente queda eliminado al llegar a su número de capturas (2, o 3 en el caso del Filete), o cuando el chef se come su plato listo (§6.1).
2. Si capturan al **último ingrediente en juego**, queda eliminado al instante, sea cual sea su número de capturas. También el Filete.
3. **Si no queda ningún ingrediente libre, todos los capturados quedan eliminados al instante** (`B3-D24`). Generaliza la regla anterior: nadie podría rescatarlos, y esperar sería tiempo muerto.
4. **El chef se come a los eliminados** (`B3-D85`, §6.1). Si caen varios a la vez, se ve comer a uno. A quien se desconecta no se lo come. Los resultados esperan al último bocado.

**Tras cerrarse la salida** (`B3-D25`, **INICIAL**: el autor prevé revisarla en los playtests). Si quedan dos o más ingredientes, el chef recibe la posición de todos cada 10 s. La cuenta de 90 s sigue empezando solo cuando queda uno. Sin esta regla, dos ingredientes escondidos podrían alargar la partida sin límite, porque ya no tendrían ningún objetivo.

**Finales de referencia para las pruebas:**

| Situación | Ganan |
|---|---|
| Escapan todos | Los ingredientes. El chef no |
| Escapan 3 y el chef elimina al cuarto | Los 3 que escaparon y el chef |
| Eliminados 2, escapan 2 | Los 2 que escaparon y el chef |
| Eliminados 3, el último aguanta 90 s | El último |
| Eliminados todos | El chef |
| Se desconecta el chef o el anfitrión | Nadie: partida interrumpida |

### 3.4 Desconexiones

- **Ingrediente:** cuenta como eliminado a todos los efectos y suelta lo que lleve. Si ya había escapado, conserva su victoria, y si ya estaba eliminado, su resultado no cambia (`B3-D49`).
- **Chef o anfitrión:** la partida termina sin ganadores.
- No hay reconexión ni cambio de anfitrión. Si el anfitrión intenta salir, se le avisa de que terminará la partida para todos.

---

## 4. Ingredientes

### 4.1 Movimiento

Sensación ágil y arcade. La prioridad del ingrediente es el sigilo, no la velocidad: su esprint iguala al chef, pero se agota. Los valores están en el Anexo A.

- **Esprintar** consume resistencia. Al agotarse, camina, y hay que soltar la tecla para volver a esprintar (`B3-D43`). Se recarga tras 1,5 s sin esprintar.
- **Agacharse** reduce la velocidad y el ruido, y hace falta para cruzar los huecos por los que el chef no cabe (`B3-D71`).
- **Saltar**: salto normal, con coyote time y buffer. No hay «vault» ni trepar.
- Los ingredientes **no chocan entre sí** (`B3-D40`), para que nadie bloquee un hueco ni haya tirones en red. Sí chocan con el chef y con el escenario.
- **Tamaño** (`B3-D69`). Hay tres para elegir jugando: 75, 65 y 50 % del que tienen sus modelos. Mientras el autor no elija, 65 %. Con él cambian a la vez el cuerpo, la cámara y la altura de los huecos, y no las velocidades, el salto ni los disfraces (`B3-D70`). En las compilaciones de depuración, el anfitrión lo cambia en la sala, y vale para toda la partida.
- Todos los ingredientes tienen el mismo tamaño de colisión y las mismas velocidades. Solo los distinguen la habilidad y, en el Filete, el número de capturas.

### 4.2 Linterna

- Solo la llevan los ingredientes. Batería infinita, se enciende y apaga con una tecla y empieza apagada.
- Solo hace falta en el **almacén**, único lugar oscuro del mapa, y en todas partes durante un corte de luz (§7.8).
- La luz es real: **el chef la ve** (`B3-D35`). El chef no tiene linterna, salvo con el Disfraz (§5.6). El almacén conserva una luz ambiental mínima para que las siluetas se distingan sin ella.

### 4.3 Habilidades

Una por ingrediente, con la misma tecla. Los enfriamientos los controla el anfitrión.

**Seta — Camuflaje (`Camouflage`).** Se planta y se convierte en un objeto: roca, caja, maceta o cubo de basura.
- **Mantener** la tecla de habilidad **1,5 s** la disfraza (`B3-D108`), en cualquier parte del mapa y estando en el suelo. Mientras tanto se queda plantada y todos la ven dar saltitos. Moverse, saltar, soltar la tecla o recibir un golpe lo cancela sin gastar la espera (`B3-D109`).
- **Un toque** (menos de 0,2 s) abre una **rueda** con los cuatro disfraces: se apunta con el ratón y se elige con el clic izquierdo o con la misma tecla. El clic derecho la cierra sin cambiar nada. Con ella abierta se puede andar, pero no girar la cámara ni usar objetos. La elección se recuerda; al principio es la roca.
- Dura hasta que la Seta se mueve o toca la habilidad otra vez. Enfriamiento de 8 s desde que termina.
- Mientras dura puede mirar alrededor y hablar. Su voz sale del objeto.
- **El Olfato la revela y el chef puede agarrarla como a cualquiera** (`B3-D26`).

**Patata — Rodar (`Roll`).** Se tira de costado y rueda como máximo 2 s o hasta chocar.
- La dirección se fija al activarla: la del movimiento o, si está quieta, hacia delante.
- En llano rueda despacio y sirve de poco. En pendientes de 5° o más acelera, pero casi no se controla.
- La cámara **da las mismas vueltas que el cuerpo** (`B3-D65`), sin límite, y al terminar se endereza. Lo mismo al ser derribado. Hacia dónde mira el jugador no cambia. Un ajuste lo quita a quien se maree.

**Zanahoria — Visión (`Vision`).** Marca con un contorno blanco, visible a través de paredes, el objetivo de interés más cercano en 15 m. Solo lo ve ella. Orden de búsqueda (`B3-D34`):
1. La salida de emergencia o la trampilla, si está abierta. La trampilla la ve mientras dura la marca, aunque no lleve el mapa (§7.3).
2. Tarea pendiente u objeto de tarea que nadie lleva.
3. Ingrediente en un puesto: esperando el aliño, macerando o listo.
4. La salida, si está abierta.
5. La llave de la trampilla, la del cuadro o el mapa, si nadie los lleva.
6. El veterano, si no está escondido.

Si no hay nada en el radio, suena un aviso y no se gasta el enfriamiento. Es más útil cuantos más objetivos haya en el mapa (`B3-D64`).

**Filete — Embestida (`Dash`).** Impulso de 4 m hacia delante en 0,3 s. **Derriba a los ingredientes que atraviesa** (`B3-D61`): salen volando 3,5 m, caen y siguen rodando 1,5 m más en la misma dirección, cada vez más despacio, hasta que se levantan, con los ojos cerrados y los brazos y las piernas sueltos (`B3-D67`). Durante esos 1,5 s no pueden hacer nada, sueltan lo que llevan en la mano y el chef puede agarrarlos. El chef es sólido: la embestida se detiene contra él y no le afecta, salvo que vaya disfrazado (§5.6). A cambio de una habilidad más floja, hay que capturarlo una vez más.

---

## 5. El chef

### 5.1 Movimiento

- Notablemente más grande que los ingredientes: no cabe por los huecos pequeños.
- Con el plato Chili de las prisas corre un 15 % más (§6.6). Con el Disfraz tiene el tamaño del ingrediente que imita, y salta y corre como él (§5.6).
- Velocidad constante, sin esprint ni resistencia. Puede agacharse para moverse más lento y con menos ruido.
- **No salta** (`B3-D27`). Sube solo escalones de hasta 0,4 m y alcanza con el agarre a quien esté sobre muebles. Las encimeras le sirven de obstáculo y a los ingredientes de ventaja.
- Se mueve, agarra, huele, lleva objetos (§7.4), aliña y come (§6.1), pone trampas (§7.6), usa el extintor (§7.7), cocina (§6.6) y se disfraza (§5.6). Nada más. Los ingredientes pueden aturdirlo un momento (§6.5).
- **Campo de visión amplio:** 120° en horizontal, frente a 90° en los ingredientes (`B3-D28`). No existe ningún cono de detección: lo que el jugador ve es lo que hay. Los 20 m de alcance acordados se aplican al nivel: ninguna línea de visión interior supera los 20 m.

### 5.2 Agarre (`Grab`)

Instantáneo al pulsar la tecla. Es válido si se cumplen las cinco condiciones:

1. La distancia horizontal entre los centros del chef y del ingrediente es de 1,8 m o menos. Con los Espaguetis larguiruchos, 2,2 m (§6.6).
2. El ingrediente está a 45° o menos a cada lado de donde mira el chef, en horizontal.
3. El centro del ingrediente está entre 0 y 2,7 m por encima del suelo que pisa el chef.
4. Ningún **muro** corta la línea horizontal entre ambos, trazada a la altura del centro del ingrediente. Estar detrás o encima de un mueble no protege.
5. El ingrediente no está dentro de un mueble **cerrado** (§7.5): el chef tiene que abrirlo antes.

Si hay varios candidatos, agarra al más cercano al centro de la mirada. Si no hay ninguno, no pasa nada: ni espera, ni animación, ni sonido. Solo se anima el agarre que atrapa a alguien (`B3-D13`).

### 5.3 Olfato (`Smell`)

- El chef se queda quieto 2 s oliendo. Una inhalación exagerada avisa a la redonda, **hasta el mismo radio que revela** en esa fase (§5.4): lo oye quien está dentro del alcance del olfato del chef. Si se mueve antes, se cancela sin gastar enfriamiento.
- Al terminar, ve durante 3 s **los rastros que hay en el radio** (`B3-D63`): por dónde han pasado los ingredientes en los últimos 15 s, aunque ya estén lejos, con la parte más nueva más intensa. Es difuminado y algo curvo, nunca una línea. Se corta donde acaba el radio o empieza un muro, y nunca va más allá de donde estaban cuando el chef empezó a oler: dice hacia dónde fueron, no dónde están.
- Si no hay ningún rastro en el radio, un texto se lo dice.
- **Atraviesa muebles, objetos y disfraces, pero no muros** en las fases 1 y 2 (`B3-D37`). Por eso sirve para seguir a quien ha salido de la sala y para encontrar a quien se esconde en ella, que es justo a quien no puede ver.
- Mejora con el hambre (§5.4). No se puede usar mientras carga a alguien.
- Con la **Sopa de nariz fina** ve además, durante 5 s, la silueta de quien esté libre a 10 m o menos, también tras muros y dentro de un mueble (§6.6). Está donde estaba al acabar de oler, y no se mueve.
- Con la **alarma de incendios** solo lee «Huele a quemado», sin rastro y sin gastar la espera (§7.7).

### 5.4 Hambre (`Hunger`)

Aumenta con el tiempo de partida y sus mejoras se acumulan.

| Fase | Desde | Cambios |
|---|---|---|
| 1 · Apetito (`peckish`) | 0 min | Valores base |
| 2 · Hambre (`hungry`) | 6 min | Olfato: enfriamiento de 20 s y radio de 13 m, también para el sonido que avisa |
| 3 · Hambre voraz (`ravenous`) | 12 min | Olfato: enfriamiento de 12 s y atraviesa muros hasta 6 m, también para el sonido que avisa. Velocidad de 7,0 m/s |

**Señal de cambio de fase** (`B3-D36`): no hay ninguna propia. El chef no echa vapor (`B3-D68`), y no hay barra ni texto. El rugido de tripas, que se oiría en todo el mapa, no suena por ahora (`B4-D37`). La fase se nota por lo que cambia: desde la 2, el Olfato se oye desde más lejos; en la 3, el chef corre más y suena la capa de hambre de la música (§11.1).

### 5.5 Qué sabe el chef

Conoce el mapa y las tareas que hay, pero **nadie tiene una lista de las tareas ni marcadores en el mundo**, tampoco el chef (`B3-D39`). Él vigila y escucha. Los ingredientes exploran, se lo cuentan por voz o usan la Visión de la Zanahoria.

### 5.6 Disfraz (`Disguise`)

Con el **Pastel camaleón** (§6.6), el chef se hace pasar **una vez** por uno de los ingredientes, durante **60 s** (`B3-D103`). Con **R** abre una rueda con los que estén libres y elige uno. No puede con alguien en brazos, comiendo, oliendo ni aturdido.

- **Es como él:** su aspecto de ese momento, también si ya lo cocinaron, su tamaño, su velocidad, su salto, su resistencia, su linterna y su habilidad. Cabe por los huecos, y la Embestida lo derriba como a los demás.
- **Habla con un filtro de voz**, que la acerca a la del imitado (`B3-D123`).
- **Puede** agarrar, con el mismo alcance de siempre, coger lo que llevan los dos bandos, usar objetos y abrir y cerrar muebles.
- **No puede** hacer tareas ni misiones, salir, rescatar, esconderse en un mueble, oler, cocinar, aliñar, comer ni atrancar muebles (`B3-D137`).
- **Conserva sus objetos.** Las trampas y el extintor, que un ingrediente no puede llevar, no se ven en su mano ni se usan. Sus trampas no le afectan.
- **Nada lo delata** (`B3-D105`): la música de tensión no lo tiene en cuenta, sus pasos suenan como los de un ingrediente, el veterano no se esconde, y el HUD de quien lleva un cuchillo no avisa de que lo alcanza.

**Se acaba** a los 60 s, si un ingrediente le ataca o si agarra a alguien:

- **Si le atacan** (§6.5), vuelve a ser chef y queda aturdido. Con el Estofado no lo aturden, pero se lo quitan igual, y el cuchillo se gasta.
- **Si agarra**, vuelve a ser chef con el ingrediente en brazos.
- **Vuelve en el suelo más cercano donde quepa de pie**, si estaba sobre un mueble o en un hueco.

Si capturan al imitado o se va, el chef sigue disfrazado.

---

## 6. Captura, macerado y rescate

### 6.1 Flujo

1. **Agarre.** El chef coge al ingrediente, que suelta lo que lleve. Si con esa captura llega a su límite, queda eliminado al instante, no hay transporte y se lo come allí mismo.
2. **Transporte.** El chef lo lleva en brazos sin perder velocidad. Solo puede cargar a uno.
3. **Colocación.** En la estación, el chef pulsa la tecla de agarre en el puesto de ese ingrediente. Es instantáneo. Tiene que alcanzarlo como a un ingrediente (§5.2) y, si llega a varios puestos, cuenta el más cercano al centro de su mirada (`B3-D47`).
4. **Aliño** (`B3-D82`). Cada ingrediente tiene en cada partida una preparación de **2 condimentos** distintos, sorteados entre los ocho (`B3-D83`). El chef echa cada uno con clic izquierdo delante del puesto, con el bote en la mano, y el bote se gasta (`B3-D84`). Uno que no le toca, o que ya tiene, no se gasta. Hasta que está completa, el capturado espera **sin límite**.
5. **Macerado (`Marinating`).** **90 s** desde que la preparación está completa. Al acabar, el **plato está listo**, su campana se levanta (§6.4) y espera sin límite. Sin luz, el tiempo se para (§7.8).
6. **Comer** (`B3-D85`). El chef pulsa la tecla de agarre delante del plato listo, sin nadie en brazos. El ingrediente queda eliminado **desde el primer bocado**, y el chef está **3 s** quieto comiendo: puede mirar y hablar, pero no andar, agarrar, oler ni usar objetos (`B3-D86`). Si tiene a un ingrediente libre a su alcance, la tecla lo agarra a él.
7. **Rescate.** En cualquier momento desde la colocación, también con el plato listo, otro ingrediente mantiene pulsada la tecla de interactuar **2,5 s** en el puesto. Si suelta, empieza de cero. El rescatado aparece en el suelo, delante del puesto (`B3-D48`).
8. **Tras el rescate,** queda libre con su aspecto cocinado, que conserva hasta el final. Cada ingrediente tiene el suyo (§6.3).

**Reglas complementarias** (`B3-D33`):

- El capturado puede mirar y hablar en todo momento, pero no moverse, usar habilidades ni soltarse solo. Su linterna se apaga (`B3-D47`).
- El chef no puede soltar a su presa fuera de la estación, ni agarrar u oler mientras la carga.
- Durante el transporte, solo un ataque al chef libera a quien lleva (§6.5).
- Lo aliñado **se conserva** tras un rescate: si lo vuelven a colocar con la preparación completa, macera en el acto.
- El tiempo de macerado es completo en cada captura.
- Dos macerados a la vez son independientes.

**El libro de recetas** está en un atril junto a la estación, y lo puede leer cualquiera con E (`B3-D82`). Tiene una pestaña por cada jugador ingrediente, con su nombre, su personaje y sus dos condimentos, y marca los que ya lleva. Después vienen los platos del chef: los fáciles, los medios y los difíciles, con su aparato y sus ingredientes (§6.6). E pasa la página; se cierra con Esc o al alejarse. Leerlo no para la partida ni impide moverse.

### 6.2 Capturas hasta la eliminación

| Ingrediente | 1.ª captura | 2.ª captura | 3.ª captura |
|---|---|---|---|
| Seta, Patata y Zanahoria | Macera | **Eliminado** | — |
| Filete | Macera (espalda) | Macera (cara) | **Eliminado** |

El **conservante**, un premio del veterano, da una captura más a quien lo usa (§7.10).

### 6.3 Estación de cocinado (`CookingStation`)

Una única zona del mapa con cuatro puestos, uno por ingrediente. No tiene que estar en el centro.

| Ingrediente | Puesto | Preparación | Aspecto tras el rescate |
|---|---|---|---|
| Seta | Sartén 1 | La echan a la sartén | Más pequeña y dorada (solo visual: su colisión no cambia) |
| Patata | Pelado y remojo | La pelan y la ponen en remojo | Pelada |
| Zanahoria | Mesa de cortar | Le quitan el tallo y la pelan | Sin tallo y pelada |
| Filete | Sartén 2 | Lo pasan por la sartén: primero la espalda y luego la cara | Espalda cocinada; después, también la cara |

### 6.4 Límite del humor gore (`B4-D13`)

Es comida, no carne humana. **Sí:** peladuras, dorado, vapor, humo, lágrimas de dibujos, ojos en espiral. **No:** sangre, vísceras, heridas, huesos rotos ni gritos realistas de dolor. Cuando un plato está listo, una campana de servir lo tapa un momento, se levanta y se queda encima. El chef se come al ingrediente, ya cocinado y con cara cómica, en tres bocados: con cada uno es más pequeño, y al final no queda nada (`B3-D124`).

### 6.5 Atacar al chef

Los ingredientes tienen dos armas (`B3-D106`):

- **El cuchillo**, de cerca: clic izquierdo a **1,5 m** o menos del chef, mirando hacia él y sin un muro en medio, también desde encima de un mueble. El HUD avisa cuando llega, menos si el chef va disfrazado (§5.6). Se gasta solo si acierta, y reaparece como lo demás (§7.4).
- **Un plato** lanzado que le da. Se rompe, como siempre.

El **cuchillo jamonero**, un premio del veterano, lo aturde más y no se gasta (§7.10).

El chef queda **aturdido 2 s**:

- Suelta todos sus objetos y a quien lleve en brazos. El liberado aparece **a sus pies**, libre, y esa captura le cuenta (`B3-D107`).
- Puede mirar y hablar, pero no moverse, agarrar, oler ni usar objetos. Si estaba oliendo o comiendo, lo deja; a quien se comía sigue eliminado (`B3-D126`).
- No hay inmunidad después: otro ataque empieza otra vez los 2 s. Nunca acorta lo que le quedaba del jamonero.
- Le dan vueltas unas estrellas alrededor de la cabeza y se tambalea. Lo ven todos, él también.

### 6.6 Los platos del chef (`Cooking`)

El chef puede cocinar **doce platos** en los cinco aparatos de la cocina principal: sartén, olla, microondas, horno y nevera (`B3-D101`). Las sartenes de los puestos de maceración no cuentan. Las recetas están en el libro (§6.1), que puede leer cualquiera.

- **Cocinar:** con un ingrediente del plato en la mano y el aparato delante, a la distancia de un agarre, el clic izquierdo lo mete. Van uno a uno y en cualquier orden, y se gastan. Solo entra lo que siga siendo de algún plato de ese aparato. Hay un plato por aparato.
- Empieza solo en cuanto está completo, y tarda **60 s**. Sin luz se para, y sigue donde iba cuando vuelve (§7.8). Acabado, espera sin estropearse.
- **Comérselo:** el chef lo coge con E y se lo come en **3 s**, quieto, como a un ingrediente (§6.1). Al empezar a comérselo consigue su ventaja.
- **Tirarlo:** mientras se cocina, un ingrediente mantiene E **3 s** en el aparato, y se pierde todo. Llega a los cinco desde el suelo; a los tres de la encimera, mirando hacia arriba.
- **Vaciarlo:** antes de que empiece, el chef puede tirar lo que ha metido, también con E durante 3 s.

Lo de dentro se ve, con el color de cada cosa, y un piloto dice si cocina (naranja) o si está a punto (verde). La Tarta cerrojo (huevo y harina) está dentro del Pastel camaleón: para hacer el pastel, primero va el pimiento o el queso.

**Las ventajas** (`B3-D101`) duran toda la partida y se acumulan, una de cada: repetir un plato no da nada más. Las del Caldo exprés y el Pastel camaleón se gastan, y se consiguen cocinándolos otra vez. El HUD del chef dice cuáles tiene, y el libro, qué da cada plato.

| Plato | Ventaja |
|---|---|
| Chili de las prisas | Corre un 15 % más: de 6,5 a 7,48 m/s, y en la fase 3, de 7,0 a 8,05 |
| Pastel camaleón | Un uso del Disfraz (§5.6) |
| Adobo relámpago | El macerado pasa de 90 a 60 s. Quien ya estuviera macerando sigue con el suyo |
| Estofado de piel dura | Los cuchillos, el jamonero incluido, y los objetos lanzados no le hacen nada: ni lo aturden ni le manchan la pantalla. El cuchillo no se gasta, y su HUD avisa al ingrediente. El Disfraz sí se lo quitan (§5.6) |
| Sopa de nariz fina | Al oler, además del rastro, siluetas (§5.3) |
| Espaguetis larguiruchos | Agarra a 2,2 m en vez de a 1,8 (§5.2). Solo al agarrar a alguien |
| Helado ignífugo | El humo no le tapa la vista, y apaga el fuego sin extintor, con E durante 4 s en el fogón que arde. La alarma le afecta igual (§7.7) |
| Fondue pegajosa | Una tercera trampa, en la mano o a sus pies |
| Caldo exprés | El siguiente plato que empiece a cocinarse tarda 10 s |
| Tarta cerrojo | Los muebles que cierra se quedan atascados 30 s (§7.5) |
| Palomitas chivatas | Oye desde cualquier sitio cada tarea que se completa, y desde dónde (§9) |
| Cruasán de pinche | Lleva 5 objetos |

---

## 7. Tareas y salida

### 7.1 Reglas

- 4 tareas, con progreso común a todos los ingredientes. Se hacen **en cualquier orden**.
- «Individual» significa que basta un ingrediente. «Cooperativa», que hacen falta exactamente dos.
- Cada partida sortea la ubicación de cada tarea entre los puntos posibles del nivel.
- Una tarea completada no se deshace.
- El fusible es un objeto como los demás (§7.4): ocupa un hueco y vale en cualquiera de ellos.
- El chef no puede coger objetos de tareas ni deshacer tareas.

### 7.2 Las cuatro tareas

Los parámetros son INICIALES (`B3-D30`).

| # | Tarea (`identificador`) | Tipo | Cómo se completa |
|---|---|---|---|
| 1 | El fusible (`fuse`) | Individual | Encontrar el fusible en el almacén oscuro (4 puntos posibles) y llevarlo al cuadro eléctrico de la cocina (2 puntos posibles). Colocarlo: mantener 3 s |
| 2 | La reja oxidada (`grate`) | Individual | Serrar 20 s en total (3 puntos posibles). El progreso **se conserva** al soltar. Sierra una sola persona a la vez y se oye a 12 m |
| 3 | El montacargas (`freight_lift`) | Cooperativa | Uno mantiene la palanca (2 puntos posibles) y la trampilla se abre. Otro entra y mantiene 4 s el mecanismo interior. Si se suelta la palanca, se cierra, pero **desde dentro siempre se puede salir**. Al completarse queda abierta |
| 4 | Los dos interruptores (`twin_switches`) | Cooperativa | Dos interruptores en salas distintas (4 puntos posibles, se eligen 2). Hay que pulsarlos con 3 s de diferencia como máximo. Si no, ambos se reinician |

Los dos interruptores elegidos están siempre a **25 m o más de recorrido**. Un ingrediente esprintando cubre 19,5 m en 3 s, así que nadie puede activar los dos solo.

### 7.3 La salida (`Exit`)

- Es la **puerta de la zona de carga**, en el callejón. Tiene cuatro luces, una por tarea, que se encienden al completarlas (`B3-D31`).
- Se abre al completar las 4 tareas, durante **30 s**. Todos lo saben por la cuenta atrás, incluido el chef; la alarma no suena por ahora (`B4-D37`). Después se cierra para siempre.
- Quien la cruza escapa, gana y pasa a espectador.
- El hueco mide **4 m o más de ancho**, para que el chef no pueda taparlo con su cuerpo.

**La salida de emergencia** (`B3-D111`) está en el comedor, en la pared oeste, con su cartel. Es una persiana como la principal, igual de ancha y de alta.

- Se abre cuando un **fuego** (§7.7) lleva **2 min** ardiendo, y se cierra **15 s** después de que se apague. Puede abrirse más de una vez.
- Todos leen que está abierta y, al apagarse el fuego, la cuenta atrás.
- Quien la cruza escapa y gana igual que por la principal. No hace falta ninguna tarea.

**La trampilla** (`Hatch`, `B3-D99`) está en el suelo, en un sitio que se sortea entre cinco: uno en cada zona menos la de carga.

- **Es invisible para los ingredientes**, también abierta. La ve quien lleva el **mapa** en la mano, que además ve su contorno a través de las paredes, y el chef, siempre. La Visión marca la que está abierta (§4.3).
- **El mapa** (`hatch_map`) lo recibe quien entrega la **séptima misión** del equipo (§7.9). Es un objeto: se lleva, se suelta y otro ingrediente puede cogerlo. Sin hueco libre, aparece a los pies.
- **Se abre** con E y su **llave** en la mano, aunque no se tenga el mapa: basta con saber dónde está. La llave se sortea en la oficina y vestuario, se gasta y reaparece a los 60 s.
- Queda abierta **30 s** para cualquier ingrediente, y no se oye ni se anuncia. Se puede volver a abrir. El ingrediente libre que la pisa escapa y gana. El chef puede ponerse encima, pero no abrirla ni cerrarla.

### 7.4 Objetos (`Items`)

Por la cocina hay cosas sueltas que se cogen, se llevan y se lanzan (`B3-D72`). El catálogo está en el Anexo A.6.

| Acción | Tecla | Regla |
|---|---|---|
| Coger | E | El objeto apuntado. El chef primero agarra: solo coge si no tiene a ningún ingrediente a tiro |
| Usar | Clic izq. | Usa el objeto activo. Los condimentos, para aliñar (§6.1); las trampas, para ponerlas (§7.6); el cuchillo, para atacar al chef (§6.5); el aceite, el trapo y el soplete, para prender fuego, y el extintor, para apagarlo o derribar (§7.7); el pincho, para pinchar una pieza (§7.9), y los premios (§7.10). El chef, delante de un aparato, mete en él lo que lleva si es de algún plato (§6.6) |
| Soltar | G | El activo cae medio metro por delante |
| Lanzar | Clic der. | Se mantiene para cargar y se suelta para lanzar. La distancia crece en línea con el tiempo, hasta el máximo a los 3 s |
| Cambiar | 1 a 5 y rueda | Elige el objeto activo |

- El ingrediente lleva **2** y el chef **3**, sin perder velocidad. Con los huecos llenos no se coge nada.
- Lo que se coge pasa a la mano. Solo se ve el objeto activo.
- Un lanzamiento llega a **15 m**, o a **25 m** si quien lanza lleva una goma elástica en otro hueco. La goma no se gasta (`B3-D74`).
- Lo lanzado se para contra el primer jugador, pared o mueble que toca, y cae ahí. No atraviesa nada, salvo a quien lo lanza.
- Al llegar al suelo hace **ruido**: se oye a **6 m**, o a **12 m** si es de metal o vajilla (§9). También lo que se suelta o se pierde.
- Un golpe solo tiene el efecto propio del objeto (`B3-D120`):
  - Un **plato** lanzado se rompe contra lo primero que toca. Si es el chef, lo aturde (§6.5).
  - Un **tomate** o un **huevo** lanzados que dan a alguien, chef incluido, le manchan la pantalla **2 s**, y se gastan. Contra el suelo o una pared caen enteros.
  - Los demás no le hacen nada a quien golpean.
- Lo que se rompe o se gasta reaparece a los **60 s** en otro sitio libre de sus zonas, salvo los condimentos. Los premios del veterano no tienen zonas (§7.10).
- Un **derribo** suelta solo el objeto activo (`B3-D61`): el fusible guardado en el otro hueco no se cae. Una **captura**, la eliminación, la desconexión, la fuga y un ataque al chef lo sueltan todo, donde estaba el jugador.
- Si un objeto queda en un sitio inaccesible, vuelve a su origen a los 5 s (`B3-D51`).
- El chef con alguien en brazos conserva sus objetos, pero no los usa ni se ven. La Seta disfrazada, igual.

**Dónde están** (`B3-D80`, `B3-D81`)

- Al empezar se **sortea** en qué sitio aparece cada uno, siempre dentro de sus zonas y con las copias del Anexo A.6. Están encima de los muebles o en el suelo, a la vista.
- En la cocina principal hay ingredientes de receta, cubiertos y el trapo. En el comedor, solo cubiertos y condimentos, con el aceite. En el almacén y la cámara, más ingredientes; en la oficina y vestuario, las gomas, el trapo y la llave del cuadro general, y en el callejón, el soplete y el extintor, en su estación (§7.7).
- Hay **un bote de cada condimento** (`B3-D76`). En el almacén hay ocho **cajas**, una por condimento, con una etiqueta de su color: con E, el chef saca otro bote y el anterior desaparece de donde esté, también de las manos de un ingrediente. Los ingredientes no las usan (`B3-D77`).
- Un condimento gastado no reaparece solo: hay que sacarlo de su caja.

### 7.5 Muebles que se abren (`Hideouts`)

Los armarios bajos de la cocina, los colgados, las taquillas y los cajones del escritorio se abren y se cierran con E (`B3-D78`). Se reconocen por su tirador rojo, como todo lo que se usa con las manos.

| Quién pulsa E | Cerrado | Abierto y vacío | Abierto, con alguien dentro |
|---|---|---|---|
| El chef | Lo abre | Lo cierra | Lo cierra |
| Un ingrediente que cabe | Lo abre | Se mete y lo cierra | Lo cierra |

- **Abierto corta el paso al chef**: sus puertas o su cajón son un obstáculo para él. Los ingredientes los atraviesan. Si el chef está justo ahí cuando se abre, el paso no se corta hasta que se aparta.
- **Cabe uno por mueble** (`B3-D79`). Dentro va agachado, descansa y puede hablar, mirar y llevar sus objetos, pero no usarlos ni usar habilidades.
- **Cerrado protege del agarre**, y nadie ve a quien está dentro. El Olfato lo sigue revelando, y su voz se oye igual. Él ve la sala por una rendija.
- **Si otro lo abre**, quien está dentro asoma por la puerta y el chef lo puede agarrar. Puede volver a cerrarlo cualquiera desde fuera, con él dentro.
- Para salir, E otra vez, en cualquier momento. Sale por delante y el mueble se queda abierto.
- **Con la Tarta cerrojo** (§6.6), lo que cierra el chef se queda atascado 30 s, con una tira de masa por delante. Un ingrediente no puede abrirlo, ni salir si está dentro. El chef sí lo abre, y entonces deja de estar atascado (`B3-D117`).
- A los armarios colgados los ingredientes solo llegan subidos a algo. El chef llega desde el suelo.
- Un objeto nunca se queda encima de una puerta o de un cajón abierto: cae al suelo.
- Abrir y cerrar se oye a 6 m (§9).

### 7.6 Trampas (`Traps`)

Hay **dos**, iguales, y son del chef: solo él las coge y las pone (`B3-D87`). Al empezar están en el almacén. La Fondue pegajosa le da una tercera (§6.6).

- **Ponerla:** clic izquierdo con la trampa en la mano. Queda lista en el suelo, 1 m por delante. Tiene que estar a **3 m o más** de los puestos y de las tres salidas, y nunca dentro de un hueco. El HUD dice si ahí se puede. Soltada con G, o perdida, queda cerrada y no atrapa a nadie.
- **Lista, los ingredientes casi no la ven.** El chef la ve con normalidad, y no cae en ella (`B3-D88`).
- **Atrapa al primer ingrediente que la pisa**, también rodando, embistiendo o derribado. Saltando se pasa por encima.
- **El atrapado** solo puede mirar, hablar y liberarse. Cuenta como libre, y el chef lo puede agarrar.
- **Sale** de dos formas:
  - Solo, con **15 secuencias** de avanzar, izquierda, atrás y derecha, en ese orden (W-A-S-D). Una tecla que no toca no hace nada: hay que pulsar la que falta. Lo avanzado no se pierde.
  - Con ayuda: otro ingrediente libre mantiene E sobre él **2,5 s**.
- **Cualquier objeto lanzado** que da en ella o al lado la hace saltar.
- **Una vez que salta**, con alguien o sin nadie, queda cerrada y a la vista. No vuelve a atrapar hasta que el chef la coge y la pone otra vez. Con alguien dentro no la puede coger.
- **Al saltar**, el chef la oye esté donde esté, y desde dónde. Los demás, a 12 m (§9). Con la alarma de incendios, el chef no la oye (§7.7).

### 7.7 Fuego (`Fire`)

Los ingredientes pueden prender uno de los **3 fogones** de la cocina principal (`B3-D89`).

- **Prenderlo:** clic izquierdo delante del fogón con el **aceite** en la mano y después con **algo que arda**, el trapo o el soplete. Cada cosa se gasta, y reaparece a los 60 s. El HUD dice qué haría la tecla o qué falta. El chef no puede prenderlo.
- **Uno a la vez.** El aceite se queda en su fogón hasta que alguien lo prende.

| Desde que prende | Qué pasa |
|---|---|
| 15 s | **Humo en la cocina principal**: ahí el chef solo ve a unos **6 m**. Los ingredientes casi no lo notan |
| 30 s | **Humo en todo el interior y alarma de incendios** |
| 2 min | Se abre la **salida de emergencia** (§7.3) |

**Con la alarma, el chef:**

- No oye **nada que venga de un sitio**: pasos, objetos, trampas, habilidades ni voces de ingredientes. Solo a sí mismo.
- No recibe **posiciones**, tampoco la del último superviviente ni la de quien queda tras cerrarse la salida.
- Al oler, solo lee «Huele a quemado», y no gasta la espera.

Todos leen que suena la alarma y qué le hace al chef. En la zona de carga, que es la calle, no hay humo, pero la alarma vale igual.

**Al apagarlo**, el humo se va y la alarma acaba en el acto, y pasan **2 min** hasta poder prender otro.

**El extintor** (`B3-D90`) es solo del chef, y hay uno. Está en el callejón, en una **estación** con un cartel rojo. Con el clic izquierdo hace una cosa u otra, según lo que tenga más centrado:

- **Apaga el fuego:** mantenido **2 s** a menos de **2 m**. Si suelta la tecla, se aparta o lo aturden, empieza de cero. No lo vacía.
- **Derriba a un ingrediente** a **3 m** o menos, como una Embestida (§5.4): lo empuja y lo deja **1,5 s** en el suelo. Eso lo **vacía**.
- **Vacío** no hace nada, y se ve en su piloto, que pasa de verde a amarillo. El chef lo recarga en la estación con E, **5 s**, llevándolo encima.

También lo apaga el corte de luz (§7.8), y el chef con las manos si se ha comido el Helado ignífugo (§6.6).

### 7.8 Corte de luz (`Power`)

Los ingredientes pueden dejar todo el mapa sin luz desde el **cuadro general**, en el almacén (`B3-D93`).

- **Cortarla:** un ingrediente que lleve la **llave del cuadro** y un **cuchillo** mantiene E **3 s** en el cuadro. Las dos cosas se gastan, y reaparecen a los 60 s. El cuchillo jamonero también sirve, y no se gasta (§7.10). El cuadro lleva dibujado lo que hace falta. Sin límite de veces ni espera.
- **Sin luz** solo queda un resplandor rojo y tenue en todo el mapa, también en el callejón. Las linternas alumbran igual.
- **Lo que macera se congela** donde iba, y sigue cuando vuelve la luz. Se puede seguir aliñando y comiendo.
- **Los fogones se apagan** (`B3-D115`): si hay un fuego, se extingue igual que con el extintor, así que se cierra la salida de emergencia y pasan los 2 min de espera. Sin luz no se puede prender otro, pero sí echar aceite.
- **Devolverla:** el chef mantiene E **8 s** en el cuadro.

Todos leen que no hay luz: los ingredientes, qué se ha parado, y el chef, dónde se devuelve. También se paran los platos del chef, sin perder lo cocinado (§6.6).

### 7.9 El veterano y sus misiones (`Veteran`)

Un ingrediente viejo, una cebolla morada con barba, bigote, gafas y bastón que está perdiendo la piel, encarga misiones a los demás delante de su armario. Es una ruta **opcional** (`B3-D95`).

- **Su sitio** se sortea al empezar entre cuatro, en el comedor, el almacén, la cámara fría y la oficina y vestuario, y no cambia.
- **Se esconde** en su armario cuando **ve al chef** a **8 m** o menos: hasta 60° a cada lado de donde mira y sin un muro en medio. Por la espalda no se entera. Sale cuando el chef se aleja a más de 8 m. Escondido no atiende, y no se le puede atrapar. El chef disfrazado no lo asusta (§5.6).
- **Una misión activa por ingrediente**, distinta de las que tengan los demás y que no se puede cambiar. Se pide con E, y se entrega volviendo a hablar con él. Al entregarla, da la siguiente.
- **Tres como máximo.** Si por las eliminaciones ya no se puede llegar a 7 entre todos, los que quedan pueden hacer más. Los escapes no lo cambian. Las entregadas por quien ya no está cuentan para el equipo.
- **Si se vuelve imposible**, la cambia al momento por otra, y el HUD lo dice.
- Cada uno ve en su HUD la suya (§8.2). El chef no ve ninguna.

| Misión (`id`) | Se cumple cuando el ingrediente… |
|---|---|
| `bring_skewer` | entrega un **pincho** con las 3 piezas pedidas |
| `bring_condiment` | entrega el condimento pedido |
| `bring_ingredients` | entrega a la vez los 2 ingredientes de receta pedidos |
| `hit_chef_plate` | acierta al chef con un plato |
| `stain_chef` | acierta al chef con un tomate o un huevo |
| `trash_dish` | tira un plato que el chef está cocinando (§6.6) |
| `egg_friend` | acierta a un compañero con un huevo |
| `start_fire` | prende un fuego (§7.7) |
| `cut_power` | corta la luz (§7.8) |
| `disable_trap` | hace saltar una trampa lanzándole algo (§7.6) |

**El pincho:** con él en la mano y una de sus piezas en el otro hueco, el clic izquierdo la pincha. La pieza se gasta y se ve en el pincho, que se gasta al entregarlo. Lo que se gasta reaparece a los 60 s, menos los condimentos (§7.4), y el pincho vuelve vacío.

`disable_trap` solo se da con una trampa puesta; `trash_dish`, con un plato cocinándose, y `egg_friend`, con otro ingrediente libre. Quien entrega la tercera recibe un premio (§7.10). Con la séptima del equipo, el mapa de la trampilla (§7.3).

### 7.10 Los premios del veterano (`Prizes`)

Quien entrega su **tercera misión** recibe uno al azar, sin repetir en la partida (`B3-D97`). Es un objeto como los demás: ocupa un hueco, se cae, se lanza, y otro ingrediente puede cogerlo. El chef, no. Sin hueco libre, aparece a los pies. Se usa con el clic izquierdo.

| Premio (`id`) | Efecto |
|---|---|
| Film transparente (`cling_film`) | Invisible **10 s**, con lo que lleve. Sus pasos se oyen, el Olfato lo revela y se le puede agarrar, y entonces se termina. Él sigue viendo sus manos |
| Conservante (`preservative`) | Aguanta **una captura más** antes de ser eliminado (§6.2) |
| Barra de mantequilla (`butter_bar`) | Al compañero libre que tiene delante, a la distancia de un agarre, o, si no hay nadie, a uno mismo: el siguiente agarre **resbala**, no cuenta como captura, y nadie lo puede agarrar durante **3 s** |
| Cuchillo jamonero (`ham_knife`) | Aturde al chef **4 s** como un cuchillo (§6.5), con lo que suelta. No se gasta, y tarda **20 s** en poder atacar otra vez. También corta la luz (§7.8) |

Los tres primeros se gastan al usarlos y no vuelven en la partida (A CONFIRMAR, `B3-D133`). Quien hace más de 3 misiones (§7.9) no recibe otro. El HUD dice qué premio se ha recibido y qué efectos siguen (§8.2).

---

## 8. Mapa, información e interfaz

### 8.1 El mapa (`Kitchen`)

Dimensiones iniciales (`B2-D23`): interior de unos 45 × 30 m y callejón de unos 45 × 12 m.

Planta inicial (`B2-D26`), con el norte arriba. El callejón ocupa todo el sur:

| | Oeste | Centro | Este |
|---|---|---|---|
| **Norte** | Comedor: aparecen los ingredientes | Cocina principal | Cámara frigorífica |
| **Centro** | Oficina y vestuario | Almacén | Anexo de la cocina principal |
| **Sur** | Callejón | Callejón | Callejón: aparece el chef |

Contenido inicial (`B2-D27`): cinco huecos para ingredientes, siempre entre dos zonas; tres rampas, dos en el muelle del callejón y una en la tarima del comedor; y un interruptor cerca de cada esquina del mapa. Se abren 20 muebles (§7.5): 6 armarios bajos y 4 colgados en la cocina principal y su anexo, y las 8 taquillas y los 2 cajones del escritorio en la oficina.

| Zona (`identificador`) | Carácter | Contiene |
|---|---|---|
| Cocina principal (`main_kitchen`) | Fogones, planchas, hornos. La más viva | Estación de cocinado, cuadro eléctrico |
| Almacén (`storage`) | **Único lugar oscuro**, mientras hay luz | Fusible, cuadro general |
| Cámara frigorífica (`cold_room`) | Fría, cerrada, con eco | Escondites |
| Comedor (`dining_room`) | Abierto, con mesas y sillas | Punto de inicio de los ingredientes, salida de emergencia |
| Oficina y vestuario (`staff_room`) | Taquillas | Un punto de interruptor, escondites |
| Callejón y zona de carga (`loading_bay`) | Exterior, contenedores | Salida, montacargas, estación del extintor |

**Requisitos del nivel.** El agente los comprueba al cerrar M1:

| Requisito | Motivo |
|---|---|
| Toda sala tiene al menos 2 accesos para el chef | Evita acampadas y callejones sin salida |
| Puertas de 1,2 × 2,5 m como mínimo | El chef debe caber |
| Huecos exclusivos de ingredientes: 0,8 m de ancho, tan bajos que hay que agacharse (`gap_height`), y **2,4 m de largo como máximo**, con dos bocas accesibles para el chef | Más largos serían un refugio inalcanzable |
| Ninguna superficie pisable a más de 2,2 m de altura | Quedaría fuera del agarre |
| Encimeras y cajas a 0,9-1,2 m | Se suben con un salto de 1,3 m |
| Al menos dos rampas de 5° a 15° | Dan sentido a Rodar |
| Ninguna línea de visión interior de más de 20 m | Permite esconderse |
| Objetos parecidos a los disfraces repartidos por todas las zonas | El camuflaje debe ser creíble |
| Chef y ingredientes aparecen a 35 m o más de recorrido | Sustituye al periodo de gracia |

> Un corte de luz deja a oscuras todo el mapa, con una luz roja tenue (§7.8).

### 8.2 HUD en partida

Minimalista. Muestra solo:

- Enfriamiento de la habilidad o del olfato.
- Indicador de interacción con su progreso.
- Resistencia, solo mientras no esté llena.
- Icono de micrófono propio: abierto, hablando o silenciado.
- Cuentas atrás de la salida (30 s), de la de emergencia (15 s) y del último superviviente (90 s), cuando toca. Y que la de emergencia está abierta, mientras arde el fuego.
- Huecos de objetos, con el activo marcado, y la carga del lanzamiento.
- La mancha de un tomate o de un huevo, durante 2 s.
- Delante de un puesto ocupado: qué condimentos le faltan, si está macerando o si el plato está listo y, para el chef, con qué tecla se lo come. Lo ven el chef que lo alcanza y el ingrediente que lo apunta (`B3-D122`).
- Delante de un aparato: qué lleva dentro, qué plato se cocina y cuánto le falta, o si está a punto. Con algo en la mano, si el chef lo puede meter (§6.6). Un ingrediente solo lee el plato mientras se cocina; antes y después, ve las piezas y el piloto.
- En una trampa: la tecla que toca y lo que falta para salir. Con una en la mano, si el chef la puede poner ahí (§7.6).
- Con un cuchillo en la mano, si alcanza al chef. Y para el chef, que está aturdido (§6.5).
- Delante de un fogón, con el aceite o con algo que arda en la mano: qué haría la tecla o qué falta. Y a todos, que suena la alarma de incendios (§7.7).
- Con el extintor en la mano: si apagaría o derribaría, cuánto lleva apagado, o que está vacío. No delata a la Seta camuflada (§7.7).
- Que no hay luz, mientras dura el corte (§7.8).
- La misión del ingrediente, o que ya puede volver con el veterano. Con el pincho en la mano, si se puede pinchar la pieza (§7.9).
- El premio que se acaba de recibir y lo que hace: segundos invisible, con mantequilla, los que quedan sin poder ser agarrado, con conservante, o la espera del jamonero. Y al chef, que alguien se le ha resbalado (§7.10).
- Las ventajas que tiene el chef por sus platos (§6.6). Con el Disfraz, la tecla que lo usa y, una vez puesto, a quién se parece, cuánto le queda, y la habilidad y la resistencia del ingrediente (§5.6).

El hambre no aparece en el HUD. La partida **nunca se pausa**: Esc abre un menú superpuesto.

**Último superviviente** (`B7-D07`): recibe un aviso, sin sonido por ahora (`B4-D37`), ve la cuenta atrás y oye un pulso cada vez que el chef recibe su posición. El chef ve la posición como una silueta que dura 2 s. Con la alarma de incendios no la recibe, y el pulso no suena (§7.7).

### 8.3 Explicar el juego en 30 segundos (`B1-D12`)

No hay tutorial. Mientras carga la partida, cada jugador ve la tarjeta de su rol, con tres frases como máximo (`B7-D28`) y su habilidad:

- **Ingrediente:** «Escapad por la puerta, por la emergencia o por la trampilla. Si atrapan a alguien, rescatadlo. Habla bajito: el chef también oye.»
- **Chef:** «Atrapa, aliña y cómete a los ingredientes. Cocina platos para mejorar. Vigila fuegos, luces y trampas.»

El menú principal tiene además una pantalla «Cómo se juega» con las dos tarjetas y las cuatro habilidades.

### 8.4 Pantallas

| Pantalla | Contenido |
|---|---|
| Menú principal | Crear sala, unirse, cómo se juega, ajustes, créditos, salir |
| Sala (`Lobby`) | Lista de jugadores, casilla «Quiero ser chef», los 4 ingredientes con su habilidad (los ya elegidos aparecen bloqueados), botón Listo e invitar. El anfitrión puede empezar con 4 o 5 listos y expulsar jugadores. La voz de la sala es global, sin proximidad |
| Resultados | Una fila por jugador: *Escapó*, *Sobrevivió*, *Cocinado* o *Desconectado*, y si ganó. Chef: *¡Menudo banquete!* si gana o *Se quedó con hambre* si no. Cada fila dice también el personaje. Si se va el chef, no hay filas: solo el motivo (`B7-D16`). Vuelve a la sala a los 20 s o cuando lo decide el anfitrión |
| Ajustes | Volumen de los 5 buses, modo de micrófono y acceso a los ajustes de Steam para elegirlo, umbral con indicador de nivel, sensibilidad, invertir eje Y, campo de visión del ingrediente (80-100°), que la cámara gire al rodar o caer, agacharse manteniendo o alternando, controles, idioma, calidad gráfica, resolución, modo de ventana y límite de FPS |
| Menú en partida | Volver, ajustes, volumen y silencio por jugador, abandonar |

### 8.5 Espectador

- Quien escapa o es eliminado sigue en primera persona a un jugador vivo y cambia de uno a otro con el ratón. Puede seguir al chef.
- Ve el nombre del jugador y cuántos ingredientes quedan en juego. No ve el HUD de partida, salvo la mancha de un tomate o de un huevo si le han dado a ese jugador (`B3-D120`). Si ese jugador deja la partida, pasa al siguiente (`B7-D17`).
- **Oye** todo lo que oye el jugador al que sigue. Los jugadores activos **no lo oyen**. Los espectadores sí se oyen entre sí (`B7-D15`).

---

## 9. Voz y ruido

- La voz de proximidad es **universal**: el chef oye a los ingredientes y al revés. Con la alarma de incendios, el chef no oye a los ingredientes (§7.7).
- Las paredes atenúan mucho, pero no eliminan.
- Micrófono abierto con umbral (por defecto) o pulsar para hablar.
- El **ruido** es solo sonido que oyen otras personas. No alimenta ningún sistema de detección.

| Fuente | Se oye con claridad hasta | Deja de oírse a |
|---|---|---|
| Voz, línea libre | 5 m | 15 m |
| Voz, a través de paredes | 2 m | 6 m |
| Pasos agachado | — | 2 m |
| Pasos caminando | — | 6 m |
| Pasos esprintando | — | 12 m |
| Pasos del chef | — | 12 m de pie, 2 m agachado |
| Olfato | — | Radio de revelado de la fase: 10 / 13 / 13 m |
| Serrar la reja | — | 12 m |
| Agarrar, macerar, rescatar, derribar, habilidades y tarea completada (`B4-D36`) | — | 12 m |
| Saltar, Camuflaje, fusible, palanca, trampilla, interruptores y muebles que se abren (`B4-D36`) | — | 6 m |
| Saltar agachado (`B4-D36`) | — | 2 m |
| Objeto que llega al suelo (`B3-D72`) | — | 6 m; 12 m si es de metal o vajilla |
| Plato que se rompe | — | 12 m |
| Tomate o huevo que revienta contra alguien | — | 6 m |
| Chef aturdido (`B3-D126`) | — | 12 m |
| Trampa que salta (`B3-D87`) | — | 12 m. El chef la oye desde cualquier sitio |
| Extintor (`B3-D129`) | — | 12 m |
| Cuadro general, al cortar o devolver la luz (`B3-D130`) | — | 12 m |
| Alarma de incendios (`B3-D89`) | — | En todo el mapa. Con ella, el chef no oye nada más (§7.7) |

A través de paredes, todos los radios de pasos y efectos se reducen en un 60 %. Excepción: en la fase 3 el Olfato se oye tras un muro hasta 6 m, igual que revela. Con las Palomitas chivatas, el chef oye desde cualquier sitio cada tarea completada (§6.6).

> El Bloque 3 no fijaba el radio de los pasos del chef de pie: solo hablaba de «caminar» (6 m). Como el chef se mueve a la velocidad de un esprint, se le aplica el radio de esprint, 12 m (`B3-D42`, INICIAL).

---

## 10. Arte

### 10.1 Dirección

- Cartoon estilizado en 3D, con Pixar y Overcooked como referencias de estilo: colores vivos, formas redondeadas y proporciones exageradas.
- Cel-shading con contorno negro **solo en los personajes** (`B4-D14`). El entorno no lleva contorno, para que los personajes destaquen. El objeto interactuable apuntado se resalta con un borde claro.
- Iluminación vibrante en todo el mapa, con el almacén como excepción, y todo a oscuras durante un corte de luz (§7.8).
- 16:9 a 1080p, 1440p y 4K.

**Paleta base** (`B4-D17`, INICIAL): fondos crema `#F7EBD8` y azul noche `#2B3A55`, acento tomate `#D9442F`, tareas y objetivos en amarillo `#F5B82E`, seguridad y salida en verde `#4FA65A`. Cada ingrediente tiene un color dominante: Seta rojo, Patata ocre, Zanahoria naranja, Filete rosa. El chef, blanco, y el veterano, morado.

### 10.2 Personajes

- **Chef:** esqueleto y animaciones propios.
- **Ingredientes:** esqueleto compartido. Cada uno es un **cuerpo casi rígido con cara, y brazos y piernas idénticos para los cuatro** (`B4-D11`). Solo cambia el cuerpo, así que las animaciones se hacen una vez.
- **Agachados** (`B4-D44`): los ingredientes van en cuclillas, casi a ras de suelo, con las piernas abiertas y las manos apoyadas. El chef va encorvado. Nadie se aplasta: solo se pliegan las hojas de la Zanahoria (`B4-D46`).
- 9 aspectos de ingrediente: 4 normales y 5 cocinados. Más 4 disfraces para la Seta.
- **Primera persona** (`B4-D12`): la cámara va en la cabeza del mismo cuerpo que ven los demás, siempre y también para el chef. La sigue al andar, saltar, agacharse, rodar, ser derribado, agarrado o llevado en brazos, y macerando. Al mirar abajo se ven los brazos y los pies propios, y el chef, también su panza. La cabeza propia no se ve: taparía la vista.

**Animaciones mínimas:**

| Esqueleto | Lista |
|---|---|
| Ingredientes | Reposo, caminar, esprintar, agachado (reposo y movimiento), salto (inicio, aire, caída), interactuar, agarrado, cargado, macerando, rescatado, plantarse, rodar, mirar lejos, embestir, 2 reacciones cómicas |
| Chef | Reposo, caminar, agachado (reposo y movimiento), agarrar, caminar cargando, colocar en el puesto, oler. Comer es provisional, con código (`B3-D124`) |
| Veterano (`B4-D48`) | Reposo, asentir, contento, cerrar su armario y abrirlo |

### 10.3 De dónde sale el arte (`B4-D18`)

Combinación de dos vías:

| Vía | Para qué |
|---|---|
| **Assets de terceros** con licencia permitida | Entorno, muebles, objetos, texturas, música y efectos |
| **Blender con un agente de IA** | Los cuatro ingredientes y sus variantes cocinadas, el chef y lo que no se encuentre |

- Los personajes se hacen en Blender porque comparten esqueleto y extremidades. No es realista encontrarlos ya hechos.
- **Piloto de arte** (`B4-D23`, INICIAL): antes de cerrar M4 se lleva **un ingrediente completo**, la Seta con su variante cocinada, desde Blender hasta el juego: modelo, esqueleto, tres animaciones y contorno. Sirve para descubrir pronto si el agente llega a la calidad necesaria, en vez de en M6.
- El autor aprueba el aspecto de cada personaje. Las reglas de licencias e IA están en `CODING_GUIDELINES.md` §10.
- **La cocina** (`B4-D39`, `B4-D40`): muebles de KayKit Restaurant Bits. Los que no trae están hechos en Blender con sus mismos colores: estanterías, mesas con mantel, taquillas, escritorio, contenedores y los objetos que imita la Seta. Las puertas llevan un marco de madera y los huecos para ingredientes, uno amarillo. Cada zona se reconoce por su suelo y sus muros: comedor en madera y rojo, cocina con baldosa de damero y azulejo verde, cámara frigorífica en azul claro, sala de personal en azul y crema, almacén en madera y callejón de ladrillo.
- **Los disfraces de la Seta** se ven igual, y con el mismo tamaño, que las rocas, cajas, macetas y cubos de la cocina.

### 10.4 Presupuesto por asset

| Asset | Límite |
|---|---|
| Personaje | 20.000 triángulos, textura de 2048 × 2048 |
| Objeto o mueble | Textura de 1024 × 1024 |
| Animación | 30 fps |

---

## 11. Audio

### 11.1 Música

Cadenciosa y juguetona, de cocina, con percusión y ritmo ligero. Tres capas sincronizadas (`B4-D15`, INICIAL):

| Capa | Quién la oye | Cuándo |
|---|---|---|
| Base | Todos | Siempre, a volumen bajo |
| Tensión | **Solo cada ingrediente** | Según la distancia al chef: empieza a 15 m y es máxima a 6 m. Si el chef va agachado, empieza a 6 m y es máxima a 2 m |
| Hambre | Todos | Desde la fase 3 |

El chef **no oye la capa de tensión**: le revelaría a la Seta camuflada. La reducción cuando va agachado evita que la música delate su sigilo. Al chef disfrazado no lo tiene en cuenta (§5.6). Un espectador oye la mezcla del jugador al que sigue.

### 11.2 Efectos mínimos

| Grupo | Sonidos |
|---|---|
| Personajes, uno por ingrediente y no verbales | Salto, caída, susto, agarrado, macerando, rescatado |
| Chef, no verbal | Pasos, agarrar, inhalar, rugido de tripas por fase, risa al colocar |
| Habilidades | Activación de cada una; fin de camuflaje; Visión sin resultados |
| Muebles | Abrir y cerrar |
| Tareas | Coger y colocar el fusible, serrar, palanca y trampilla, interruptor, reinicio, tarea completada |
| Partida | Alarma de salida, alarma de incendios, extintor, cuadro general, cierre, último superviviente, pulso de revelado, victoria, derrota |
| Ambiente | Neveras, goteo, extractor, calle |
| Interfaz | Pasar por encima, aceptar, cancelar, error |

Por decisión del autor (`B4-D37`), de momento no suenan: rescatado, el rugido de tripas, Rodar, la trampilla, el reinicio de los interruptores, la alarma de salida y el aviso del último superviviente. Tampoco el error de la interfaz, que aún no tiene opciones para elegir, ni los objetos al caer o romperse, los muebles al abrirse y cerrarse, el plato listo, el chef al comer o al quedar aturdido, las trampas, la alarma de incendios, el extintor ni el cuadro general, hasta que el autor elija en la #279 (`B4-D43`).

### 11.3 Selección de audio

El agente puede buscar y descargar candidatos, pero **no puede oírlos**. Propone 3 opciones por sonido con su ficha y **el autor elige** (`B4-D21`). La música debe ser apta para emitirse y grabarse sin reclamaciones, porque los creadores de contenido son parte del público. Las licencias se rigen por `CODING_GUIDELINES.md` §10.

---

## 12. Playtests

Al cerrar cada hito desde M2, el autor juega una sesión por Steam con amigos. Se rellena la plantilla de `CODING_GUIDELINES.md` §9.4. Los ajustes se hacen **solo** en los recursos de balance. Dos excepciones del autor (`B9-D05`): una sola partida valió para M2 y M3 (#111), y otra, para M4 y M5 (#165).

**Preguntas que hay que vigilar.** Son riesgos conocidos, no fallos:

| Desde | Qué observar | Si falla, probar |
|---|---|---|
| M2 | El chef acampa en la estación y los rescates son imposibles | Mover los puestos o reducir el rescate |
| M2 | Recapturan al rescatado nada más liberarlo | Dar al rescatado un par de segundos de inmunidad |
| M2 | El chef es imposible de evitar, o ridículo | Velocidad y resistencia |
| M3 | El chef acampa en la salida durante los 30 s | Hueco más ancho o más tiempo |
| M3 | El chef gana con una sola eliminación y el resultado parece injusto | Exigir un mínimo de eliminaciones |
| M3 | **Revelar a todos tras cerrarse la salida** funciona, o resulta injusto o aburrido (`B3-D25`) | Otro intervalo, revelar solo a uno o quitar la regla |
| M3 | La última fase se hace larga | Intervalo de revelado |
| M4 | Una habilidad domina o nadie la usa | Enfriamiento y radio |
| M4 | El Olfato no sirve en la fase 1, o es demasiado bueno contra la Seta | Radio, duración o su efecto en el camuflaje |
| M4 | El campo de visión de 120° marea o deforma | Bajarlo |
| M5 | Con 3 ingredientes el chef gana siempre | Balance por número de jugadores |

---

## Anexo A. Tabla maestra de parámetros

**Fuente única de los números del juego.** Si otro apartado contradice esta tabla, manda la tabla. Todos son INICIALES salvo que se indique. Cada fila es un campo de un recurso de `data/`, con el nombre exacto de la segunda columna. Los del hito «Contenido» están en `CONTENIDO.md` §14, y entran aquí con la issue que los usa.

### A.1 `BalanceConfig` (`data/balance/balance_config.tres`)

| Sistema | Campo | Valor | Unidad |
|---|---|---|---|
| Partida | `chef_spawn_min_path_distance` | 35 | m |
| Partida | `load_timeout` | 30 | s |
| Partida | `disconnect_timeout` | 10 | s |
| Partida | `results_duration` | 20 | s |
| Movimiento | `speed_tolerance` | 1,25 | × |
| Interacción | `interact_ray_length` | 2 | m |
| Tamaño | `ingredient_size` | 65 | % |
| Altura | `max_standing_height` | 2,2 | m |
| Salida | `exit_open_duration` | 30 | s |
| Salida | `exit_closed_reveal_interval` | 10 | s |
| Último | `last_survivor_duration` | 90 | s |
| Último | `last_survivor_reveal_interval` | 10 | s |
| Último | `reveal_silhouette_duration` | 2 | s |
| Captura | `dressing_condiment_count` | 2 | condimentos |
| Captura | `marinate_duration` | 90 | s |
| Captura | `eat_duration` | 3 | s |
| Captura | `rescue_hold_time` | 2,5 | s |
| Agarre | `grab_range` | 1,8 | m |
| Agarre | `grab_half_angle` | 45 | ° |
| Agarre | `grab_max_height` | 2,7 | m |
| Agarre | `grab_latency_margin` | 0,5 | m |
| Ataques | `chef_stun_duration` | 2 (CERRADA) | s |
| Ataques | `knife_range` | 1,5 | m |
| Olfato | `smell_channel_time` | 2 | s |
| Olfato | `smell_reveal_duration` | 3 | s |
| Olfato | `smell_trail_duration` | 15 | s |
| Olfato | `smell_trail_blur` | 1 | m |
| Hambre | `hunger_phase_start` | 0 / 360 / 720 | s |
| Hambre | `smell_radius_by_phase` | 10 / 13 / 13 | m |
| Hambre | `smell_sound_radius_by_phase` | 10 / 13 / 13 | m |
| Hambre | `smell_cooldown_by_phase` | 30 / 20 / 12 | s |
| Hambre | `smell_wall_radius_by_phase` | 0 / 0 / 6 | m |
| Hambre | `chef_speed_by_phase` | 6,5 / 6,5 / 7,0 | m/s |
| Tareas | `tasks_required` | 4 (CERRADA) | — |
| Tareas | `fuse_install_hold` | 3 | s |
| Tareas | `grate_total_time` | 20 | s |
| Tareas | `grate_noise_radius` | 12 | m |
| Tareas | `freight_lift_inner_hold` | 4 | s |
| Tareas | `twin_switch_window` | 3 | s |
| Tareas | `twin_switch_min_path_distance` | 25 | m |
| Tareas | `item_respawn_delay` | 5 | s |
| Objetos | `ingredient_item_slots` / `chef_item_slots` | 2 / 3 (CERRADA) | — |
| Objetos | `throw_charge_time` | 3 (CERRADA) | s |
| Objetos | `throw_max_distance` / `throw_max_distance_band` | 15 / 25 (CERRADA) | m |
| Objetos | `throw_lift` | 12 | ° |
| Objetos | `throw_latency_margin` | 0,25 | s |
| Objetos | `item_drop_distance` | 0,5 | m |
| Objetos | `item_loss_distance` | 0,35 | m |
| Objetos | `item_gravity` | 18 | m/s² |
| Objetos | `item_respawn_consumed_delay` | 60 (CERRADA) | s |
| Objetos | `item_noise_radius_small` / `item_noise_radius_loud` | 6 / 12 (CERRADA) | m |
| Objetos | `screen_stain_duration` | 2 (CERRADA) | s |
| Trampas | `trap_min_distance` | 3 (CERRADA). A la sartén del puesto y al borde de la salida | m |
| Trampas | `trap_place_distance` | 1. A cuánto del chef queda | m |
| Trampas | `trap_radius` | 0,4. A cuánto se pisa, y a cuánto la hace saltar un objeto | m |
| Trampas | `trap_visibility` | 0,08. Opacidad con la que la ven los ingredientes | — |
| Trampas | `trap_escape_sequences` | 15 (CERRADA) | — |
| Trampas | `trap_rescue_hold` | 2,5 | s |
| Fuego | `fire_smoke_start` / `fire_alarm_start` | 15 / 30 (CERRADA) | s |
| Fuego | `fire_exit_unlock` | 120 (CERRADA). Lo que tiene que arder para que se abra la salida de emergencia | s |
| Fuego | `fire_exit_relock_delay` | 15 (CERRADA). Lo que tarda en cerrarse desde que se apaga | s |
| Fuego | `fire_cooldown` | 120 (CERRADA). Desde que se apaga | s |
| Fuego | `smoke_view_distance` | 6. A lo que el humo lo tapa todo, para el chef | m |
| Fuego | `smoke_view_distance_ingredients` | 25. Lo mismo, para los ingredientes | m |
| Fuego | `extinguisher_range` | 3. A cuánto alcanza a un ingrediente | m |
| Fuego | `extinguisher_fire_range` | 2. A cuánto alcanza al fuego | m |
| Fuego | `extinguisher_hold` | 2. Lo que tarda en apagarlo | s |
| Fuego | `extinguisher_recharge_hold` | 5 | s |
| Corte de luz | `power_cut_hold` / `power_restore_hold` | 3 / 8. Los 8 s, CERRADA | s |
| Veterano | `missions_per_ingredient` | 3 (CERRADA) | — |
| Veterano | `missions_for_map` | 7 (CERRADA). Las del equipo | — |
| Veterano | `veteran_hide_distance` | 8 (CERRADA) | m |
| Veterano | `veteran_view_angle` | 120. 60 a cada lado de donde mira | ° |
| Premios | `cling_film_duration` | 10 (CERRADA) | s |
| Premios | `butter_grace_time` | 3 (CERRADA) | s |
| Premios | `ham_knife_stun` | 4 (CERRADA) | s |
| Premios | `ham_knife_cooldown` | 20 (CERRADA) | s |
| Trampilla | `hatch_open_duration` | 30 (CERRADA) | s |
| Platos | `cook_duration` | 60 (CERRADA) | s |
| Platos | `dish_trash_hold` | 3 (CERRADA). También para vaciar un aparato | s |
| Ventajas | `rush_chili_speed_factor` | 1,15 (CERRADA) | × |
| Ventajas | `quick_marinade_duration` | 60 (CERRADA) | s |
| Ventajas | `keen_nose_range` / `keen_nose_duration` | 10 / 5 (CERRADA) | m / s |
| Ventajas | `long_spaghetti_grab_range` | 2,2 (CERRADA) | m |
| Ventajas | `fireproof_put_out_hold` | 4 (CERRADA) | s |
| Ventajas | `express_cook_duration` | 10 (CERRADA) | s |
| Ventajas | `lock_tart_duration` | 30 (CERRADA) | s |
| Ventajas | `sous_croissant_item_slots` | 5 (CERRADA) | — |
| Ventajas | `chef_disguise_duration` | 60 (CERRADA) | s |
| Voz | `voice_clear_radius` / `voice_max_radius` | 5 / 15 | m |
| Voz | `voice_wall_clear_radius` / `voice_wall_max_radius` | 2 / 6 | m |
| Ruido | `footstep_radius_crouch` / `footstep_radius_walk` / `footstep_radius_sprint` | 2 / 6 / 12 | m |
| Ruido | `chef_footstep_radius_stand` / `chef_footstep_radius_crouch` | 12 / 2 | m |
| Ruido | `sfx_wall_radius_factor` | 0,4 | × |
| Música | `music_tension_start` / `music_tension_full` | 15 / 6 | m |
| Música | `music_tension_start_chef_crouched` / `music_tension_full_chef_crouched` | 6 / 2 | m |

Cuando `smell_wall_radius_by_phase` es mayor que 0, fija también hasta dónde se oye el Olfato tras un muro, en lugar de `sfx_wall_radius_factor`.

### A.2 `CharacterData` de los ingredientes (`data/characters/*.tres`)

Los cuatro comparten todos los valores salvo `captures_to_eliminate`. Los del cuerpo y la cámara dependen del tamaño (A.5).

| Campo | Valor | Unidad |
|---|---|---|
| `walk_speed` | 4,0 | m/s |
| `sprint_speed` | 6,5 | m/s |
| `crouch_speed` | 2,0 | m/s |
| `stamina_duration` | 4 | s |
| `stamina_regen_delay` | 1,5 | s |
| `stamina_refill_time` | 3 | s |
| `can_jump` | Sí | — |
| `jump_height` | 1,3 | m |
| `gravity` | 18 | m/s² |
| `coyote_time` | 0,15 | s |
| `jump_buffer` | 0,15 | s |
| `air_control` | 0,8 | × |
| `fov_horizontal` | 90 | ° |
| `flashlight_range` / `flashlight_angle` | 12 / 45 | m / ° |
| `captures_to_eliminate` | 2 (Filete: 3) (CERRADA) | — |

### A.3 `CharacterData` del chef

La velocidad de pie viene de `chef_speed_by_phase`. La gravedad y el control en el aire solo cuentan al caer (`B3-D46`).

| Campo | Valor | Unidad |
|---|---|---|
| `crouch_speed` | 3,5 | m/s |
| `can_jump` | No | — |
| `step_height` | 0,4 | m |
| `gravity` | 18 | m/s² |
| `air_control` | 0,8 | × |
| `body_height` / `body_height_crouched` | 2,2 / 1,5 | m |
| `body_radius` | 0,5 | m |
| `camera_height` / `camera_height_crouched` | 1,9 / 1,3 | m |
| `fov_horizontal` | 120 | ° |

### A.4 `AbilityData` (`data/abilities/*.tres`)

| Habilidad | Campo | Valor | Unidad |
|---|---|---|---|
| Camuflaje | `disguise_hold_time` | 1,5 | s |
| Camuflaje | `cooldown` | 8 | s |
| Rodar | `max_duration` | 2 | s |
| Rodar | `cooldown` | 6 | s |
| Rodar | `flat_speed` | 5 | m/s |
| Rodar | `slope_min_angle` | 5 | ° |
| Rodar | `slope_acceleration` | 6 | m/s² |
| Rodar | `max_speed` | 10 | m/s |
| Rodar | `steering_factor` | 0,2 | × |
| Visión | `radius` | 15 | m |
| Visión | `highlight_duration` | 5 | s |
| Visión | `cooldown` | 15 | s |
| Embestida | `distance` | 4 | m |
| Embestida | `duration` | 0,3 | s |
| Embestida | `push_distance` | 3,5 | m |
| Embestida | `push_height` | 0,4 | m |
| Embestida | `tumble_distance` | 1,5 | m |
| Embestida | `knockdown_duration` | 1,5 | s |
| Embestida | `cooldown` | 8 | s |

### A.5 `IngredientSize` (`data/characters/sizes/*.tres`)

En metros (`B3-D70`). El autor aún tiene que elegir un tamaño (`B3-D69`): entonces, los otros dos desaparecen.

| Campo | 75 % | 65 % | 50 % |
|---|---|---|---|
| `gap_height` | 0,55 | 0,49 | 0,40 |
| `body_height` | 0,75 | 0,65 | 0,50 |
| `body_height_crouched` | 0,45 | 0,39 | 0,30 |
| `body_radius` | 0,23 | 0,20 | 0,15 |
| `camera_height` | 0,64 | 0,55 | 0,43 |
| `camera_height_crouched` | 0,34 | 0,29 | 0,23 |

### A.6 `ItemData` (`data/items/*.tres`)

Los objetos que se pueden llevar, por su identificador. Los metálicos y la vajilla son ruidosos. Lo que hace cada uno al golpear (§7.4) va en la última columna: los que manchan llevan su color en `stain`. El aspecto (`form`, `size`, `colour`) es provisional hasta que cada uno tenga su modelo, y no se ajusta aquí.

| Objetos | Chef | Ingredientes | Ruidoso | Al golpear |
|---|---|---|---|---|
| `salt`, `pepper`, `soy_sauce`, `chili`, `honey`, `parsley`, `mustard`, `vinegar`, `coffee`, `meat`, `flour`, `bell_pepper`, `cheese`, `garlic`, `onion`, `pasta`, `bread`, `milk`, `chocolate`, `corn`, `butter`, `rubber_band`, `oil`, `rag` | Sí | Sí | No | — |
| `tomato`, `egg` | Sí | Sí | No | Mancha |
| `chickpeas`, `knife`, `skewer`, `blowtorch` | Sí | Sí | Sí | — |
| `plate` | Sí | Sí | Sí | Se rompe |
| `trap`, `extinguisher` | Sí | No | Sí | — |
| `fuse`, `panel_key`, `hatch_key`, `hatch_map`, `cling_film`, `preservative`, `butter_bar` | No | Sí | No | — |
| `ham_knife` | No | Sí | Sí | — |

Cuántos hay (`copies`) y en qué zonas se sortean (`zones`). Los que no salen aquí los pone su propia regla.

| Objetos | Copias | Zonas |
|---|---|---|
| `salt`, `pepper`, `soy_sauce`, `chili`, `honey`, `parsley`, `mustard`, `vinegar`, `oil` | 1 | `dining_room` |
| `plate` | 8 | `main_kitchen`, `dining_room` |
| `knife`, `skewer` | 2 | `main_kitchen`, `dining_room` |
| `tomato`, `egg` | 3 | `main_kitchen`, `cold_room` |
| `meat`, `bell_pepper`, `cheese`, `garlic`, `onion`, `milk`, `butter` | 1 | `main_kitchen`, `cold_room` |
| `flour`, `pasta`, `chickpeas`, `coffee`, `bread`, `corn`, `chocolate` | 1 | `main_kitchen`, `storage` |
| `rag` | 2 | `main_kitchen`, `staff_room` |
| `rubber_band` | 2 | `staff_room` |
| `panel_key`, `hatch_key` | 1 | `staff_room` |
| `blowtorch` | 1 | `loading_bay` |
| `trap` | 2 (CERRADA) | `storage` |

### A.7 `VoiceFilterData` (`data/voice/voice_filter.tres`)

Cuánto cambia la voz del chef disfrazado (`B3-D123`, §5.6).

| Campo | Valor | Unidad |
|---|---|---|
| `strength` | 1 | de 0 a 1; con 0 no hay filtro |
| `max_semitones` | 9 | semitonos |
| `max_gain_db` | 9 | dB |
| `unknown_semitones` | 4 | semitonos; si aún no se ha oído al imitado |

### A.8 `MissionData` (`data/missions/*.tres`)

Las misiones del veterano (§7.9), por su identificador. Solo las de traer algo tienen valores: qué puede pedir (`objects`) y cuántas cosas a la vez (`asked_count`).

| Misión | Puede pedir | A la vez |
|---|---|---|
| `bring_skewer` | `tomato`, `meat`, `bell_pepper`, `cheese`, `garlic`, `onion`, `bread` | 3 |
| `bring_condiment` | Los 8 condimentos | 1 |
| `bring_ingredients` | Los 16 ingredientes de receta: `tomato`, `egg`, `meat`, `chickpeas`, `coffee`, `flour`, `bell_pepper`, `cheese`, `garlic`, `onion`, `pasta`, `bread`, `milk`, `chocolate`, `corn`, `butter` | 2 |

### A.9 `RecipeData` (`data/recipes/*.tres`)

Los platos del chef (§6.6), por su identificador: qué llevan (`ingredients`), en qué aparato (`appliance`) y en qué página del libro van (`difficulty`). Son CERRADOS (`B3-D101`).

| Plato | Ingredientes | Aparato | Dificultad |
|---|---|---|---|
| Pastel camaleón (`chameleon_cake`) | `bell_pepper`, `cheese`, `egg`, `flour` | `oven` | Difícil |
| Adobo relámpago (`quick_marinade`) | `vinegar`, `garlic`, `chili`, `salt` | `pot` | Difícil |
| Chili de las prisas (`rush_chili`) | `chili`, `tomato`, `coffee`, `meat` | `pan` | Difícil |
| Estofado de piel dura (`tough_stew`) | `meat`, `chickpeas`, `pepper`, `onion`, `rubber_band` | `pot` | Difícil |
| Helado ignífugo (`fireproof_ice_cream`) | `milk`, `chocolate`, `egg` | `fridge` | Media |
| Sopa de nariz fina (`keen_nose_soup`) | `garlic`, `onion`, `vinegar` | `pot` | Media |
| Espaguetis larguiruchos (`long_spaghetti`) | `pasta`, `tomato`, `cheese` | `pot` | Media |
| Caldo exprés (`express_broth`) | `onion`, `salt` | `pot` | Fácil |
| Tarta cerrojo (`lock_tart`) | `flour`, `egg` | `oven` | Fácil |
| Palomitas chivatas (`snitch_popcorn`) | `corn`, `butter` | `microwave` | Fácil |
| Cruasán de pinche (`sous_croissant`) | `flour`, `butter` | `oven` | Fácil |
| Fondue pegajosa (`sticky_fondue`) | `cheese`, `bread` | `microwave` | Fácil |
