# Memoria del proyecto Bubble Panic

Resumen de todo lo decidido con el usuario. Actualízalo cuando se decida algo nuevo.

## Idioma (pedido del usuario, dic. 2026)
- Hablarle SIEMPRE en español (también los avisos técnicos y las preguntas). Su Creator Hub está en español:
  dar los nombres de botones en español (y el inglés entre paréntesis por si acaso).

## De dónde viene
- El usuario tenía otro juego, "Cazadores de Orbes" (otro repositorio). NO tiene relación con este:
  no copiar nada de allí salvo el generador de modelos (ya copiado en tools/modelos).
- Le gustan los juegos "estilo stud" populares en Roblox (robar brainrots, robar huevos, lanzar
  comida a animales, disparar a animales). Tomamos SOLO el tipo de mecánica: nombres, arte,
  mapas y textos son 100% nuestros.
- Quiere un juego "dopaminérgico": siempre pasa algo, números que crecen, rarezas "1 en X",
  muchos animales, mapa compacto alrededor de tu base ("corral").

## Estilo visual (aprobado)
- Piloto aprobado: Dragoncito y Huevo Pradera (arte/referencias). El usuario dijo "Está hermoso".
- Bloques con biselado suave, texturas pixel art, sombreado por cara, colores vivos.
- Animales NO totalmente cúbicos: partes separadas con pivote (cabeza, patas, cola, alas),
  ojos grandes con brillo, mejillas, hocico. Animación POR CÓDIGO con los pivotes.
- Pocas miles de caras por animal (va a celular). 6 familias base para hacer muchos rápido.
- Letras de UI/logo: Titan One o Luckiest Guy (Google Fonts).

## La mecánica (versión final, decidida por el usuario)
1. Apuntas con la cámara. Marca de destino en el suelo que se aleja/acerca según la fuerza.
2. Soplar: aparecen DOS barras (pulmón izquierdo y derecho). Se llenan TOCANDO RÁPIDO
   (tocar y soltar, NO mantener). Las dos barras van JUNTAS en el centro de la pantalla. Celular: tocar la
   MITAD izquierda o derecha de la pantalla. PC: A y D (confirmado, dic. 2026).
3. Las barras BAJAN SOLAS como presión que se escapa.
4. El soplido dura un tiempo fijo (5 s desde v0.6.1, ajustable en Config). Al final:
   promedio = (izquierda + derecha) / 2. Distancia = distancia máxima de tus Pulmones × promedio.
5. La burbuja vuela en arco y EXPLOTA (¡POP!) al llegar. Asusta al animal MÁS CERCANO a la
   explosión: salta con cara de susto y CORRE HACIA EL JUGADOR (animación), salta a sus brazos.
6. Tarjeta "1 en X" (rareza, tamaño, mutación, $/s).
7. El jugador lleva el animal en brazos y entra a su CORRAL: se suelta solo y pasea libre (sin espacios) → genera $/s.
- Zonas más lejanas = animales más raros. Es la ÚNICA forma de conseguir animales.
- Descartado (no volver a proponer): cebo/golosinas, cañón, dados, burbuja cohete, viaje con
  minijuego, burbuja en equipo, robar a otros, que la burbuja reviente por inflarla mucho.

## Progresión
- PULMONES = la "fuerza". Se farmean CON EL TIEMPO soplando la CALABAZA DE ENTRENAMIENTO al lado del corral: el
  avatar la abraza y sopla por la boquilla (pedido del usuario, dic. 2026; antes era la "Recámara de Globos").
- La calabaza se MEJORA CON MONEDAS, SIN FIN: Barro → Plata → Oro → Diamante (con alas de cristal) → Esmeralda →
  ... → Supernova → Supernova II, III... (más Pulmones por segundo). No hay "máximo".
- Jabones (10): mejoran la rareza. Pomperos (6): las barras bajan más lento.
- Gran Pop = renacer. Índice, logros, ganancias offline, tablero.

## Monetización (ver PLAN.md parte 2)
- Pases, productos, skins compradas Y que salen al azar jugando, pase de temporada.
- Nada engañoso: público infantil. Probabilidades visibles antes de pagar.

