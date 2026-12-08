# DungeonChromie

Addon para World of Warcraft: Forever (interfaz 16001). El botón con el reloj de arena en el borde del minimapa abre las 35 mazmorras y alas. También puedes usar `/dchromie`.

La cabecera muestra el retrato 3D de tu personaje, su nombre, hermandad, clase y especialización. En **Grupos**, las mazmorras aparecen en tarjetas ilustradas con su mejor tiempo conocido cuando hay una marca registrada. Usa la rueda o las flechas para cambiar de página y pulsa una tarjeta para abrir su clasificación.

La interfaz utiliza el idioma del cliente. Incluye inglés, alemán, español (España y Latinoamérica), francés, italiano, portugués de Brasil, ruso, coreano, chino simplificado y chino tradicional. Los nombres de personajes, especializaciones declaradas y encuentros recibidos conservan el texto registrado por el grupo.

## Jugar una contrarreloj

1. Esperad juntos junto al portal, ya dentro. El panel indica cuántos integrantes están cerca. Podéis llegar por separado, dar bufos o salir a invocar y volver. Cuando el grupo esté completo y preparado, cualquier integrante puede pulsar **Iniciar** para dar la salida a todo el grupo. Puedes cerrar el aviso con la **X** y recuperarlo desde el botón del minimapa. En mapas con varias alas, selecciona el ala y pulsa **Correr esta ala** para ver el objetivo desde el principio. Puedes elegir antes de iniciar.
2. El panel muestra vuestro tiempo y cuánto falta para el récord. Al matar un jefe muestra su nombre y retrato, y la diferencia respecto al mismo parcial del grupo más rápido, cuando está disponible. Si aún no hay récord, la primera carrera válida establece la referencia.
3. Al derrotar al jefe final se guarda el tiempo desde la salida compartida, incluidos desplazamientos, wipes y rares. Cada encuentro completado conserva su tiempo acumulado y, si el cliente comunicó el inicio, la duración del combate. Puedes mover el cronómetro arrastrándolo.
4. Abre **Grupos**, elige una mazmorra y pulsa una marca para ver nombres, razas, especializaciones, niveles y parciales. Todas las composiciones comparten la misma clasificación para esa mazmorra. Cada intento terminado puede aparecer en ella.

Para puntuar, quien pulse **Iniciar** debe estar cerca del punto de entrada, con todos los integrantes a distancia de seguimiento y sin haber empezado combates. Si WoW oculta las coordenadas tras cruzar el portal, el addon estima la distancia recorrida según la velocidad y el tiempo en movimiento. Permite hasta 50 yardas de recorrido estimado. Si tampoco hay velocidad, detente tras un máximo de cinco segundos de movimiento acumulado. Puedes esperar quieto todo lo necesario. Si has cargado el juego dentro y no se puede verificar la posición, sal y vuelve a entrar por el portal antes de iniciar. Si WoW no informa del número de jefes, un cruce de portal observado permite iniciar junto a la entrada. Una baja o combate previo detectado durante la visita deja el intento en práctica. Si vuelves al mismo mapa después de una visita con progreso conocido, hace falta un reinicio confirmado o un recuento limpio. Al cargar el addon ya dentro, puedes recibir el inicio de un compañero cercano que haya verificado la entrada. El panel muestra el motivo cuando corresponde práctica. Las marcas cronometradas desde la entrada en la beta anterior se guardan aparte.

En el detalle de una marca, pulsa **Mismos jefes** para ver el mejor tiempo entre los grupos que registraron exactamente los mismos encuentros, en cualquier orden. Dentro de esa mazmorra puedes pulsar **Correr esta ruta** para usar su primera marca como objetivo. Si matas un jefe extra, incluido un rare registrado, la carrera queda en su propio recorrido. **Todas las rutas** vuelve a la tabla de la categoría seleccionada.

Se clasifican grupos de dos a cinco jugadores que mantienen sus integrantes durante la carrera. Tu especialización se calcula a partir de la rama con más puntos en la configuración activa y se actualiza al cambiar tus talentos. En caso de empate prevalece la primera rama en el orden del árbol. Para los demás integrantes, el addon usa la especialización que comunica el compañero o la inspección cuando el cliente la facilita. Si queda «Sin determinar», el compañero puede usar `/dchromie spec Escarcha` en su copia y `/dchromie spec auto` para volver a la detección automática. El tiempo y el progreso sobreviven a `/reload`. Una salida breve de un intento en curso conserva el crono al volver al mismo mapa y ala.

En **Ajustes** puedes desactivar por separado los mensajes de inicio, jefe derrotado y fin de carrera que tu addon envía al chat del grupo. Las tres opciones están activadas por defecto y se guardan para todos tus personajes.

