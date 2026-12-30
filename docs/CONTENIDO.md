# CONTENIDO — Eat your friends!

Especificación del hito **«Contenido»**, que va entre M7 y M8. Recoge la sesión de preproducción del 28 y 29 de diciembre de 2026.

No sustituye a `builds/PENDIENTES.md`: lo anotado allí sigue en pie, menos la cámara en primera persona real (A1), que ya está hecha. La eliminación de este documento (§5.3) resuelve su punto B1.

---

## 0. Cómo usar este documento

### 0.1 Marcas

| Marca | Significa | Cómo registrarlo en `DECISIONS.md` |
|---|---|---|
| **[A]** | Lo decidió el autor | Decide «Autor». La regla, CERRADA; sus números, INICIAL |
| **[S]** | Supuesto del asistente que el autor vio y no corrigió | INICIAL, decide «Asistente» |
| **[P]** | Propuesta escrita al redactar. **El autor no la ha visto** | A CONFIRMAR. Impleméntala de forma fácil de cambiar |

Un título o una tabla con marca la aplica a todo lo que contiene, salvo lo que lleve otra.

El 2026-12-30 el autor contestó a las propuestas y dio el OK a las demás, que ahora son **[S]** (#291). Quedan **[P]** los sonidos y los modelos (§13.5), que tiene que elegir él, y lo propuesto después.

### 0.2 Antes de programar

1. El autor aprobó los cambios de decisiones de §1. Para la barrera de fusión, abre una issue `decision-change` con esa tabla y pide al autor que la confirme allí.
2. Pasa este contenido a `GDD.md`, `TECH_SPEC.md`, `DECISIONS.md` y `CLAUDE.md`, con IDs nuevos según la numeración de cada bloque.
3. Las reglas de siempre siguen: números en `data/`, textos en `translations.csv` (inglés y español), el anfitrión decide, RPC solo en `network/` y `gameplay/`, eventos nuevos en la tabla del EventBus, seis autoloads.
4. Una issue por tarea, con los criterios de §15.

### 0.3 Hito y orden de trabajo

- **[S]** Se llama «Contenido», va entre M7 y M8 sin renumerar los demás y se etiqueta `v0.8.5`.
- **[S]** Orden:
  1. Tamaño, agacharse y cámara real (A1).
  2. Objetos.
  3. Muebles y reparto.
  4. Captura: agarre, aliño y comer.
  5. Trampas.
  6. Fuego y apagón.
  7. Veterano, premios y trampilla.
  8. Recetas del chef.
  9. Disfraz (el de mayor riesgo).

---

## 1. Cambios sobre decisiones existentes

| ID | Estado actual | Hoy dice | Pasa a ser |
|---|---|---|---|
| `B2-D02` + regla 12 de `CLAUDE.md` | CERRADA | No hay bots ni IA | Única excepción: el veterano se esconde cuando ve al chef. Es decorativo. Sigue sin haber detección ni persecución en ningún otro sistema |
| `B2-D06` | CERRADA | Una ruta de escape | Tres rutas: puerta principal, salida de emergencia y trampilla |
| `B2-D21` | CERRADA | M0 a M9 en orden | Se intercala el hito «Contenido» |
| `B3-D02` | CERRADA | Voz de proximidad universal | Con la alarma de incendios, el chef no oye a los ingredientes |
| `B3-D11` | CERRADA | Linterna útil solo en el almacén | También durante un apagón |
| `B3-D12` | CERRADA | Chef a 6,5 m/s, grande | El Chili le sube un 15 %. Con el Disfraz tiene el tamaño de un ingrediente |
| `B3-D13` | CERRADA | 1 s de espera al fallar el agarre | Sin espera ni animación al fallar |
| `B3-D14`, `B3-D37` | CERRADA, INICIAL | El olfato enseña rastros, no posiciones | La Sopa de nariz fina añade siluetas, también tras muros |
| `B3-D07` | CERRADA | El último superviviente se revela cada 10 s | Con la alarma de incendios, no |
| `B3-D14` | CERRADA | Oler enseña el rastro y gasta la espera | Con la alarma solo sale «Huele a quemado», y no la gasta |
| `B3-D20` | CERRADA | Eliminado a la 2.ª captura; el Filete, a la 3.ª | El bote de conservante da una más |
| `B3-D61` | CERRADA | Un derribo suelta el fusible | Solo suelta el objeto activo |
| `B3-D18` | CERRADA | Macerado de 90 s desde que se coloca | Empieza al aliñar. Se elimina cuando el chef se lo come |
| `B3-D27` | CERRADA | El chef no salta | Disfrazado de ingrediente, sí |
| `B3-D33` | INICIAL | No se libera a nadie durante el transporte | Un ataque al chef libera a quien lleva |
| `B3-D41`, `B3-D59` | INICIAL | Disfraz con 1-4, activación instantánea | Rueda con Q y 1,5 s manteniendo Q |
| `B3-D51` | INICIAL | No se puede soltar a propósito | Se suelta con G |
| `B4-D03` | CERRADA | El almacén es el único sitio oscuro | El apagón oscurece todo |
| `B4-D15` | INICIAL | La tensión sigue al chef | Ignora al chef disfrazado (§11) **[S]** |
| `B4-D36` | INICIAL | Una tarea completada se oye a 12 m | Con las Palomitas chivatas, el chef la oye desde cualquier sitio |
| `B7-D06` | CERRADA | HUD minimalista | Se añaden huecos de objetos, progreso al liberarse y ventajas activas **[S]** |
| `B7-D10` | INICIAL | Teclas por defecto | Teclas nuevas (§3.1) y se puede asignar la rueda |

---

## 2. Tamaño de los ingredientes y agacharse

- **[A]** Preparar tres tamaños, al 75, 65 y 50 %, con un ajuste de depuración para cambiarlos. El autor elige jugando.
- **[S]** Se escalan a la vez altura, radio y cámara. No cambian velocidades ni salto.

| Campo de `CharacterData` | 100 % (hoy) | 75 % | 65 % | 50 % |
|---|---|---|---|---|
| `body_height` | 1,00 | 0,75 | 0,65 | 0,50 |
| `body_height_crouched` | 0,60 | 0,45 | 0,39 | 0,30 |
| `body_radius` | 0,30 | 0,23 | 0,20 | 0,15 |
| `camera_height` | 0,85 | 0,64 | 0,55 | 0,43 |
| `camera_height_crouched` | 0,45 | 0,34 | 0,29 | 0,23 |
| Altura de los huecos **[S]** | 0,80 | 0,55 | 0,49 | 0,40 |

- **[A]** Los huecos de ingredientes se bajan: hay que agacharse para cruzarlos.
- **[A]** El ingrediente agachado va **en cuclillas, casi a ras de suelo**, con las piernas abiertas y los brazos apoyando. El chef también tiene su animación de agacharse. Ya no vale aplastar el modelo.
- **[S]** Los disfraces de la Seta no cambian de tamaño. La altura máxima pisable sigue en 2,2 m.
- A comprobar en la prueba: al 50 %, si el chef los ve y los agarra con comodidad.

---

## 3. Sistema de objetos

### 3.1 Reglas y teclas

| Acción (`id`) | Tecla | Regla |
|---|---|---|
| Coger (`interact` / `grab`) | E | El chef primero agarra si hay un ingrediente a tiro; si no, coge el objeto apuntado **[S]** |
| Usar (`use_item`) **[A]** | Clic izq. | Usa el objeto activo |
| Soltar (`drop_item`) **[A]** | G | Suelta el activo |
| Lanzar (`throw_item`) **[A]** | Clic der. | Mantener carga; soltar lanza. 100 % a los 3 s, en línea (1,5 s = 50 %) |
| Cambiar (`slot_1`…`slot_5`, `slot_next`, `slot_prev`) **[A]** | 1-5 y rueda | 4 y 5 solo con el Cruasán |

- **[A]** El ingrediente lleva **2** objetos y el chef **3**.
- **[A]** Alcance máximo del lanzamiento: **15 m**, o **25 m** si quien lanza lleva una goma elástica.
- **[S]** La goma no se gasta al lanzar y ocupa su hueco. Sirve a quien la lleve, para el objeto activo.
- **[S]** Solo se ve el objeto activo. Con los huecos llenos, E no coge nada. El fusible ocupa un hueco.
- **[S]** Se puede coger todo lo suelto, salvo las sartenes de los puestos y los objetos que imita la Seta.
- **[S]** Un objeto en un sitio inaccesible vuelve a su origen a los 5 s.
- **[A]** Un impacto solo tiene el efecto propio del objeto.
- **[A]** Ruido al caer: **6 m** los pequeños y **12 m** metal y vajilla. Los platos se rompen.
- **[A]** Un **derribo** suelta el objeto activo. Una **captura**, todos.
- **[S]** Eliminación, desconexión y fuga sueltan todo, como hoy.
- **[A]** El chef que carga a un ingrediente conserva sus objetos, pero no los usa.

### 3.2 Catálogo

«Gasta» = desaparece al usarse y reaparece en otro sitio a los **60 s** **[A]**, salvo los condimentos.

| Objetos (`id`) | Chef | Ingr. | Gasta | Para qué |
|---|---|---|---|---|
| Sal, pimienta, soja, chile, miel, perejil, mostaza, vinagre (`salt`, `pepper`, `soy_sauce`, `chili`, `honey`, `parsley`, `mustard`, `vinegar`) | Sí | Sí | Al cocinar o aliñar | Aliñar y cocinar |
| Tomate, huevo (`tomato`, `egg`) | Sí | Sí | Sí | Recetas. Lanzados, manchan la pantalla 2 s **[A]** |
| Café, carne, harina, pimiento, queso, ajo, cebolla, pasta, pan, garbanzos, leche, chocolate, maíz, mantequilla (`coffee`, `meat`, `flour`, `bell_pepper`, `cheese`, `garlic`, `onion`, `pasta`, `bread`, `chickpeas`, `milk`, `chocolate`, `corn`, `butter`) | Sí | Sí | Sí | Recetas y misiones |
| Cuchillo (`knife`) | Sí | Sí | Sí | Atacar al chef y cortar cables |
| Plato (`plate`) | Sí | Sí | Se rompe | Atacar al chef |
| Pincho (`skewer`) | Sí | Sí | Al entregarlo **[S]** | Misión de la brocheta. Futuras tareas |
| Goma elástica (`rubber_band`) | Sí | Sí | Al cocinar | Tirachinas, Estofado y futuras tareas |
| Aceite, trapo, soplete (`oil`, `rag`, `blowtorch`) | Sí | Sí | Al prender **[S]** | Fuego |
| Trampa (`trap`) | Sí | **No** | No | §6 |
| Extintor (`extinguisher`) | Sí | **No** **[S]** | Se vacía | §7.3 |
| Fusible (`fuse`) | **No** | Sí | Como hoy | Tarea |
| Llave del cuadro, llave de la trampilla (`panel_key`, `hatch_key`) | **No** | Sí | Sí | Apagón y trampilla |
| Mapa (`hatch_map`) | **No** | Sí | No | §9.4 |
| Premios del veterano (§9.3) | **No** | Sí | Según premio | |

Que el chef coja utensilios y cosas para el fuego es **[S]**.

`butter` (ingrediente de receta) y `butter_bar` (premio) son objetos distintos.

### 3.3 Condimentos

- **[A]** Hay **un bote** de cada uno. En el almacén hay **cajas** de las que sacar otro.
- **[S]** Las cajas son infinitas y solo las usa el chef. Al sacar un bote nuevo, el anterior desaparece.
- **[A]** Cocinar gasta el bote. El chef saca otro de la caja.
- **[A]** Aliñar también lo gasta. Si no hay otro bote a mano, el chef tiene que ir a buscarlo a las cajas del almacén.

---

## 4. Muebles, cajones y reparto

- **[A]** Cajones y muebles con puerta se abren y cierran con E.
- **[A]** Abiertos, **cortan el paso al chef**; los ingredientes pasan.
- **[A]** Si un ingrediente cabe, salta dentro y cierra desde dentro. Sin animación propia.
- **[S]** Cabe uno por hueco. Cerrado, **protege del agarre**: el chef tiene que abrirlo. El olfato sigue revelando a quien está dentro.
- **[A]** A los cajones altos se llega subiendo a encimeras o cajas.
- **[A]** Los objetos se **sortean por zonas** al empezar, con mínimos garantizados.

**[A]** Lo de la cocina principal y el comedor. **[S]** Las demás zonas y las cantidades:

| Zona | Puede aparecer |
|---|---|
| Cocina principal | Ingredientes de receta, cubiertos y herramientas de cocina |
| Almacén | Harina, pasta, garbanzos, café, pan, maíz, chocolate, cajas de condimentos |
| Cámara frigorífica | Carne, huevo, leche, mantequilla, queso, verduras |
| Comedor | Solo cubiertos y condimentos, con el aceite |
| Oficina y vestuario | Gomas, trapo, llaves |
| Callejón | Soplete, extintor con su estación de recarga |

- **[A]** Cubiertos: cuchillo, pincho y plato (#260). **[S]** Herramientas de cocina: trapo.
- **[A]** Si no está claro dónde va un objeto, se pregunta al autor en una issue `question` y se sigue trabajando. Mientras tanto, va en la zona que más se le parezca.

Copias mínimas: platos 8; tomate y huevo 3; cuchillo, trapo, pincho y goma 2; el resto, 1.

---

## 5. Captura

### 5.1 Agarre **[A]**

Si falla, no hay espera ni animación ni sonido. Solo se anima el agarre que atrapa a alguien. Desaparecen `grab_miss_cooldown`, `notify_grab_missed`, el evento `grab_missed` y la animación de fallo.

### 5.2 Aliño y macerado

- **[A]** En la cocina hay un **libro de recetas** con una pestaña por cada jugador ingrediente, con su nombre. Dice qué preparación le toca en esa partida (p. ej. soja y chile). Lo puede leer cualquiera.
- **[S]** Cada preparación son 2 condimentos distintos de los 8, sorteados en cada partida.
- **[S]** El chef aplica cada uno con clic izquierdo sobre el puesto, con el bote activo. **[A]** El bote se gasta (§3.3).
- **[A]** Los **90 s** empiezan con la preparación completa. Antes, el capturado espera **sin límite**.
- **[A]** Lo aliñado **se conserva** tras un rescate.
- **[A]** Al acabar el tiempo, el plato queda **listo**, pero no está eliminado: se le puede rescatar hasta que el chef se lo coma.

### 5.3 Comer

- **[A]** Todo eliminado acaba comido por el chef, con animación. Sin sangre ni heridas (`B4-D13`).
- **[S]** El plato listo se come con E en su puesto. Cuenta desde el primer bocado.
- **[A]** En la captura que llega al límite, se lo come en el acto. **[S]** El plato listo tarda lo mismo.
- **[A]** El chef está **3 s** quieto comiendo.
- **[S]** Si no queda ningún ingrediente libre, todos se eliminan al instante (`B3-D24`) y se ve comer al último antes de los resultados. A quien se desconecta no se lo come.
- **[S]** La campana de servir se levanta cuando el plato queda listo.

---

## 6. Trampas

- **[A]** Un solo tipo, **2 unidades**. Solo el chef las coge y las coloca.
- **[A]** A **3 m o más** de puestos y salidas (**[S]** las tres), nunca dentro de un hueco.
- **[A]** Casi invisibles para los ingredientes. **[S]** El chef las ve con normalidad.
- **[A]** Salir: ayuda de un compañero, o solo, con **15 secuencias W-A-S-D en orden**. Una tecla que no toca no avanza: hay que pulsar la que falta. Usa las acciones de movimiento, aunque estén remapeadas.
- **[S]** El compañero mantiene E **2,5 s**. El progreso propio no se pierde.
- **[A]** El atrapado solo puede mirar, hablar y liberarse.
- **[S]** Cuenta como libre y el chef puede agarrarlo. El chef no cae en sus trampas. Rodando o embistiendo, sí se cae.
- **[A]** Lanzarle **cualquier objeto** la hace saltar: queda desactivada hasta que el chef la recoge y la pone en otro sitio. **[S]** Igual tras atrapar a alguien.
- **[A]** Al saltar, el chef la oye desde su dirección, esté donde esté. Con la alarma, no.

---

## 7. Fuego y salida de emergencia

### 7.1 Prender

- **[A]** Hacen falta **aceite y algo que arda** (trapo o soplete), en un fogón.
- **[S]** Clic izquierdo en el fogón con el aceite activo y después con lo que arda.
- **[S]** Como mucho un fuego a la vez.

### 7.2 Mientras arde

| Desde | Efecto |
|---|---|
| 15 s | **[A]** Humo en la cocina principal: el chef ve menos (**[S]** unos 6 m). Los ingredientes casi no lo notan |
| 30 s | **[A]** Humo en todo el interior y alarma de incendios. El chef no oye pasos, ruidos de objetos ni voces de ingredientes, y no recibe avisos de trampas ni posiciones reveladas |
| 30 s | **[A]** Al oler, lee «Huele a quemado». **[S]** No gasta la espera |
| 2 min | **[A]** Se desbloquea la **salida de emergencia**, en el comedor |

### 7.3 Extintor

- **[A]** El chef apaga con el extintor, que hay que ir a buscar. **[S]** Manteniendo clic izquierdo 2 s a menos de 2 m.
- **[A]** Usado contra un ingrediente, **lo derriba** y **se gasta**. Se recarga en la estación que hay donde aparece.
- **[S]** Apagar fuegos no lo gasta. Vacío no apaga ni derriba. Recargar: E 5 s.
- **[S]** Alcance contra ingredientes 3 m; derribo de 1,5 s, como el de la Embestida.

### 7.4 Al apagar

- **[S]** Humo y alarma acaban al instante.
- **[A]** La salida de emergencia se bloquea **15 s** después.
- **[A]** Pasan **2 min** antes de poder prender otro.

---

## 8. Corte de luz

- **[A]** Cuadro general en el almacén. Hacen falta la **llave del cuadro** y un **cuchillo**. Los dos se gastan y reaparecen a los 60 s.
- **[S]** Mantener E 3 s en el cuadro llevando ambos.
- **[A]** Sin límite de veces ni espera.
- **[A]** Queda una luz roja tenue, se **congela el macerado** y se **apagan los fogones**: se extingue el fuego y no se puede prender otro.
- **[S]** También se paran las recetas en todos los aparatos, sin perder lo cocinado.
- **[S]** Cuenta como apagar el fuego (§7.4). Se puede seguir aliñando y comiendo.
- **[A]** El chef la devuelve manteniendo E **8 s** en el cuadro.

---

## 9. Veterano, misiones y trampilla

### 9.1 El veterano (`Veteran`)

- **[A]** Un ingrediente viejo. Su sitio se sortea al empezar y no cambia.
- **[A]** Cuando **ve al chef** a 8 m o menos, **se esconde**. Es ambientación. No se le puede atrapar.
- **[A]** Si el chef no está en su campo de visión, no se esconde: por la espalda no se entera. Un muro en medio también se lo tapa.
- **[S]** Su campo de visión es de 120°, 60° a cada lado de donde mira.
- **[S]** Se mete en su armario, y sale cuando el chef se aleja a más de 8 m. Escondido no atiende. El chef disfrazado no lo asusta.

### 9.2 Misiones

- **[A]** La ruta es opcional. Cada ingrediente tiene **una misión activa**, distinta de las de los demás.
- **[A]** No se puede cambiar. Si se vuelve imposible, el veterano la cambia.
- **[A]** Máximo **3 por ingrediente**. Si por las eliminaciones ya no se puede llegar a 7, los demás pueden hacer más de 3; el premio sigue siendo uno.
- **[S]** Toda misión se entrega volviendo a hablar con él. Las de eliminados ya entregadas cuentan para el equipo.

| # | Tipo | Misión (`id`) | Se cumple cuando… **[S]** |
|---|---|---|---|
| 1 | Traer | `bring_skewer` | Entrega un pincho con las 3 piezas pedidas. Cada pieza se pincha con **clic** con el pincho activo **[A]** |
| 2 | Traer | `bring_condiment` | Entrega el condimento pedido |
| 3 | Traer | `bring_ingredients` | Entrega los 2 ingredientes de receta pedidos |
| 4 | Fastidiar | `hit_chef_plate` | Acierta al chef con un plato |
| 5 | Fastidiar | `stain_chef` | Mancha al chef con tomate o huevo |
| 6 | Fastidiar | `trash_dish` | Tira un plato que el chef está cocinando |
| 7 | Compañero | `egg_friend` | Acierta a un compañero con un huevo |
| 8 | Proeza | `start_fire` | Prende un fuego |
| 9 | Proeza | `cut_power` | Corta la luz |
| 10 | Proeza | `disable_trap` | Desactiva una trampa |

**[S]** `trash_dish` y `disable_trap` dependen de lo que haga el chef. El veterano solo las da si en ese momento hay un plato cocinando o una trampa puesta, y las cambia si dejan de estarlo.

### 9.3 Premios

**[A]** Al entregar la 3.ª misión, el ingrediente recibe uno al azar, **sin repetir** en la partida.

| Premio (`id`) | Efecto |
|---|---|
| Film transparente (`cling_film`) | Invisible 10 s. Un uso. **[S]** Sus pasos se oyen, el olfato lo revela y se le puede agarrar |
| Bote de conservante (`preservative`) | Una captura más antes de ser eliminado. **[S]** Se usa en uno mismo y se gasta |
| Barra de mantequilla (`butter_bar`) | Se usa en uno mismo o en un aliado: el siguiente agarre resbala y da **3 s** sin poder ser agarrado. **[S]** Se gasta al usarla |
| Cuchillo jamonero (`ham_knife`) | Aturde al chef **4 s**. No se gasta; **20 s** de espera |

**[S]** Ocupan un hueco, se caen, otro ingrediente puede cogerlos y el chef no. El jamonero también hace soltar al capturado y corta cables.

### 9.4 Mapa y trampilla

- **[A]** Quien entrega la **7.ª misión** del equipo recibe el **mapa**: un objeto que se lleva y se pasa. Quien lo tiene en la mano ve la trampilla.
- **[A]** La trampilla es invisible para los ingredientes. El chef la ve siempre.
- **[A]** Se abre con la llave. Basta con saber dónde está, aunque sea de oídas.
- **[A]** Queda abierta **30 s** para cualquier ingrediente. La llave se gasta y reaparece a los 60 s.
- **[S]** Su sitio se sortea entre puntos del nivel. Se abre con E sobre ella, con la llave activa. **[A]** No se oye al abrirse.

---

## 10. Recetas del chef

### 10.1 Reglas

- **[A]** El libro tiene un apartado aparte con estas recetas y su ventaja. Lo puede leer cualquiera.
- **[A]** Cada receta se cocina **60 s**. Acabada, espera sin estropearse. La ventaja se obtiene al comerla.
- **[A]** Las ventajas duran toda la partida y se **acumulan, una de cada**. Las de un uso se consiguen cocinando de nuevo.
- **[A]** Un ingrediente puede **tirar** el plato que se cocina manteniendo E **3 s**. Se pierden los ingredientes.
- **[S]** El chef mete los ingredientes uno a uno con clic izquierdo. Un plato por aparato. Comer son 3 s quieto.
- **[S]** Aparatos: sartén, horno, olla, microondas y nevera. Las sartenes de los puestos de maceración no cuentan.

### 10.2 Recetario **[A]**

| Receta (`id`) | Ingredientes | Aparato | Ventaja | Dificultad |
|---|---|---|---|---|
| Chili de las prisas (`rush_chili`) | chili, tomato, coffee, meat | Sartén | +15 % de velocidad (6,5 → 7,48; fase 3: 7,0 → 8,05) | Difícil |
| Pastel camaleón (`chameleon_cake`) | egg, flour, bell_pepper, cheese | Horno | Un uso del Disfraz (§11) | Difícil |
| Adobo relámpago (`quick_marinade`) | vinegar, garlic, chili, salt | Olla | El macerado pasa de 90 a 60 s | Difícil |
| Estofado de piel dura (`tough_stew`) | meat, chickpeas, pepper, onion, rubber_band | Olla | Cuchillos y objetos lanzados no le afectan | Difícil |
| Sopa de nariz fina (`keen_nose_soup`) | garlic, onion, vinegar | Olla | Al oler, además del rastro, siluetas a 10 m durante 5 s, también tras muros | Media |
| Espaguetis larguiruchos (`long_spaghetti`) | pasta, tomato, cheese | Olla | Alcance del agarre de 1,8 a 2,2 m | Media |
| Helado ignífugo (`fireproof_ice_cream`) | milk, chocolate, egg | Nevera | El humo no le afecta y apaga sin extintor (E 4 s) | Media |
| Fondue pegajosa (`sticky_fondue`) | cheese, bread | Microondas | Una tercera trampa | Fácil |
| Caldo exprés (`express_broth`) | onion, salt | Olla | La siguiente receta se cocina en 10 s (un uso) | Fácil |
| Tarta cerrojo (`lock_tart`) | flour, egg | Horno | Los muebles que cierra quedan atascados 30 s | Fácil |
| Palomitas chivatas (`snitch_popcorn`) | corn, butter | Microondas | Oye desde dónde se completa cada tarea | Fácil |
| Cruasán de pinche (`sous_croissant`) | flour, butter | Horno | Lleva 5 objetos | Fácil |

**[S]** Con la Tarta, el chef sí puede abrir lo atascado; los ingredientes no, ni desde dentro.

---

## 11. Disfraz del chef

- **[A]** Un uso de **60 s**. El chef elige un ingrediente y se transforma en él.
- **[S]** Se activa con **R** (`chef_disguise`) y una rueda con los ingredientes libres.
- **[A]** Se mueve y salta como él, usa su habilidad y puede coger y usar objetos. **No hace tareas ni misiones.**
- **[A]** Habla con un **filtro de voz** para parecerse al imitado. No hay frases grabadas ni conversión con IA.
- **[S]** El filtro solo se aproxima. Hacer antes un prototipo y que el autor lo escuche.
- **[A]** Se cancela si un ingrediente le ataca o si el chef agarra a alguien. Vuelve a ser chef, con el ingrediente en la mano si lo agarró.
- **[S]** Con el Estofado el ataque no le aturde, pero le quita igualmente el Disfraz.
- **[A]** Si al volver está sobre un mueble, baja al suelo más cercano. **[S]** Igual si está en un hueco o donde no quepa.
- **[S]** Tiene el tamaño de un ingrediente y sus trampas no le afectan.
- **[S]** Para no delatarlo: la música de tensión lo ignora, sus pasos suenan como los del ingrediente y el veterano no se esconde.
- **[S]** Conserva sus objetos. Los que un ingrediente no puede llevar no se ven ni se usan.

---

## 12. Atacar al chef

- **[A]** Armas: **cuchillo** (de cerca) y **plato** (lanzado). El chef queda **aturdido 2 s** y suelta todo, también al capturado.
- **[A]** No hay inmunidad posterior. El cuchillo se gasta.
- **[S]** El liberado aparece libre a los pies del chef, y la captura le sigue contando.
- **[S]** Alcance del cuchillo: 1,5 m. Aturdido, el chef puede mirar y hablar, pero no moverse ni agarrar.

---

## 13. Ajustes a lo que ya existe

### 13.1 Camuflaje de la Seta

- **[A]** Un toque de Q abre una **rueda** de disfraces. Mantener Q la disfraza en **1,5 s**. Disfrazada, un toque de Q lo quita.
- **[S]** Moverse, saltar, soltar Q o recibir un golpe durante los 1,5 s lo cancela sin gastar la espera. Se ve la animación de plantarse.
- **[S]** Un toque dura menos de 0,2 s. Sin elección previa, sale la roca.

### 13.2 Visión de la Zanahoria **[A]**

Marca tareas y sus objetos, llaves de ruta, mapa, veterano, ingredientes macerando y salidas abiertas.

### 13.3 Salidas y finales

| Ruta | Se abre con | Dura |
|---|---|---|
| Puerta principal | Las 4 tareas, como hoy | 30 s y se cierra para siempre |
| Salida de emergencia | Fuego de 2 min | Mientras arda, y 15 s más |
| Trampilla | La llave | 30 s cada vez |

- **[A]** Cerrada la puerta principal, el chef sigue recibiendo posiciones cada 10 s (salvo con la alarma).
- **[S]** El último superviviente puede escapar por cualquier ruta.
- **[S]** Escapar por cualquiera gana igual. El chef gana como hoy: todos los que no escaparon han sido comidos, y al menos uno.
- **[S]** La salida de emergencia tiene el mismo ancho y alto de paso que la principal.

### 13.4 Tarjetas de rol **[S]**

- Ingrediente: «Escapad por la puerta, por la emergencia o por la trampilla. Si atrapan a alguien, rescatadlo. Habla bajito: el chef también oye.»
- Chef: «Atrapa, aliña y cómete a los ingredientes. Cocina platos para mejorar. Vigila fuegos, luces y trampas.»

«Cómo se juega» se actualiza con lo mismo.

### 13.5 Sonido y arte **[P]**

- Sonidos nuevos: comer, cajón, impactos, plato roto, trampa, liberarse, alarma, extintor, cuadro general, cocina lista, misión entregada, aturdimiento. El autor elige (`B4-D21`); hasta entonces, callan.
- Modelos nuevos: objetos del catálogo, muebles que se abren, veterano, trampa, salidas y aparatos. Con licencia y ficha, como siempre.

---

## 14. Valores para `data/`

**[S]** Los nombres. Cada valor lleva la marca de su apartado.

| Sistema | Campo | Valor |
|---|---|---|
| Objetos | `ingredient_item_slots` / `chef_item_slots` | 2 / 3 |
| Objetos | `throw_charge_time` | 3 s |
| Objetos | `throw_max_distance` / `throw_max_distance_band` | 15 / 25 m |
| Objetos | `item_noise_radius_small` / `item_noise_radius_loud` | 6 / 12 m |
| Objetos | `item_respawn_consumed_delay` | 60 s |
| Objetos | `screen_stain_duration` | 2 s |
| Captura | `dressing_condiment_count` | 2 |
| Captura | `marinate_duration` | 90 s |
| Captura | `eat_duration` | 3 s |
| Trampa | `trap_count` / `trap_min_distance` | 2 / 3 m |
| Trampa | `trap_escape_sequences` / `trap_rescue_hold` | 15 / 2,5 s |
| Fuego | `fire_smoke_start` / `fire_alarm_start` / `fire_exit_unlock` | 15 / 30 / 120 s |
| Fuego | `smoke_view_distance` | 6 m |
| Fuego | `fire_exit_relock_delay` / `fire_cooldown` | 15 / 120 s |
| Extintor | `extinguisher_range` / `extinguisher_recharge_hold` | 3 m / 5 s |
| Apagón | `power_cut_hold` / `power_restore_hold` | 3 / 8 s |
| Veterano | `veteran_hide_distance` | 8 m |
| Veterano | `veteran_view_angle` | 120° |
| Misiones | `missions_per_ingredient` / `missions_for_map` | 3 / 7 |
| Trampilla | `hatch_open_duration` | 30 s |
| Premios | `cling_film_duration` / `butter_grace_time` | 10 / 3 s |
| Premios | `ham_knife_stun` / `ham_knife_cooldown` | 4 / 20 s |
| Ataques | `chef_stun_duration` / `knife_range` | 2 s / 1,5 m |
| Recetas | `cook_duration` / `express_cook_duration` | 60 / 10 s |
| Recetas | `dish_trash_hold` | 3 s |
| Disfraz | `chef_disguise_duration` | 60 s |
| Camuflaje | `disguise_hold_time` | 1,5 s |

**[S]** Recursos nuevos: `data/items/`, `data/recipes/`, `data/missions/`.

---

## 15. Criterios de aceptación

**Tamaño**
- GIVEN un ingrediente a cualquiera de los tres tamaños WHEN llega de pie a un hueco THEN no pasa; agachado, sí.

**Objetos**
- GIVEN un ingrediente con 2 objetos WHEN pulsa E sobre un tercero THEN no lo coge.
- GIVEN un clic derecho mantenido 1,5 s sin goma WHEN se suelta THEN el objeto llega a unos 7,5 m, la mitad del máximo.
- GIVEN un ingrediente con 2 objetos WHEN lo derriban THEN cae solo el activo; WHEN lo capturan THEN caen los dos.
- GIVEN un chef apuntando a la llave del cuadro WHEN pulsa E THEN no la coge.

**Muebles**
- GIVEN un ingrediente en un mueble cerrado y al alcance WHEN el chef agarra THEN no lo atrapa.
- GIVEN un cajón abierto WHEN el chef avanza THEN choca; un ingrediente pasa.

**Captura**
- GIVEN un agarre fallado WHEN el chef agarra de nuevo en el siguiente fotograma THEN se admite.
- GIVEN un capturado con 1 condimento de 2 WHEN pasan 5 min THEN el macerado no ha empezado.
- GIVEN un plato listo sin comer WHEN un compañero mantiene E 2,5 s THEN queda libre.

**Trampas**
- GIVEN un atrapado WHEN pulsa W-A-S y después W THEN el avance no cambia hasta que pulsa D.
- GIVEN una trampa puesta WHEN le cae un objeto lanzado THEN queda desactivada y no atrapa.

**Fuego y apagón**
- GIVEN un fuego de 30 s WHEN el chef huele THEN lee «Huele a quemado» y no gasta la espera.
- GIVEN la salida de emergencia abierta WHEN se apaga el fuego THEN se bloquea a los 15 s.
- GIVEN un fuego y un plato macerando WHEN se corta la luz THEN el fuego se apaga y el tiempo no avanza.

**Veterano y trampilla**
- GIVEN 6 misiones entregadas WHEN un ingrediente entrega otra THEN recibe el mapa.
- GIVEN un ingrediente sin mapa con la llave activa WHEN pulsa E en la trampilla THEN se abre 30 s.

**Recetas y Disfraz**
- GIVEN una receta cocinando WHEN un ingrediente mantiene E 3 s THEN se pierde y el chef no obtiene la ventaja.
- GIVEN dos ventajas permanentes WHEN el chef come una tercera distinta THEN conserva las tres.
- GIVEN un chef disfrazado WHEN le clavan un cuchillo THEN vuelve a ser chef.

---

## 16. A vigilar en las partidas

| Riesgo | Si pasa, probar |
|---|---|
| Dos ingredientes con platos dejan al chef aturdido sin parar | Inmunidad de unos segundos |
| Muchas ventajas juntas hacen imparable al chef (con el Chili nadie le deja atrás) | Límite de ventajas, menos velocidad |
| Un capturado espera mucho porque el chef no aliña | Tope de espera |
| Apagones repetidos bloquean el macerado | Espera entre apagones |
| La emergencia es mucho más fácil que las 4 tareas | Más tiempo de fuego o de espera |
| Las partidas pasan de 15-20 minutos (`B2-D11`) | Menos misiones o recetas más rápidas |
| Demasiadas reglas para aprenderlas sin tutorial (pilar P4) | Ayudas en el propio libro y en el veterano |

## 17. No implementar todavía

Tareas futuras con pinchos y gomas, más vidas para los ingredientes, más tipos de trampa y las recetas descartadas.