## Preferencias del usuario
- Español sencillo, paso a paso con clics. Usuario de Windows (PowerShell, VS Code, Roblox Studio,
  Rojo, Claude Code con Studio MCP).
- Capturas de pruebas: ventana real de Studio maximizada, en
  C:\Users\aloon\Downloads\bubble-panic-pruebas\<etapa>\
- No insertar modelos gratuitos. Usar el DataStore de prueba. Avisar y apagar ayudas de prueba.
- Proyecto local: C:\Users\aloon\Documents\Bubble-Panic (clonado con git). Los cambios llegan con `git pull`, no con zips.
- Rojo corre DENTRO DE VS CODE (icono "Bubble Panic" del escritorio lo abre todo). No abrir otro `rojo serve` en PowerShell.
- Plugin Rojo: solo RojoManagedPlugin.rbxm (lo instala `rojo plugin install`). La copia de la Tienda se desinstaló porque las dos se peleaban (WebSocket error 400).
- Git en Windows usa CRLF al sacar archivos; .gitattributes fuerza LF. Las diferencias solo de fin de línea no importan.
- El lugar "Bubble Panic" ya está guardado en Roblox con API Services activado. No crear otro.
- Quiere ahorrar créditos: sesiones cortas, una etapa por sesión, /clear entre etapas.

## Decisiones del prototipo (Etapa 1, revisables)
- La especie que atrapas es la del animal que asustas (los raros brillan y tienen ★ para apuntarles).
  El JABÓN y la zona dan SUERTE: suben la chance de tamaños grandes y mutaciones.
- (Desde v0.7.0 ya NO hay plataformas ni botón SOPLAR ni tecla E: se sopla en la LÍNEA DE SOPLADO, ver abajo.)
- Distancia máxima = 40 + 12 × raíz(Pulmones). Con 1 Pulmón solo llegas a la Pradera.
- Config.Pruebas (solo en Studio) da Pulmones/Dinero para probar zonas lejanas: dejar en false.

## Guardado (Etapa 2)
- Clave "u_<UserId>". Registro = { Datos, Version, Sesion = {Servidor, Tiempo}, GuardadoEn }.
- Bloqueo: si otro servidor tiene la sesión, se espera hasta 30 s (Config.Datos.EsperaBloqueoSegundos);
  luego solo se roba si tiene más de 180 s sin renovarse (el autoguardado de 60 s lo renueva). Si no, kick.
- Si al guardar la sesión es de otro servidor → NO se guarda ("perdida") y se expulsa: así no se duplica.
- Con la ayuda de prueba (Config.Pruebas) la partida NO se guarda.
- Para cambiar la forma de los datos: subir Config.Datos.Version y agregar MIGRACIONES[n] en Datos.lua.
- Prueba: en Studio, Play, comando del servidor: require(game.ServerScriptService.Server.PruebaDatos).Correr()

## Arte de animales (Etapa 3)
- Lo que pidió el usuario: estilo STUD de Roblox, ojos y boca MODELADOS (bloques pixelados, no pintados),
  ojos cuadrados o de "pixeles", nada kawaii ni suave, formas de "tablas pegadas" (rectángulos apilados,
  no cubos iguales), tamaños distintos por animal, caras planas (sin studs ni relieves en C), ojos al ras.
- NO le gustaron: studs 3D en relieve ("horrible"), textura de rectángulos al azar, ojos que sobresalen.
- Estado: lo aceptó como provisional ("siguen siendo malos, pero avancemos"). Mejorar más adelante.
- Código: Rigs.lua es GENERADO (python3 tools/modelos/rigs_luau.py arte/animales src/shared/Rigs.lua).
  Las animaciones están en visor.html y en src/client/Animador.lua: cambiar las dos a la vez.
- Los .glb se importan en ServerStorage.ModelosAnimales.<Especie>; los MeshParts deben llamarse
  como la pieza (Cuerpo, Cabeza, Ojos_redondo...). Sin importar, el juego usa bloques de respaldo.

## v0.4.0: lo que se tomó del video de referencia (dic. 2026)
- El usuario pidió "replicar TODO" de un juego de lanzar comida. Regla: GANA LO ACORDADO. Se tomaron los
  TIPOS de mecánica con nombres, arte, colores y música propios (no se copia su interfaz ni su mapa 1:1).
