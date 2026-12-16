# Estado del proyecto

Marca con [x] lo terminado. El Claude que termine algo lo actualiza aquí y hace commit.

Etapa actual: **3 (arte estilo STUD)** + v0.10.0 (pulido general: efectos, sonidos, studs, arreglos) + v0.9.1 (brazo que sí se mueve + cámaras nuevas) + v0.9.0 (animación del pompero, burbuja que crece, ¡PLOP! y tarjeta nueva) + v0.8.0 (la burbuja sube de color y el animal aparece en tus brazos) + v0.7.1 (pasillo hundido bajo la línea, como el video) + v0.7.0 (línea de soplado) + v0.6.2 (barras de colores, calabaza prolija e inflable, x2 con brillo) + v0.6.1 (calabaza sin botones, 👆 x2, soplido 5 s, barras juntas) + v0.6.0 (la Recámara de Globos ahora es la Calabaza de Entrenamiento: el avatar la abraza y sopla por la boquilla; Barro, Plata, Oro, Diamante con alas...)

## Etapa 0 — Preparación
- [x] Repositorio en GitHub (alonshom/Bubble-Panic)
- [x] Estructura Rojo (default.project.json, src/shared, src/server, src/client)
- [x] Config.lua con secciones
- [x] CLAUDE.md, docs/MEMORIA.md, docs/PLAN.md, skill `etapa`
- [x] Generador de modelos en tools/modelos + referencias en arte/referencias
- [x] Lugar creado en Studio y guardado en Roblox como "Bubble Panic"
- [x] Rojo conectado y probado (Output muestra "[Bubble Panic] Servidor listo")
- [x] Enable Studio Access to API Services
- [ ] (Opcional) Grupo de Roblox como dueño

## Etapas siguientes
- [x] 1 Prototipo gris (v0.1.0, probado en Studio)
  - [x] Mapa de prueba: 6 corrales + plaza + sendero con 3 zonas (Pradera, Bosque, Desierto)
  - [x] Dos barras de pulmón (tocar rápido, bajan solas, promedio al final) en PC (A/D) y celular
  - [x] Burbuja en arco, ¡POP!, susto del animal más cercano y carrera hacia el jugador
  - [x] Tarjeta "1 en X", animal en brazos, colocarlo en el corral (aviso solo en tu corral)
  - [x] $/s en el corral, botón RECOGER, tienda de 3 jabones
  - [x] Probado en Studio (1 jugador). 4 arreglos aplicados en v0.2.0 (arco, carrera, dirección, tarjeta)
  - [ ] Probado con 2 jugadores (el usuario lo saltó; se probará más adelante)
- [x] 2 Datos y guardado (v0.2.0, probado en Studio)
  - [x] Datos.lua: UpdateAsync, bloqueo de sesión, reintentos, versión + migraciones, autoguardado, BindToClose
  - [x] Nombre del DataStore en Config.DataStore; en Studio SIEMPRE la copia _PRUEBA
  - [x] Se guarda: dinero, pulmones, jabones, mochila, corral (con su espacio), pendiente, atrapados
  - [x] Animal en brazos al salir o si el servidor se cae → mochila
  - [x] PruebaDatos.lua: prueba de duplicación (servidores A y B simulados)
  - [x] Probado en Studio: salir/entrar conserva todo + PruebaDatos 15 PASS / 0 FAIL