## Niveles para clasificar

Cada tarjeta muestra el rango recomendado de la mazmorra o ala. Para clasificar, el nivel de todos los integrantes al pulsar **Iniciar** debe ser conocido y como máximo el extremo superior del rango. Los niveles inferiores pueden participar. En Ventormenta (24–32), un grupo con un personaje de nivel 32 puede clasificar; uno de nivel 33 o superior pasa a práctica. Subir de nivel durante la partida conserva la elegibilidad inicial. En mapas compartidos se aplica el límite del ala completada.

Las marcas antiguas con niveles por encima del máximo o sin nivel verificable siguen en el historial como **Sin clasificar**. Se excluyen de récords, objetivos de ruta y puntuaciones. Rangos tomados del campo `level` de `Data/Dungeons.lua` en la [distribución Forever 3.0.3](https://github.com/andi-74/foreverdungeonjournal-mirror/releases/tag/v2026.12.07.12.45).

## Puntos y marcas compartidas

**Individual** suma la mejor puntuación de cada personaje por mazmorra o ala. Igualar su referencia vale 200 puntos. Se calcula como `max(1, floor(200 × referencia / tiempo del grupo))`, con ambos tiempos en la misma unidad. Al principio se usa la referencia de la tabla. Cuando hay cinco grupos distintos con los mismos encuentros registrados en esa mazmorra o ala, la referencia pasa a ser la mediana de sus mejores tiempos. Cada composición de personajes aporta una sola marca, independientemente del orden de los jugadores o de los jefes. Con una cantidad par de grupos se promedian los dos tiempos centrales. Las nuevas marcas locales y compartidas recalculan también los puntos de las carreras anteriores. Dos cuentas con los mismos registros obtienen los mismos resultados. Con historiales distintos las clasificaciones pueden variar.

### Rutas de Profundidades de Roca Negra

**Al Emperador** incluye todas las carreras que terminan con Thaurissan (referencia inicial de 60:00). **Completo** exige 19 encuentros en la misma carrera, con el Emperador como jefe final (referencia inicial de 120:00). Una limpieza verificada aparece en ambas tablas. Para **Individual** solo se suma la mejor aportación de BRD. Con la referencia inicial, completar la ruta en 117:00 otorga 205 puntos.

La lista requerida es Gerstahn, Roccor, Grebmar, Círculo de la Ley (cualquier variante ordinaria), Loregrain, Incendius, Stilgiss, Fineous, Bael’Gar, Angerforge, Argelmach, Hurley, Phalanx, Ribbly, Plugger, Flamelash, Los Siete, Magmus y Thaurissan. Se puede rescatar a Moira. Los rares y las escoltas son opcionales. Los parciales guardados, también los recibidos de otros jugadores, determinan la categoría. Dentro de BRD puedes abrir la ficha, elegir la categoría y pulsar **Correr esta ruta** para comparar el cronómetro con su récord.

### Referencias de puntuación

Calibración del 4 de diciembre de 2026. La duración recoge parte de la dificultad práctica de llegar al jefe final. Un nivel recomendado más alto no implica por sí solo mayor dificultad relativa. Estas referencias son objetivos de juego; las rutas, el equipo y las misiones pueden cambiar los tiempos observados.

| Mazmorra o ala | Referencia inicial para 200 puntos | Base |
| --- | ---: | --- |
| Sima Ígnea | 30:00 | Provisional |
| Salón de los Feudales | 30:00 | Grabaciones |
| Ruinas de Lordaeron | 30:00 | Grabaciones |
| Cuevas de los Lamentos | 35:00 | Guía |
| Minas de la Muerte | 25:00 | Guía |
| Castillo de Colmillo Oscuro | 25:00 | Guía |
| Cavernas de Brazanegra | 30:00 | Guía |
| Mazmorras de Ventormenta | 20:00 | Guía |
| Excavación | 27:30 | Guía |
| Gnomeregan | 35:00 | Guía |
| Ciudad de Dalaran | 35:00 | Guía |
| Horado Rajacieno | 25:00 | Guía |
| Monasterio Escarlata · Cementerio | 20:00 | Guía |
| Monasterio Escarlata · Biblioteca | 25:00 | Guía |
| Monasterio Escarlata · Armería | 25:00 | Guía |
| Monasterio Escarlata · Catedral | 25:00 | Guía |
| La Ciudad Sumergida | 35:00 | Guía |
| Zahúrda Rajacieno | 25:00 | Guía |
| Uldaman | 45:00 | Guía |
| Bastión Krol'dok | 45:00 | Guía |
| Zul'Farrak | 85:00 | Registro |
| Maraudon | 60:00 | Registro |
| Templo Sumergido | 65:00 | Grabaciones |
| Prisión de Alcaz | 30:00 | Guía |
| Profundidades de Roca Negra · Al Emperador | 60:00 | Provisional |
| Profundidades de Roca Negra · Completo | 120:00 | Provisional |
| Bastión Faucenegra | 60:00 | Guía |
| La Masacre · Este | 30:00 | Grabaciones |
| La Masacre · Oeste | 45:00 | Grabaciones |
| La Masacre · Norte | 40:00 | Grabaciones |
| Cumbre de Roca Negra inferior | 60:00 | Grabaciones |
| Cumbre de Roca Negra superior | 60:00 | Provisional |
| Stratholme · Vivos | 40:00 | Provisional |
| Stratholme · No-muertos | 35:00 | Grabaciones |
| Scholomance | 50:00 | Grabaciones |
| Bancal del Creador | 25:00 | Guía |

- **Guía** usa el punto medio del intervalo de recorrido completo que publica Method para esa mazmorra o ala. [Guías de Method para Forever](https://www.method.gg/wow-forever/dungeons)
- **Grabaciones** usa un objetivo redondeado a cinco minutos a partir de recorridos publicados de Forever. En Scholomance, por ejemplo, se documentaron carreras de aproximadamente 39, 50 y 54 minutos del mismo jugador. [Análisis de las grabaciones y enlaces a los recorridos](https://wowforever.vi.ki/how-long-each-new-dungeon-takes)
- **Registro** usa la mediana pública como orientación, redondeada a cinco minutos. En la consulta había cuatro carreras en Zul’Farrak (88 min) y tres en Maraudon (61 min). [Registros de Scarlet, modalidad normal](https://scarletweb.io/dungeons?ruleset=normal)
- **Provisional** indica una decisión de calibración con evidencia insuficiente o poco comparable. Para Sima Ígnea había solo dos carreras del mismo personaje en Scarlet. En BRD se puntúa llegar al Emperador aunque se omitan jefes opcionales. En UBRS se descartó una grabación de diez jugadores y para Stratholme Vivos faltaba una muestra separada fiable.

Cada instalación conserva su historial en SavedVariables. Los resultados nuevos se envían a los usuarios conectados del grupo y de la hermandad. Al detectar a un jugador amistoso por su placa de nombre, al seleccionarlo o al pasar el ratón por encima, DungeonChromie envía un saludo por el canal de addons. Si el otro jugador también lo tiene, ambos comparan por páginas los identificadores de sus carreras y solicitan los resultados que les faltan. Esto también permite transmitir a un tercero marcas aprendidas de otro jugador. Los saludos se espacian y los envíos esperan durante los bloqueos del chat del juego. En grupo y hermandad también se comparan los historiales. Al iniciar una carrera se solicita su mejor marca conocida. **Compartir marca** permite enviar una carrera anterior desde su ficha. El alcance del ranking depende de las marcas intercambiadas entre jugadores. El protocolo confía en los clientes y carece de verificación central.

## Instalar y publicar

Descomprime el ZIP en la carpeta `Interface/AddOns` del cliente Forever. El archivo principal debe quedar en `Interface/AddOns/DungeonChromie/DungeonChromie.toc`. Si actualizas desde el paquete que incluía la carpeta adicional `DungeonCromi`, puedes retirarla de `Interface/AddOns` con el juego cerrado. Conserva los archivos de `WTF` si quieres guardar el historial antiguo.

El workflow sigue el de [SSUp](https://github.com/alervgr/SSUp). En el repositorio de DungeonChromie, configura las variables de GitHub Actions `CURSE_PROJECT_ID` y `WAGO_PROJECT_ID` con los identificadores propios de este addon, y los secretos `CF_API_KEY` y `WAGO_API_TOKEN`. Una etiqueta como `1.0.0-beta1` activa BigWigs Packager para Wago, CurseForge y GitHub Releases. El icono de proyecto está en `Media/Icon.png`.

Ejecuta la batería completa desde la raíz con `lua5.1 tests/run.lua`. GitHub Actions la ejecuta en cada push, pull request y antes de publicar una versión. Comprueba carreras, parciales, clasificación, intercambio entre clientes y acceso al menú. Los IDs de mapas y encuentros se contrastaron con [DBM-Dungeons](https://github.com/DeadlyBossMods/DBM-Dungeons/tree/49ccf48) y las nueve mazmorras nuevas con el [catálogo de Blizzard](https://worldofwarcraft.blizzard.com/es-es/news/24301455).

La prueba `lua5.1 tests/peers.lua` simula cuatro instalaciones independientes y sigue cinco marcas desde un jugador cercano hasta un grupo y una hermandad.