- Comida → JABONES (ya acordados). Portal de nivel → RECÁMARA DE GLOBO (ya acordada, ahora con nivel y x2).
  Barra de lanzar → siguen las DOS barras de pulmón (¡PERFECTO! si llegas a 90%).
  Teletransporte con el animal → NO: el animal sigue corriendo a tus brazos y lo llevas al corral.
  Rifa navideña → Reparto de regalos GRATIS con tickets (nadie pierde; público infantil).
- Sonidos: sintetizados con tools/audio/generar_audio.py (originales). Los IDs van en Config.Sonidos.

## v0.4.1: pasillo angosto y globos (dic. 2026)
- El pasillo de los animales tiene que ser ANGOSTO, como en el video (el ancho de v0.4.0 no le gustó nada).
  Ahora mide 48 studs entre muros altos. No volver a ensancharlo.
- Plataformas de soplado en fila en la boca del pasillo, sobre una franja a cuadros; corrales detrás en 3 columnas
  de 2. Los números se leen de izquierda a derecha MIRANDO AL PASILLO (ojo: mirando hacia +Z, la izquierda es +X).
- El 3D Importer deja cada malla mirando hacia atrás: Config.Arte.GirarMallas = true la gira 180° en su centro.
  Si un día se importan bien, ponerlo en false.
- Carteles flotantes con tamaño en STUDS (UDim2.fromScale): de lejos se achican y no se enciman. Los nombres fijos
  (zonas, CORRAL N) van como letreros pegados a una cara (SurfaceGui).
- Pantalla de Studio del usuario: bajita (unos 450–530 px de alto). Revisar que nada se encime en pantallas chicas.

## v0.5.0: investigación de 4 juegos, granjas en fila, animales libres y ramo de globos (dic. 2026)
- Investigación completa (Steal a Brainrot, Throw Food For Animals, Steal an Egg, Snipe For Animals) en
  docs/INVESTIGACION.md. De ahí salen estas decisiones del usuario (no volver atrás):
- Las 6 granjas van en UNA SOLA FILA horizontal, una al lado de la otra, nada detrás (reemplaza las 3 columnas de 2
  de v0.4.1). Se reparten primero las del centro (3, 4, 2, 5, 1, 6). Plaza a un costado de la fila.
- Los animales NO tienen cuadrado asignado: pasean LIBRES por toda la granja (caminan, comen, descansan, duermen).
  El paseo se calcula igual en todos los clientes con el reloj del servidor (src/shared/Paseo.lua); el servidor
  solo guarda los datos del paseo. "Espacios" ahora es solo cuántos caben (8 al inicio, 24 máximo).
- El animal en brazos se suelta SOLO al entrar a tu granja (sin botón COLOCAR). El portón brilla con "¡ENTRA AQUÍ!".
- La Recámara de Globos NO es un edificio: es un RAMO DE GLOBOS amarrado a una pesa sobre un círculo brillante,
  al lado del portón de tu granja (hacia afuera, cerca). Cada mejora con monedas agrega un globo nuevo arriba
  (3 al inicio, hasta 12 a la vista; el más nuevo arriba). Se mejora en el círculo amarillo "⬆ MEJORAR" de adelante
  (como la barra de dominadas del juego de lanzar comida). Los botones de otras granjas no se te muestran.

## v0.6.0: Calabaza de Entrenamiento (dic. 2026)
- El usuario mandó 4 fotos de referencia: un avatar abrazando una calabaza de dos bolas y soplando por la boquilla,
  y la misma calabaza en plata (cordón rojo), oro (cordón verde) y diamante (cristal, cordón azul oscuro y alas de
  cristal). Pidió cambiar la Recámara de Globos por esta "Calabaza de Entrenamiento", del tamaño para que un
  jugador promedio alcance la boquilla, sin perder el estilo 3D de bloques.
- Hecha con Parts en src/server/Calabaza.lua: cada bola es un octágono de caras planas (prismas y cuñas), cordón de
  cuadritos con nudo, dos colas y borla; alas de plumas con punta (solo desde Diamante). Boquilla a 4 studs del
  piso (Config.Recamara.Tamano = 0.94): la boca de un avatar R15 inclinado queda justo encima.