- [ ] 3 Arte estilo STUD (v0.3.0 en curso)
  - [x] 13 animales generados en tools/modelos (10 de la Pradera + Pingüino, Pez Globo, Medusa): .glb + rig.json en arte/animales
  - [x] Estilo provisional: studs grandes, "tablas" apiladas, tamaño por animal, cara plana con ojos/boca de bloques (el usuario quiere mejorarlo más adelante)
  - [x] Rigs.lua (generado con tools/modelos/rigs_luau.py) + ModeloAnimal.lua (arma el animal: mallas importadas o bloques de respaldo, Motor6D por pieza)
  - [x] Animador.lua (cliente): reposo, caminar, correr, susto, feliz, comer, dormir, brazos, ciclo de corral + caras por animación (parpadeo, masticar)
  - [x] Pradera con los 10 animales del plan (Config.Animales y pesos de la zona)
  - [ ] Importar los 13 .glb en Studio (ServerStorage.ModelosAnimales) y probar. Se importaron en la prueba de v0.3.0
        (el lugar NO se guardó) y miraban hacia atrás: v0.4.1 gira cada malla 180° (Config.Arte.GirarMallas). Falta comprobarlo.
  - [ ] Mapa con piezas de arte: corral bonito, plaza con tiendas, sendero, burbuja bonita, Recámara 3D
  - [ ] Prueba en celular
- [ ] 4 La burbuja completa
- [ ] 5 El corral
- [ ] 6 Calabaza de Entrenamiento (antes Recámara de Globos)
- [ ] 7 Progresión completa
- [ ] 8 Todos los animales
- [ ] 9 UI completa y jugo
- [ ] 10 Monetización
- [ ] 11 Retención y social
- [ ] 12 Tutorial, analítica, rendimiento y pruebas
- [ ] 13 Lanzamiento y marketing
- [ ] 14 Después del lanzamiento

## v0.4.0 — sistemas sumados desde el video de referencia (adaptados a Bubble Panic)
- [x] Mapa de bloques: pasto a cuadros de dos tonos, muros de tierra a cuadros con borde de pasto, 6 zonas (+Nieve, Arrecife, Volcán) con adornos, arcos con nombre y suerte, línea blanca central
- [x] Corrales grandes con cerca de madera y luces navideñas, 24 espacios (8 al inicio), cartel "🐾 8 > 10 — $2K", montón de billetes que se recoge tocándolo, plataforma naranja/amarilla
- [x] Recámara de Globo (Etapa 6 adelantada): Pulmones/s, tocar = x2, barra de NIVEL, ¡SUBIR DE NIVEL! (+Pulmones), PARAR, 6 mejoras con monedas, aura en el avatar
- [x] 10 jabones con nivel requerido, tienda de cartas deslizables (rareza = color, naranja si alcanza, rojo si no), aviso "¡Nuevo jabón desbloqueado!"
- [x] Vuelo: la cámara sigue tu burbuja; cartel con la zona y la suerte que sube; ¡PERFECTO! (barras ≥ 90%) = suerte x1,5
- [x] Tarjeta: nombre que se revela letra por letra, etiqueta ¡NUEVO!, suerte del soplido
- [x] Mis animales: corral + mochila, GUARDAR / COLOCAR / VENDER (con SÍ/NO), EQUIPAR LO MEJOR, ampliar
- [x] Índice por zona con siluetas; zona completa = RECLAMAR +10% suerte para siempre
- [x] Ganancias offline ("¡Bienvenido de nuevo!", máx. 8 h) + botón 2X con Robux (aparece cuando pongas el ID en Config.Productos.OfflineX2)
- [x] Eventos: Viento a favor, Hora Arcoíris, Animal Estrella, Reparto de regalos con tickets (gratis, nadie pierde), duende Pompón, tablero
- [x] Música 144 BPM y 12 efectos (tools/audio, archivos en arte/audio). Subidos con el Gestor de recursos: IDs en Config.Sonidos
- [x] Datos versión 2 (migración automática), ProcessReceipt idempotente (Compras.lua)
- [x] Probado en Studio con 2 jugadores (26 capturas en v0.4.0): todo bien salvo 7 detalles, arreglados en v0.4.1
- [ ] Probar en celular

## v0.4.1 — pasillo angosto, globos sin fin y los 7 arreglos
- [x] Pasillo ANGOSTO como el video: 48 studs entre muros altos de tierra a cuadros (24); arriba de los muros, pasto
      con los adornos de cada zona. Los arcos llevan el nombre pintado en la viga ("🌼 PRADERA POMPA · SUERTE x1")
