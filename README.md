# DungeonChromie

Addon para World of Warcraft: Forever (interfaz 16001). El botón con el reloj de arena en el borde del minimapa abre las 35 mazmorras y alas. También puedes usar `/dchromie`.

La cabecera muestra el retrato 3D de tu personaje, su nombre, hermandad, clase y especialización. En **Grupos**, las mazmorras aparecen en tarjetas ilustradas con su mejor tiempo conocido cuando hay una marca registrada. Usa la rueda o las flechas para cambiar de página y pulsa una tarjeta para abrir su clasificación.

La interfaz utiliza el idioma del cliente. Incluye inglés, alemán, español (España y Latinoamérica), francés, italiano, portugués de Brasil, ruso, coreano, chino simplificado y chino tradicional. Los nombres de personajes, especializaciones declaradas y encuentros recibidos conservan el texto registrado por el grupo.

## Jugar una contrarreloj

1. Entra en una mazmorra con tu grupo. El reloj comienza al entrar y consulta la mejor marca conocida en tu historial, grupo y hermandad. En mapas con varias alas, selecciona el ala y pulsa **Correr esta ala** para ver el objetivo desde el principio. El reloj sigue contando mientras eliges.
2. El panel muestra vuestro tiempo y cuánto falta para el récord. Al matar un jefe muestra su nombre y retrato, y la diferencia respecto al mismo parcial del grupo más rápido, cuando está disponible. Si aún no hay récord, la primera carrera válida establece la referencia.
3. Al derrotar al jefe final se guarda el tiempo desde la entrada, incluidos desplazamientos, wipes y rares. Cada encuentro completado conserva su tiempo acumulado y, si el cliente comunicó el inicio, la duración del combate. Puedes mover el cronómetro arrastrándolo.
4. Abre **Grupos**, elige una mazmorra y pulsa una marca para ver nombres, razas, especializaciones, niveles y parciales. Todas las composiciones comparten la misma clasificación para esa mazmorra. Cada intento terminado puede aparecer en ella.

Se clasifican grupos de dos a cinco jugadores que mantienen sus integrantes durante la carrera. Tu especialización se calcula a partir de la rama con más puntos en la configuración activa y se actualiza al cambiar tus talentos. En caso de empate prevalece la primera rama en el orden del árbol. Para los demás integrantes, el addon usa la especialización que comunica el compañero o la inspección cuando el cliente la facilita. Si queda «Sin determinar», el compañero puede usar `/dchromie spec Escarcha` en su copia y `/dchromie spec auto` para volver a la detección automática. El tiempo y el progreso sobreviven a `/reload`. Una salida breve de un intento en curso conserva el crono al volver al mismo mapa y ala.

## Puntos y marcas compartidas

**Individual** suma la mejor puntuación de cada personaje en cada mazmorra. Cada integrante obtiene al menos un punto y la fórmula es `floor(360000 / segundos)`. Con 30:00 ganas 200 puntos. Si mejoras a 25:00, esa mazmorra pasa a aportar 240. Repetir una marca más lenta conserva el mejor resultado.

Cada instalación conserva su historial en SavedVariables. Los resultados nuevos se envían a los usuarios conectados del grupo y de la hermandad. Al detectar a un jugador amistoso por su placa de nombre, al seleccionarlo o al pasar el ratón por encima, DungeonChromie envía un saludo por el canal de addons. Si el otro jugador también lo tiene, ambos comparan por páginas los identificadores de sus carreras y solicitan los resultados que les faltan. Esto también permite transmitir a un tercero marcas aprendidas de otro jugador. Los saludos se espacian y los envíos esperan durante los bloqueos del chat del juego. En grupo y hermandad también se comparan los historiales. Al entrar en una mazmorra se solicita su mejor marca conocida. **Compartir marca** permite enviar una carrera anterior desde su ficha. El alcance del ranking depende de las marcas intercambiadas entre jugadores. El protocolo confía en los clientes y carece de verificación central.

## Instalar y publicar

Descomprime el ZIP en la carpeta `Interface/AddOns` del cliente Forever. El archivo principal debe quedar en `Interface/AddOns/DungeonChromie/DungeonChromie.toc`. Si actualizas desde el paquete que incluía la carpeta adicional `DungeonCromi`, puedes retirarla de `Interface/AddOns` con el juego cerrado. Conserva los archivos de `WTF` si quieres guardar el historial antiguo.

El workflow sigue el de [SSUp](https://github.com/alervgr/SSUp). En el repositorio de DungeonChromie, configura las variables de GitHub Actions `CURSE_PROJECT_ID` y `WAGO_PROJECT_ID` con los identificadores propios de este addon, y los secretos `CF_API_KEY` y `WAGO_API_TOKEN`. Una etiqueta como `1.0.0-beta1` activa BigWigs Packager para Wago, CurseForge y GitHub Releases. El icono de proyecto está en `Media/Icon.png`.

Ejecuta la batería completa desde la raíz con `lua5.1 tests/run.lua`. GitHub Actions la ejecuta en cada push, pull request y antes de publicar una versión. Comprueba carreras, parciales, clasificación, intercambio entre clientes y acceso al menú. Los IDs de mapas y encuentros se contrastaron con [DBM-Dungeons](https://github.com/DeadlyBossMods/DBM-Dungeons/tree/49ccf48) y las nueve mazmorras nuevas con el [catálogo de Blizzard](https://worldofwarcraft.blizzard.com/es-es/news/24301455).

La prueba `lua5.1 tests/peers.lua` simula cuatro instalaciones independientes y sigue cinco marcas desde un jugador cercano hasta un grupo y una hermandad.