- Niveles: Barro, Plata, Oro, Diamante (alas), Esmeralda, Rubí, Amatista, Arcoíris, Galaxia, Estrellas, Supernova,
  Supernova II... Mismos precios y Pulmones/s que antes (los datos guardados no cambian: d.Recamara es el nivel).
- Se usa así: pararse 0.75 s en el círculo → el servidor te pone detrás de la calabaza mirando a las plataformas →
  la abrazas y soplas (el aire va de tu boca al hoyo). Cruzarlo corriendo no cuenta.

## v0.6.1: calabaza como los juegos stud populares, soplido de 5 s y barras juntas (dic. 2026)
- Calabaza (decisión del usuario): vas al círculo, te teletransporta y farmeas Pulmones SOLO, sin apretar nada,
  SIEMPRE a la misma velocidad. Mientras farmeas no puedes caminar. Para salir: SOLO el botón de SALTAR (se quitó
  PARAR; caminar ya no saca). 15 minutos sin tocar nada (pantalla, teclado, mouse) → te saca, SIN mensaje.
- El "tocar la pantalla = x2" se reemplazó por un CÍRCULO ROSADO/MORADO con 👆: aparece cada 10 s en un lugar al
  azar de la pantalla y desaparece a los 3 s si no lo tocas. Tocarlo = x2 durante 1 s: el avatar sopla el doble de
  rápido y se ve MORADO CON BORDE NEGRO (todos lo ven). Números en Config.Recamara (Dedo...).
- Soplido de burbujas: 5 segundos (antes 3). Barras juntas en el centro; en celular se toca cada mitad de la pantalla.
- v0.6.1 probada por el usuario en Studio (PC): le ENCANTÓ el avatar morado del 👆.
- v0.6.2 (pedido del usuario): barras de pulmón en 5 cuadritos apilados (rojo, naranjo, amarillo, verde oscuro,
  verde); calabaza más prolija (sin puntas que se salen); al soplar la calabaza SE INFLA y desinfla (no crece de
  verdad) y la cabeza del avatar se mueve; el x2 lleva borde BLANCO (no negro), destellos y brillo.
- v0.6.2 probada por el usuario en Studio: "todo se ve bien".

## v0.7.0: LÍNEA DE SOPLADO (dic. 2026, desde 2 videos del usuario)
- Se quitaron las 6 plataformas de soplado. La franja a cuadros naranja y amarilla de la boca del pasillo es la
  LÍNEA DE SOPLADO: de muro a muro, con borde blanco brillante del lado de las granjas, UNA sola para todos (varios
  soplan a la vez, uno al lado del otro). Cuadros de los videos en arte/referencias/linea/.
- Llegada: pisas la línea en cualquier punto → la pantalla se oscurece un momento → quedas parado en la línea donde
  entraste, mirando derecho al pasillo, con la cámara FIJA detrás del avatar → el soplido de 5 s empieza SOLO (sin
  botón SOPLAR ni tecla E). Mientras soplas se esconden los botones de los lados (como en el video).
- No se apunta: la burbuja va SIEMPRE DERECHO por el pasillo desde donde estás parado.
- Después de soplar quedas libre. Para volver a soplar: salir de la línea y entrar otra vez. Con un animal en
  brazos no empieza (aviso "Primero lleva tu animal al corral").
- Al aparecer: delante del portón de tu corral, mirando al pasillo (decisión del usuario).
- El usuario pidió copiar SOLO la llegada a la línea y el soplar: no tocar nada más (barras, vuelo, etc. igual).
- Logo, imágenes e íconos: se hacen AL FINAL DEL TODO (para no rehacerlos cada vez que algo cambia).
- ESTILO STUD: el usuario dice que el juego todavía NO sigue el estilo stud que quiere (hoy son modelos 3D
  simples). Definición del usuario: no son solo cuadrados, las piezas varían para formar distintas cosas, pero la
  base siempre se ve SIN bordes suavizados (nada redondo como un círculo). Mandó referencias en Google Drive,
  carpeta "Referencias Bubble Panic" (capturas copiadas en arte/referencias/estilo_stud/). Tarea aparte, pendiente.