- [x] Franja a cuadros naranja y amarilla en la boca del pasillo con las 6 plataformas en fila (6x6, borde blanco, del
      color de su corral) y un letrero bajito "3 · Nombre" que se lee al volver del corral. Mirando al pasillo, la 1
      (roja) queda a la izquierda y la 6 (morada) a la derecha. Para soplar hay que estar sobre tu plataforma
- [x] Corrales en 3 columnas de 2 detrás de las plataformas, con portón "CORRAL N" de su color. Se reparten primero
      los de adelante y del centro (3, 1, 5, 4, 2, 6). Plaza a un costado. Muro alrededor: a las zonas solo se va por el pasillo
- [x] Globos sin fin en la Recámara: Madera, Piedra, Hierro, Oro, Diamante, Esmeralda, Rubí, Amatista, Arcoíris,
      Galaxia, Estrellas, Supernova y después Supernova II, III... (Formulas.Globo: Pulmones/s x3,2 y precio x16 por globo).
      Botón MEJORAR GLOBO en el panel de la recámara y en el pedestal; al mejorar sale "¡GLOBO DE ORO!"
- [x] Animación de inflar: dentro de la recámara el avatar levanta los brazos y sopla un globo de su material, que crece
      soplo a soplo, se amarra y sale volando (todos lo ven). El globo gigante de la recámara toma el color de tu globo
- [x] PARAR te deja dentro de tu corral, a un costado de la recámara
- [x] Los 7 arreglos: COMÚN con tilde en mayúscula (Formulas.Mayus), "1 ticket" (Formulas.Plural), Evento y Ajustes a la
      izquierda en 2 columnas, carta de jabón sin texto tapado, "RECÁMARA DE GLOBO" pegado al techo (ya no se encima),
      focos grandes que parpadean (se ven de día) y mallas importadas giradas 180°
- [x] Carteles flotantes medidos en studs (de lejos se ven chicos y no se enciman); botones de la izquierda, contadores y
      panel de la recámara se achican en pantallas chicas para no encimarse
- [x] Revisado sin Studio: compila, chequeo de tipos de Roblox, mapa armado en un Roblox simulado (sin caras que
      parpadeen) y vistas 3D desde la plataforma
- [ ] Probar en Studio (2 jugadores) y en celular

## v0.10.0 — pulido general ("perfecciónalo al 100", con las referencias)
- [x] Calabaza: el abrazo usa las articulaciones nuevas (Juntas.lua, compartido con el pompero)
- [x] Burbuja: estela del color, sombra en el piso donde cae, escalera de tonos al subir de color, ¡PLOP! del
      color de la rareza con temblor de cámara (más fuerte si es más rara), pedacitos en 1 sola conexión
- [x] Tarjeta: fanfarria por rareza (normal / épica / legendaria), confeti desde Épica, la cámara se acerca despacio
- [x] 8 sonidos nuevos hechos con ElevenLabs en arte/audio (puf, inflar, whoosh, plop, confeti, 3 tarjetas).
      Mientras sus ids estén vacíos en Config.Sonidos suena uno parecido de los viejos
- [x] Estilo STUD: textura de tacos cuadrados (tools/texturas/stud.py → arte/texturas/stud_color.png y
      stud_normal.png) en un MaterialVariant que crea Rojo (default.project.json). Config.Estilo.Activo = false
      hasta subir las 2 imágenes. Vista previa: arte/referencias/estilo_stud/vista_previa_studs_v010.png
- [x] Brillo suave (BloomEffect), el dinero sube contando y salta
- [x] Arreglos del servidor (revisión completa): toques limitados por soplido (antes se podía llenar la barra
      mandando muchos paquetes), el autoguardado ya no retoma el bloqueo de sesión al salir, Robux se
      confirma solo si se guardó, 2X sin cobrar de más, mochila con tope, soplido cancelado si mueres en la línea
- [x] Subidos con Open Cloud (clave del usuario guardada en el entorno "bubble-panic", host apis.roblox.com;
      dueño: usuario 2589171928). Imágenes aprobadas; ids en Config.Sonidos y default.project.json.
      Config.Estilo.Activo = true
- [x] Los 8 sonidos: aprobados por Roblox
- [ ] Pendiente (rendimiento): los animales del pasillo se mueven en el servidor cada cuadro (mucha red en
      celular); mejor moverlos en el cliente como los del corral (Paseo.lua). Preguntar antes.
- [ ] Probar en Studio (2 jugadores) y en celular

## v0.9.1 — arreglo del brazo + cámaras en el orden que pidió el usuario
- [x] Bug: el pompero quedaba quieto en la mano (no llegaba a la boca). Causa: Roblox cambió las
      articulaciones del avatar (AnimationConstraint en vez de Motor6D) y las animaciones pisan .Transform.
      Ahora Pompero.lua gira la BASE de la articulación (Motor6D.C0 o Attachment0 del AnimationConstraint) y
      la devuelve al terminar. Sirve con los dos tipos. Solo R15 (en R6 no se mueve el brazo).
- [x] Cámaras (Soplar.lua / Efectos.lua): 1) la entrada ENFOCA EL POMPERO (sacarlo, levantarlo, llevarlo a
      la boca) y vuelve detrás; 2) soplido con las barras; 3) primer plano de la CABEZA mientras la burbuja
      crece (InflarSegundos 0.9 → 1.6, FOVInflar 55); 4) la cámara se va a DONDE CAE la burbuja: la ves
      llegar, tocar el piso y explotar; 5) tarjeta.
- [x] Revisado sin Studio: compila, tipos, y tomas de la entrada en el visor
      (arte/referencias/linea/camara_entrada_v091.png)
- [ ] Pendiente: RecamaraCliente.lua (abrazo a la calabaza) usa el mismo .Transform → probablemente tampoco
      mueve los brazos. Preguntar al usuario antes de cambiarlo.
- [ ] Probar en Studio (2 jugadores) y en celular

## v0.9.0 — animaciones de la línea como el video de ejemplo (sin cambiar mecánicas)
- [x] Pompero.lua: el avatar saca el pompero con la mano DERECHA (como por magia, ¡puf! de brillos, sin
      bolsillo modelado), lo levanta bien alto (¡tadá!) y lo lleva a la boca; mientras soplas la cabeza
      empuja con cada toque y salen burbujitas. Lo ven todos (atributos "Pompero"/"PomperoT" del jugador)
- [x] Cámara de entrada (Soplar.lua, 3 s = Config.Soplido.IntroSegundos): gira alrededor del avatar, primer
      plano de la cara con el pompero y vuelve detrás. Recién ahí empieza el soplido de 5 s
- [x] La burbuja crece en el pompero (Config.Soplido.InflarSegundos) con tamaño según la fuerza
      (Config.Burbuja.TamanoMin/Max), vuela con rayitas de velocidad y hace ¡PLOP! en el piso: aro blanco,
      gotitas, letras y pedacitos del piso de la zona (Config.Zonas[n].Suelo: pasto, arena, nieve, ceniza)
- [x] Tarjeta nueva (Revelacion.lua, como el video): el animal aparece donde reventó, cámara de frente,
      destello blanco, rayos de luz del color de la rareza, brillos, [1 en X], ¡NUEVA!, nombre y rareza.
      Después pasa a tus brazos. Se quitó la tarjeta vieja de Interfaz.lua
- [x] Poses revisadas con un R15 de bloques en el visor (arte/referencias/linea/animacion_entrada_v090.jpg)
- [x] Compila y chequeo de tipos sin avisos
- [ ] Probar en Studio (y con avatar R6: ahí el brazo no se anima, solo aparece el pompero)

## v0.8.1 — arreglo: base gris tapaba el pasillo
- [x] Bug visto por el usuario: los animales salían "abajo de una cosa gris". Era la base gris vieja del lugar
      (Baseplate de Studio, arriba en y = 0): desde v0.7.1 el pasillo está 4 studs más abajo y quedó tapado