## v0.7.1: LA LÍNEA COMO EN EL VIDEO "Ejemplo_Linea"
- Al usuario NO le gustó la línea de v0.7.0. Quiere la línea EXACTA del video: el pasillo de los animales (por
  donde vuela la burbuja) está MÁS ABAJO y no se puede entrar.
- Regla del usuario: NO subir la línea ni nada del lado de las granjas ("así va a quedar muy mal"). Solo se BAJA
  el pasillo de los animales (Config.Mapa.Bajada = 4).
- La línea: 2 filas de cuadritos 3x3 naranja/amarillo con studs, a nivel del pasto, franja blanca delgada que
  brilla del lado de las granjas, y debajo la cara de tierra del barranco. Pared invisible al borde.
- El animal asustado sube el escalón de un saltito. Las distancias del soplido no cambian.

## v0.8.0: LA BURBUJA SUBE DE COLOR (cambio de mecánica, elegido por el usuario)
- El usuario quiere un juego tan simple como "lanzar comida" y "disparo para animales", pero con una forma
  PROPIA de conseguir animales: rápida (niños chicos se aburren), simple y sin animaciones largas. Rechazó
  ideas más complejas (inflar con riesgo, traer al animal flotando, recetas, burbujas con amigos).
- Elegida la opción A: la burbuja sale BLANCA y mientras vuela sube de color: verde → azul → morado →
  dorado → arcoíris (= rareza Común, Poco común, Raro, Épico, Legendario, Mítico). Al ¡POP! sale un animal
  de ese color y de la zona donde revienta, y aparece DIRECTO EN TUS BRAZOS (ya no se asusta ni corre).
- Pulmones = distancia = zona (igual). Jabones = "dados" de suerte: cada subida se intenta tantas veces
  como dados (dados = suerte ^ 0,35). Con suerte 1 salen las mismas probabilidades de la tabla de la zona.
- Variantes por ahora SOLO Gigante y Oro (para probar; faltan animales y modelos). Salen como un último
  salto con brillo al final del vuelo. Los otros tamaños/mutaciones siguen en Config solo por los datos viejos.
- El Animal Estrella se atrapa si la burbuja revienta cerca de él (sube justo hasta su color, suerte x3).
- Tarjeta "1 en X": el usuario mandará un ejemplo nuevo; por ahora quedó igual.
- Vuelo mínimo subido a 2 s para alcanzar a ver los colores (antes 0,8 s; igual es más corto que antes
  porque ya no está la carrera del animal).

## v0.9.1: ORDEN DE CÁMARAS (pedido del usuario)
- "Enfoca primero el pompero, sacándolo y llegando a la boca" → soplido → "enfoque la cabeza del avatar,
  creando la burbuja" → "se mueva la cámara hacia donde está la burbuja, caiga ahí y explote" → tarjeta.
- Reportó que el pompero quedaba quieto en la mano: era el tipo nuevo de articulación de Roblox.

## v0.9.0: ANIMACIONES DE LA LÍNEA (video de ejemplo del usuario, ~14 s)
- El video es SOLO un ejemplo: no se cambian mecánicas ni los botones (barras como las tenemos).
- Entrada de 3 s (más épica que el video): pompero en la mano DERECHA, se saca "del bolsillo" como Mickey
  (aparece en la mano por magia; NO modelar bolsillo), se levanta alto y va a la boca; la cámara gira y
  hace primer plano. Después el avatar sigue animado mientras tocas.
- El pompero solo se ve en la línea (desde la animación hasta que sale la burbuja), no siempre.
- La burbuja crece en el pompero justo antes de salir, proporcional a la fuerza del soplido.
- ¡PLOP! al tocar el piso; lo que salta depende del piso de cada zona (no siempre pasto).
- Tarjeta: "así mismo como en el video" (rayos, brillos, [1 en X], ¡NUEVA!, nombre, rareza). El animal
  aparece donde reventó la burbuja (opción 1 del usuario) y después pasa a tus brazos.
- El potrillo del video era solo un ejemplo de mascota.

## Preguntas pendientes para el usuario
- (ninguna por ahora; el logo con el nombre "Bubble Panic" va al final del todo)