- [x] Mapa.lua baja la Baseplate hasta Config.Mapa.BaseViejaTope (-9). Revisado en el visor (antes/después en
      arte/referencias/linea/arreglo_base_gris_v081.jpg) y que el piso de las granjas y del pasillo no tenga huecos
- [ ] Probar en Studio

## v0.8.0 — la burbuja sube de color (nueva forma de atrapar)
- [x] v0.7.1 vista por el usuario: "quedó mejor" (se seguirá puliendo de a poco)
- [x] Config.Burbuja: colores por rareza, dados de suerte (SuerteDados), variantes Gigante y Oro, tope
- [x] Servidor (Soplido.lua): al soltar sortea color (escalera de rarezas de la zona), especie y variantes;
      con suerte 1 da exactamente la tabla de la zona (simulado: 200.000 soplidos)
- [x] Cliente (Efectos.lua): la burbuja sale blanca y salta de color en el aire con destello, sonido y
      letrero ("Verde", "Azul"...); arcoíris cambia sin parar; variante = salto final con brillo (Gigante crece)
- [x] Al ¡POP! el animal aparece en tus brazos (sin susto ni carrera). Animal Estrella: reventar cerca
- [x] Se quitó el susto y la carrera (Animales.Asustar, efecto "!!", salto del escalón)
- [x] Revisado sin Studio: compila y chequeo de tipos sin avisos
- [ ] Probar en Studio
- [ ] Tarjeta "1 en X" nueva (el usuario manda un ejemplo)

## v0.7.1 — la línea igual al video "Ejemplo_Linea" (pasillo hundido)
- [x] v0.7.0 vista por el usuario: la línea NO le gustó (no se parecía al video). Lo demás (fundido, cámara, barras) bien
- [x] Todo el pasillo de los animales (piso, muros, arcos, árboles, adornos y animales) quedó Config.Mapa.Bajada (4)
      studs MÁS ABAJO. El lado de las granjas y la línea NO se movieron (la línea queda a nivel del pasto)
- [x] Línea: 2 filas de cuadritos de 3x3 naranja y amarillo con studs, de muro a muro, al borde del barranco; franja
      blanca delgada que brilla con halo suave del lado de las granjas; debajo se ve la cara de tierra del barranco
- [x] Pared invisible al borde de la línea: no se puede bajar al pasillo
- [x] El animal asustado sube el escalón de un saltito (Animales.lua) para llegar a ti
- [x] Las distancias del soplido NO cambiaron (se miden desde Config.Mapa.DistanciaDesdeZ)
- [x] Revisado sin Studio: compila, chequeo de tipos sin avisos y el mapa armado en el visor
      (arte/referencias/linea/comparacion_v071.jpg: izquierda el video, derecha el nuestro)
- [ ] Probar en Studio

## v0.7.0 — línea de soplado (reemplaza las plataformas)
- [x] v0.6.2 probada en Studio por el usuario: todo bien
- [x] Sin las 6 plataformas ni sus letreros: la franja a cuadros es la LÍNEA DE SOPLADO, de muro a muro, con borde
      blanco brillante (Neon) del lado de las granjas; una para todos
- [x] El servidor vigila la línea (Soplido.lua, cada 0.1 s): al pisarla te deja parado donde entraste (en
      Config.Mapa.LineaZ) mirando derecho, quieto; el cliente oscurece la pantalla (Config.Soplido.FundidoSegundos)
      y el soplido de 5 s empieza solo. Sin botón SOPLAR ni tecla E
- [x] Cámara fija detrás del avatar; se esconden los botones de la izquierda y RECOGER mientras soplas
- [x] La burbuja va siempre derecho por el pasillo; para soplar otra vez hay que salir de la línea y entrar
- [x] Al aparecer: delante del portón de tu corral, mirando al pasillo
- [x] Revisado sin Studio: compila y chequeo de tipos sin avisos
- [ ] Probar en Studio (2 jugadores soplando a la vez en la línea) y en celular

## v0.6.2 — barras de colores, calabaza prolija, se infla al soplar y x2 con brillo
- [x] v0.6.1 probada en Studio (PC) por el usuario: barras juntas OK, 👆 cada 10 s OK, avatar morado OK, saltar = salir OK
- [x] Barras de pulmón: 5 cuadritos apilados (rojo, naranjo, amarillo, verde oscuro, verde) que se encienden al llenarse
- [x] Calabaza prolija: cada cara inclinada es un trapecio exacto (placa + 2 cuñas), ya no hay puntas que se salen ni
      huecos en V; colas del cordón cuelgan derecho con pasos cortos; nudo sin girar. Antes/después en
      arte/referencias/calabaza/antes_despues_v062.png
- [x] Al soplar: la calabaza se infla (+7%, Config.Recamara.Inflar) y se desinfla al tomar aire; la cabeza del avatar
      empuja en 3 bocanadas, se mece y se levanta al tomar aire
- [x] x2 del 👆: morado con borde BLANCO, destellos y luz morada (todos lo ven)
- [x] Revisado sin Studio: compila, chequeo de tipos sin errores nuevos, fotos 3D de la calabaza nueva
- [ ] Probar en Studio y en celular (incluido tocar las mitades de la pantalla)

## v0.6.1 — calabaza sin botones, 👆 x2, soplido de 5 s y barras juntas
- [x] Soplido de burbujas: 5 segundos (Config.Soplido.DuracionSegundos)
- [x] Las dos barras juntas en el centro de la pantalla; en celular se toca la mitad izquierda o derecha (zonas
      invisibles); en PC A y D. La cuenta y los textos quedan arriba de las barras
- [x] Calabaza: farmea sola y siempre a la misma velocidad; no puedes caminar mientras soplas (WalkSpeed 0);
      se sale SOLO saltando (se quitó PARAR); 15 min sin tocar nada → te saca sin mensaje
- [x] Círculo rosado/morado 👆 cada 10 s en un lugar al azar (3 s en pantalla); tocarlo = x2 durante 1 s: el avatar
      sopla el doble de rápido y se ve morado con borde negro (todos lo ven). El servidor valida cada 👆 (id y tiempo)
- [x] Revisado sin Studio: compila (luau-compile) y chequeo de tipos de Roblox (luau-lsp) sin errores nuevos
- [ ] Probar en Studio y en celular: barras juntas, tocar mitades de la pantalla, 👆, saltar para salir
- [ ] ESTILO STUD de verdad (tarea aparte): referencias del usuario en Google Drive "Referencias Bubble Panic"

## v0.6.0 — Calabaza de Entrenamiento (reemplaza el ramo de globos)
- [x] Calabaza de dos bolas al lado del portón (src/server/Calabaza.lua): octágonos de caras planas (prismas y
      cuñas), cordón de cuadritos con nudo, colas y borla, boquilla con hoyo oscuro; alas de cristal desde Diamante.
      Del alto de un jugador: la boquilla a 4 studs (Config.Recamara.Tamano). Cilindro invisible para no atravesarla.
      Referencias del usuario en arte/referencias/calabaza/
- [x] Niveles sin fin: Barro (cordón rojo), Plata (cordón rojo), Oro (cordón verde), Diamante (cristal, alas,
      destellos), Esmeralda, Rubí, Amatista, Arcoíris, Galaxia, Estrellas, Supernova, Supernova II...
      (Formulas.Calabaza; mismos precios y Pulmones/s, datos guardados sin cambio). "¡CALABAZA DE ORO!" al mejorar
- [x] Pararse 0.75 s en el círculo → el servidor te pone detrás de la calabaza mirando a las plataformas → la abrazas,
      te inclinas y soplas (aire de la boca al hoyo; bocanada por la boquilla con cada soplido; todos lo ven).
      Caminar o PARAR = dejar de soplar; para volver, salir del círculo y entrar. Cruzarlo corriendo no cuenta
- [x] Alas que aletean (más rápido si soplas), Arcoíris que cambia de color, lluvia de destellos al mejorar
- [x] Revisado sin Studio: compila, chequeo de tipos, mapa armado en el Roblox simulado (ninguna cara nueva que
      parpadee; 4110 piezas), vistas 3D de los 4 niveles y de un avatar abrazándola (su boca queda a la altura de
      la boquilla) y Recamara.lua real en el Roblox simulado (96 comprobaciones)
- [ ] Probar en Studio (2 jugadores) y en celular: que el avatar quede bien detrás de la calabaza y la pose se vea bien

## v0.5.0 — investigación, granjas en fila, animales libres y ramo de globos
- [x] Investigación de Steal a Brainrot, Throw Food For Animals, Steal an Egg y Snipe For Animals (gráficos, zonas,
      mecánicas, granjas, qué engancha, cobros, eventos) → docs/INVESTIGACION.md
- [x] Las 6 granjas en UNA fila horizontal (x = +120 … −120, nada detrás), portones mirando a las plataformas. Se
      reparten primero las del centro (3, 4, 2, 5, 1, 6). Plaza a un costado; muro alrededor más ancho
- [x] Animales LIBRES (sin espacios ni candados): src/shared/Paseo.lua calcula el paseo igual en todos los
      clientes con el reloj del servidor. Caminan (acelerando y frenando), giran, comen, descansan, se alegran y
      duermen; los de bloques van dando saltitos. Nunca salen de la granja (los grandes, tampoco por la cerca) y
      dejan libre la entrada (9 studs detrás del portón)
- [x] Con un animal en brazos: el portón de TU granja brilla con "¡ENTRA AQUÍ!" y al entrar se suelta solo delante
      de ti (sin botón COLOCAR). Si se llenó mientras lo traías, va a la mochila con aviso. Desde la mochila aparece
      en el portón y entra caminando. "Espacios" = cuántos caben (8 al inicio, 24 máx.; cartel 🐾 8 > 10)
- [x] Recámara de Globos: ya no es edificio. Ramo de globos amarrado a una pesa sobre un círculo brillante del color
      de la granja (borde punteado), al lado del portón hacia afuera. Empieza con 3 globos; cada mejora agrega uno
      arriba (hasta 12 a la vista) con los colores de tus globos anteriores. Flotan (más rápido mientras inflas), el
      nuevo aparece creciendo y el Arcoíris cambia de color. Círculo amarillo "⬆ MEJORAR" delante. Los botones
      de las granjas ajenas no se te muestran (el servidor igual revisa al dueño)
- [x] Datos versión 3: la migración borra el espacio que tenía cada animal (no se pierde ninguno)
- [x] La tecla E no intenta soplar si tienes a la vista un botón del mapa (MEJORAR, ampliar): antes podía salir
      además "Párate en tu plataforma de soplado"
- [x] Revisado sin Studio: compila (28 archivos), chequeo de tipos de Roblox, mapa armado en un Roblox simulado
      (ninguna cara nueva que parpadee), vista de arriba y vistas 3D del ramo, prueba del paseo (60 animales durante
      600 s: siempre dentro, sin saltos ni giros bruscos) y Corral.lua real corriendo en el Roblox simulado
      (54 comprobaciones: soltar al entrar, mochila, vender, guardar, equipar, ampliar, cobrar, salir y volver)
- [ ] Probar en Studio (2 jugadores) y en celular

## Registro (lo más nuevo arriba)
- v0.10.1: arreglo: el pompero fallaba al guardarse (Pompero:286, soltarPose con el personaje en vez del
  estado) y el brazo quedaba torcido. Visto en el video del usuario. Los 8 sonidos ya están aprobados.
- v0.10.0: pulido general: efectos de la burbuja y la tarjeta, 8 sonidos nuevos, textura STUD (falta subirla),
  calabaza con articulaciones nuevas y 6 arreglos del servidor (trampa de toques, guardado, Robux).
- v0.9.1: el brazo ahora sí lleva el pompero a la boca (articulaciones nuevas de Roblox); cámaras: pompero →
  soplido → cabeza creando la burbuja → donde cae y explota → tarjeta. Falta probar en Studio.
- v0.9.0: animación de entrada con pompero (mano derecha), burbuja que crece según la fuerza, ¡PLOP! con
  pedacitos del piso y tarjeta nueva con rayos como el video. Falta probar en Studio.
- v0.8.1: la base gris vieja del lugar tapaba el pasillo hundido; ahora se baja sola al armar el mapa.
- v0.8.0: la burbuja sube de color en el aire (rareza) y el animal aparece en tus brazos; variantes Gigante
  y Oro; sin susto ni carrera. Falta probar en Studio.
- v0.7.1: pasillo de los animales 4 studs más abajo que la línea (como el video), pared invisible, línea de 2 filas
  de cuadritos a nivel del pasto con franja blanca brillante, el animal sube el escalón. Falta probar en Studio.
- v0.7.0: línea de soplado (una para todos, llegada con fundido a negro, soplido automático, burbuja derecho) en vez
  de las 6 plataformas. v0.6.2 probada en Studio: todo bien. Falta probar v0.7.0.
- v0.6.2: barras de 5 colores, calabaza prolija (caras en trapecio), se infla al soplar, cabeza que se mueve y x2 con
  borde blanco y destellos. v0.6.1 probada en Studio (PC): todo OK. Falta probar v0.6.2.
- v0.6.1: calabaza sin botones (farmea sola, saltar = salir, 15 min inactivo = fuera), círculo 👆 x2 morado,
  soplido de 5 s y barras juntas en el centro. Falta probar en Studio.
- v0.6.0: la Recámara de Globos ahora es la Calabaza de Entrenamiento (fotos del usuario): el avatar la abraza y
  sopla por la boquilla; Barro, Plata, Oro, Diamante con alas... Falta probar en Studio.
- v0.5.0: investigación de los 4 juegos (docs/INVESTIGACION.md), 6 granjas en una sola fila, animales que pasean
  libres y Recámara de Globos hecha de un ramo de globos al lado de la granja. Falta probar en Studio.
- v0.4.1: pasillo angosto como el video, franja con las 6 plataformas, corrales en 3 columnas, globos sin fin con
  animación de inflar y los 7 arreglos de la prueba de v0.4.0. Falta probar en Studio.
- v0.4.0 probada en Studio con 2 jugadores por el Claude local: todo bien salvo 7 detalles. Sonidos subidos (13 IDs).
- v0.4.0: se sumaron los sistemas del video de referencia, adaptados a nuestro juego (ver la sección v0.4.0). Falta probar en Studio y subir los sonidos.
- v0.3.0 (parte 1): animales con rig y animaciones en el juego. Sin importar los .glb se ven hechos de bloques (respaldo). La Pradera vuelve a 10 animales (los del plan, con arte). Falta probar en Studio.
- v0.2.1: cámara mira al campo al aparecer, 24 animales en la Pradera (antes 10), el aviso va debajo de la tarjeta "1 en X". Falta comprobar en Studio (rápido) y la carrera de 2 s desde el Desierto (necesita la ayuda de prueba).
- Etapa 2 probada en Studio: PruebaDatos 15 PASS / 0 FAIL; dinero, pendiente, pulmones, corral y mochila se conservan; el animal en brazos pasa a la mochila. Capturas en v2.
- Etapa 2 (v0.2.0): guardado robusto + prueba de duplicación, y 4 arreglos de la prueba de la Etapa 1. Falta probar en Studio.
- Etapa 1 probada en Studio (1 jugador): todo OK salvo arco muy alto, carrera lenta desde el Desierto, burbuja de costado al mirar al corral y tarjeta que se va muy rápido. Capturas en v1.
- Etapa 1 (v0.1.0): prototipo gris programado por el Claude de la nube. Sin guardado (Etapa 2).
- Etapa 0 verificada en Studio (placeId 78459066780203): un solo plugin Rojo 7.7.1 (se quitó la copia de la Tienda), scripts iguales a GitHub, Play OK. Capturas en Downloads\bubble-panic-pruebas\v0.
- Etapa 0: estructura del repo creada por el Claude de la nube.
