# Bubble Panic — Plan maestro (versión texto para Claude)

> Generado desde docs/fuente/contenido.js (misma información que el PDF). Si cambias el diseño, cambia contenido.js y vuelve a generar.

# Cómo usar esta guía

Esta guía tiene **todo el juego** y las guías importantes para hacerlo. Está dividida en **etapas**. Cada tarea tiene una casilla ☐. Cuando termines una, márcala ☒ o táchala.

- **Antes de cada sesión con Claude:** pega el PROMPT MAESTRO (Anexo A) y luego el prompt de la etapa en la que vas.
- **No saltes etapas.** Cada una termina con algo que puedes jugar y probar.
- **Lo que cambie del diseño, anótalo aquí** para que la guía siempre sea la verdad.

| Parte | Qué tiene |
|---|---|
| 1. El juego | Idea, bucle, mecánicas, animales, mapa, progresión, eventos |
| 2. Robux | Pases, productos, skins (compradas y al azar), pase de temporada |
| 3. Etapas | Las 14 etapas de desarrollo con casillas y prompts |
| 4. Lo que debes tener | Cuentas, programas, ajustes y lista final antes de publicar |
| 5. Skills de Claude | Cuáles instalar, para qué sirve cada una y cuándo usarla |
| 6. Ahorrar créditos | Cómo sacarme más provecho sin gastar más |
| 7. Guías | Algoritmo de Roblox, modelos 3D, animación, reglas de Roblox |
| Anexos | Prompt maestro, CLAUDE.md, prompt para tu Claude local |

# PARTE 1 — El juego

## 1.1 La idea en una frase

> “Infla tu burbuja, ¡POP!, asusta al animal… ¡y corre directo a tus brazos!”

Nombre del juego: **Bubble Panic** (repositorio en GitHub: alonshom/Bubble-Panic).

## 1.2 Por qué es original (y no una copia)

| Lo que vimos en otros juegos | Cómo lo hacemos nuestro |
|---|---|
| Barra de potencia para lanzar comida | DOS BARRAS (pulmones) que tocas rápido con dos dedos: el promedio = qué tan lejos |
| La comida cae en una zona y atrae un animal | La burbuja EXPLOTA y ASUSTA al animal más cercano |
| El animal va hacia la comida | El animal asustado sale CORRIENDO HACIA TI y salta a tus brazos |
| Llevar el huevo/objeto a tu base | Llevas el animal en brazos y lo dejas en tu CORRAL |
| Fuerza que se entrena | PULMONES: farmeas fuerza de soplo con el tiempo soplando tu CALABAZA DE ENTRENAMIENTO |
| Base que genera dinero | CORRAL: los animales juegan, duermen y producen monedas |

Lo que **nadie más tiene**: el **¡POP! que asusta**. Es gracioso (el animal pega un salto con cara de susto) y se ve precioso en videos: burbujas de colores volando por todo el mapa y animales corriendo hacia los jugadores.

## 1.3 Lo que debe sentir el jugador (dopamina)

- Cada **5–10 segundos** pasa algo: inflar, ¡POP!, susto, carrera hacia ti, tarjeta, sube un número.
- Siempre una **meta cerca**: el próximo jabón, la próxima zona, completar una página del Índice.
- Siempre una **meta lejana**: el Secreto 1 en 1.000.000, el corral lleno de animales dorados.
- Ver tu corral crecer, y que los demás lo vean.

## 1.4 El bucle principal

> Soplar con los dos pulmones (dos barras) → vuela y ¡POP! → asusta a un animal → corre hacia ti → tarjeta “1 en X” → lo llevas a tu CORRAL → genera $/s → comprar jabones y pomperos → farmear PULMONES soplando la Calabaza de Entrenamiento (mejorarla con monedas) → llegar más lejos a zonas más raras → Gran Pop (renacer) → repetir más fuerte

## 1.5 La mecánica: SOPLAR BURBUJAS (la única)

### Paso 1 — Apuntar

- Estás en el **borde de tu zona de soplado** (frente al Sendero de Zonas). Giras la cámara hacia donde quieres que vaya la burbuja.
- En el suelo se ve una **marca/círculo de destino** que se aleja o se acerca según la fuerza de tus dos pulmones, así sabes dónde va a caer.
- Los animales raros **brillan** y tienen un icono encima: dan ganas de apuntarles.

### Paso 2 — Soplar con los DOS PULMONES

- Al tocar **SOPLAR** aparecen **dos barras verticales**, una a cada lado de la pantalla: el **pulmón izquierdo** y el **pulmón derecho**.
- Cada barra se llena **tocando rápido** su botón: **tocar y soltar, tocar y soltar** (NO mantener). Cada toque sube un poco la barra.
- Celular: un pulgar en cada barra. PC: una tecla para cada pulmón (por ejemplo **A** y **D**, o clic izquierdo/derecho). Consola: gatillo izquierdo y derecho.
- **Las barras bajan solas** todo el tiempo, como presión que se escapa. Si dejas de tocar, se vacían. Así no es tan fácil.
- El soplido dura un **tiempo fijo** (**5 segundos**, con un circulito que se va cerrando). Mientras tanto la burbuja crece en el pompero del avatar con un “fiuuuu”.
- Al terminar el tiempo: **se suman los dos valores y se saca el promedio**. Ejemplo: izquierdo 80% + derecho 60% → promedio **70%**.
- **Fuerza del soplo = promedio × Pulmones.** La burbuja sale volando con esa fuerza: más fuerza = **más lejos**.
- Como cuenta el promedio, conviene **mantener las dos barras parejas y altas**: si descuidas un pulmón, baja todo.
- Al lado se ve una regla con las **zonas** (Pradera, Bosque, Desierto…) y una flechita que muestra hasta dónde llegarías con el promedio actual.
- El **pompero** equipado hace que las barras **bajen más lento** (más fácil mantenerlas arriba).

> Fórmula: promedio = (barra izquierda + barra derecha) ÷ 2. Distancia = distancia máxima de tus Pulmones × promedio. El cliente manda los toques; el SERVIDOR revisa que el ritmo de toques sea humano (límite por segundo) y calcula la distancia.

### Paso 3 — Sale volando y ¡POP!

> **CAMBIO v0.8.0 (decisión del usuario):** ya NO se asusta a un animal ni corre hacia ti. La burbuja sale
> BLANCA y mientras vuela SUBE DE COLOR (verde, azul, morado, dorado, arcoíris = la rareza; los jabones son
> los "dados" de suerte). Al final puede dar un salto de variante (¡GIGANTE!, ¡DE ORO!). Al ¡POP! el animal
> de ese color y de esa zona aparece DIRECTO en tus brazos. Los pasos 3 y 4 de abajo quedan como historia.
> Detalle en docs/MEMORIA.md (v0.8.0) y Config.Burbuja.

- Al terminar el soplido, la burbuja **vuela en arco** (flotando, con brillo arcoíris) hasta la marca.
- Al llegar **EXPLOTA (¡POP!)** con pompitas y onda de choque.
- El **animal más cercano a la explosión** se asusta: salta, pone cara de susto (ojos grandes, signos “!!”).
- Si la explosión cae lejos de todos, sale una nube de pompitas y ningún animal (intento perdido, pero rápido de repetir).

### Paso 4 — El animal corre hacia ti

- **Animación:** el animal sale corriendo asustado **hacia ti** a toda velocidad, con polvito detrás y la cámara siguiéndolo un momento.
- Llega y **salta a tus brazos**. Aparece la **tarjeta de revelación**.
- Los animales Legendarios o más: cámara lenta, música especial y mensaje a todo el servidor.

### Paso 5 — Tarjeta “1 en X”

Tarjeta grande: **[1 en 2.601] · GIGANTE · ✨DORADO✨ · Zorro de Nieve · Legendario · +$1.240/s** → TOCA PARA CONTINUAR. Color, brillo y sonido según rareza.

### Paso 6 — Llevarlo al corral

- Llevas el animal **en brazos** (sobre la cabeza si es grande) hasta tu **corral**, que está muy cerca (pocos segundos).
- El portón de tu corral brilla y una flecha dice **“¡ENTRA AQUÍ!”**.
- Al entrar a tu corral **se suelta solo** (sin botones): pasea libre por todo el corral (no hay casillas) y empieza a generar $/s.
- Si el corral está lleno: aviso **“Tu corral está lleno”** → va a la **mochila** o lo vendes.
- Mientras cargas un animal no puedes soplar otro (salvo con el pase **Brazos Fuertes**, que deja cargar 2).

### Qué decide la rareza

| Factor | Efecto |
|---|---|
| Distancia (zona a la que llegas) | Zonas lejanas tienen animales más raros y suerte más alta |
| Animal al que apuntas | Puedes apuntar a ese animal brillante raro que viste (habilidad) |
| Jabón equipado | Mejora la tabla de rareza de los animales que aparecen |
| Suerte (pases, pociones, amigos, eventos) | Más chance de tamaño grande y mutaciones |

## 1.6 Tu corral (el tycoon)

- Capacidad (cuántos animales caben; no hay casillas, pasean libres): empiezas con **8**, llegas a **40+** con dinero, Gran Pop y pase.
- Cada animal camina, juega y duerme; muestra **+$X/s**. Las monedas se acumulan → botón **RECOGER** (o automático con pase).
- **EQUIPAR LO MEJOR**, **MOCHILA**, **VENDER**, **VENDER COMUNES**.
- **Decoración**: cercas, suelos, fuentes de burbujas, carteles (skins de corral).
- **Ganancias offline**: “¡Bienvenido de vuelta! Ganaste $X” → RECLAMAR o x2 con Robux. Máximo 8 h (12 h con pase).

## 1.7 Pulmones (la “fuerza”): la Calabaza de Entrenamiento

- Los Pulmones **no se compran**: se entrenan soplando.
- Al lado de tu corral (junto al portón, hacia afuera) está tu **Calabaza de Entrenamiento**: una calabaza de dos bolas, del alto de un jugador, con un cordón amarrado en la cintura (nudo y borla), parada en un círculo brillante del color de tu corral. Estilo bloques biselados (caras planas). (Antes era la “Recámara de Globos”; en el código se sigue llamando `Recamara`.)
- Te paras un ratito en el círculo y tu avatar se pone **detrás de la calabaza, la abraza y sopla por la boquilla** (le sale aire de la boca, se inclina, toma aire y vuelve a soplar; con cada soplido sale una bocanada por la boquilla).
- Mientras soplas, **farmeas Pulmones con el tiempo**: +X Pulmones por segundo, con números que suben, solo y siempre a la misma velocidad. Cada 10 s aparece un círculo con 👆: tocarlo = x2 durante 1 s (avatar morado con borde negro).
- Dejas de soplar con el botón de **SALTAR** (mientras soplas no puedes caminar). 15 min sin tocar nada = te saca.
- **Mejorar la calabaza se paga con MONEDAS** en el círculo amarillo **⬆ MEJORAR** de adelante. Cada mejora da más Pulmones por segundo y cambia el material: **Barro → Plata → Oro → Diamante (con alas de cristal) → Esmeralda → Rubí → Amatista → Arcoíris → Galaxia → Estrellas → Supernova → Supernova II...**, sin fin. Desde Diamante brilla con destellos y las alas aletean.
- Más Pulmones = más distancia máxima = la burbuja llega a **zonas más raras**.

| Nivel de la calabaza | Pulmones por segundo | Costo (monedas) |
|---|---|---|
| 1 — Barro | 1 | Inicio |
| 2 — Plata | 3 | $500 |
| 3 — Oro | 10 | $8K |
| 4 — Diamante (alas) | 33 | $128K |
| 5 — Esmeralda | 105 | $2M |
| 6 — Rubí | 336 | $32.8M |
| … | … | Se sigue con Gran Pop |

## 1.8 El mapa (compacto, todo cerca)

- **6–8 corrales** en semicírculo alrededor de la **Plaza de las Pompas** (tiendas, Índice, ruleta, códigos, tablero, portal de evento).
- En la boca del pasillo está la **línea de soplado** (una para todos; al pisarla empieza el soplido solo) mirando al **Sendero de Zonas**: un campo largo, en línea recta, con muros de tierra estilo stud y túneles por donde salen los animales. Las zonas van una detrás de otra: más lejos = más rara.
- Cada zona tiene su color, decoración y multiplicador de suerte, visible en un cartel.
- Todo a menos de **20 segundos caminando**.

| Zona | Suerte | Se desbloquea con |
|---|---|---|
| Pradera Pompa | x1 | Inicio |
| Bosque Burbuja | x1,5 | Pulmones 50 |
| Desierto Jabón | x2 | Pulmones 400 |
| Nieve Espuma | x3 | Pulmones 3K |
| Arrecife Burbuja | x5 | Pulmones 25K |
| Volcán Hervor | x8 | Pulmones 250K |
| Reino Chicle | x12 | Pulmones 3M + 1 Gran Pop |
| Cosmos Pompa | x20 | Pulmones 50M + 3 Gran Pop |

## 1.9 Los animales (MUCHOS y no cuadrados)

Todos se hacen con nuestro generador **tools/modelos**, en el estilo del Dragoncito: bloques biselados, pixel art, ojos grandes con brillo, mejillas, partes que se mueven (cabeza, orejas, patas, cola, alas). Animaciones por código: reposo, caminar, comer, dormir, feliz, **asustado** (salto con cara de susto) y **correr hacia ti**, y “en brazos” (pataleando contento).

Para hacer muchos rápido: **6 familias base** (cuadrúpedo, ave, pez, reptil, bípedo, flotante) con colores y accesorios distintos.

| Rareza | Color | Ejemplo de “1 en X” | $ multiplicado |
|---|---|---|---|
| Común | Gris | 1 en 2 | x1 |
| Poco común | Verde | 1 en 8 | x3 |
| Raro | Azul | 1 en 40 | x10 |
| Épico | Morado | 1 en 250 | x40 |
| Legendario | Dorado | 1 en 2.000 | x200 |
| Mítico | Rojo | 1 en 25.000 | x1.500 |
| Secreto | Arcoíris | 1 en 1.000.000 | x25.000 |

**Tamaños:** Mini x0,8 · Normal x1 · Grande x1,5 · Gigante x3 · Colosal x10 (necesita burbuja enorme y ocupa 2 espacios).

**Mutaciones** (se ven en el modelo y con partículas): Iridiscente x2 · Dorado x3 · Diamante x5 · Arcoíris x8 · Galaxia x15 · de evento (Nieve, Calabaza, Corazón) x5.

| Zona | Animales (de Común a Mítico) | Secreto |
|---|---|---|
| Pradera Pompa | Pollito, Conejito, Ovejita, Cerdito, Vaquita, Patito, Erizo, Ciervo, Caballo Brillo, Dragoncito | Unicornio Pompa |
| Bosque Burbuja | Ardilla, Mapache, Zorro, Búho, Tejón, Oso, Ciervo Musgo, Lobo, Polilla Hada, Árbol Bebé | Fénix del Bosque |
| Desierto Jabón | Lagartija, Escarabajo, Suricata, Fennec, Camello, Serpiente Dorada, Escorpión Cristal, Halcón, Gato Esfinge, Golem Arena | Faraón Gato |
| Nieve Espuma | Pingüino, Foca, Zorro Ártico, Liebre, Morsa, Reno, Oso Polar, Lobo de Nieve, Yeti Bebé, Dragón de Hielo | Mamut Aurora |
| Arrecife Burbuja | Cangrejo, Pez Globo, Tortuga, Pulpo, Delfín, Raya, Tiburón Bebé, Narval, Medusa Neón, Kraken Bebé | Ballena Pompa |
| Volcán Hervor | Salamandra, Topo Brasa, Cabra Roca, Escarabajo Lava, Toro Ígneo, Murciélago Fuego, Lagarto Magma, Grifo Ceniza, Golem Lava, Dragón Volcán | Fénix Solar |
| Reino Chicle | Osito Gomita, Conejo Algodón, Gato Galleta, Pato Chicle, Oveja Nube, Pingüino Helado, Cerdo Donut, Unicornio Caramelo, Dragón Cupcake, Llama Arcoíris | Rey Pastel |
| Cosmos Pompa | Pollito Lunar, Gato Astronauta, Perro Satélite, Medusa Estelar, Zorro Nebulosa, Ballena Galaxia, Robot Mascota, Alien Blob, Dragón Constelación, Ángel Cometa | Titán Agujero Negro |

Total inicial: **80 animales + 8 Secretos**, más los de cada evento.

## 1.10 Progresión y metas

| Sistema | Qué hace |
|---|---|
| Jabones (10 niveles) | Deciden la rareza. Jabón Común → Lavanda → Menta → Miel → Perla → Rubí → Esmeralda → Arcoíris → Estelar → Cósmico |
| Pomperos (6) | Las dos barras de pulmón bajan más lento |
| Calabaza de Entrenamiento (niveles) | Se mejora con monedas: más Pulmones por segundo |
| Espacios del corral | Se compran con dinero; más animales generando a la vez |
| Pulmones | Se entrenan; afectan todo |
| Zonas (8) | Se desbloquean con Pulmones; aviso “¡Nueva zona!” |
| Gran Pop (renacer) | Reinicia dinero y jabones; +50% $ permanente y más espacios |
| Índice | Álbum por zona; completar = RECLAMAR premio (suerte permanente, espacio, skin) |
| Logros y tablero | $/s, animal más raro, soplido más lejano, Gran Pops |

Ritmo objetivo: primer animal en **15 s**, primera mejora en **2 min**, segunda zona en **10 min**, primer Gran Pop en **1,5–2 h**. Números cortos: 1,2K · 3,4M · 5,6B · 7,8T · 9Qa…

## 1.11 Eventos

- **Animal Estrella** (cada 15 min): aparece un animal raro brillante en una zona; todos intentan alcanzarlo con su burbuja. Momento “¡RÁPIDO!” compartido.
- **Hora Arcoíris** (cada hora): x2 suerte en el servidor.
- **Viento a favor** (cada 30 min, 5 min): todas las burbujas llegan +30% más lejos.
- **Evento de temporada** (4–6 semanas): zona temporal, animales limitados, moneda del evento y su pase.
- **Evento en vivo** los fines de semana, anunciado en el grupo.

## 1.12 Social

- **Bono de amigos:** +10% suerte por amigo en el servidor (máx. +50%). Botón **Invitar** (SocialService:PromptGameInvite).
- **Visitar corrales** y dar ❤️. El corral con más ❤️ del día gana premio.
- **Regalar** pases a amigos.

## 1.13 Pantallas (UI)

- Arriba: Dinero, Pulmones, Gran Pops, $/s.
- Izquierda: Tienda, Mochila, Índice, Pases, Diario, Códigos, Ajustes.
- Al soplar: **dos barras grandes**, una a cada lado (pulmón izquierdo/derecho) para tocar con los pulgares, círculo de tiempo y regla de zonas. Fuera del soplido: botones **SOPLAR** y **RECOGER**.
- Ventanas: Jabones, Pomperos, Mejorar la Calabaza de Entrenamiento, Espacios del corral, Mochila (filtros), Índice, Pases, Skins, Ruleta, Racha diaria, Offline, Gran Pop, Códigos, Ajustes (música, efectos, gráficos bajos).
- Avisos: “Tu corral está lleno”, “Lleva tu animal al corral”, “¡Nuevo jabón!”, “¡Nueva zona!”, “¡x2 suerte activo!”.
- Estilo: bordes gruesos oscuros, degradados, letras Titan One / Luckiest Guy, iconos 3D de nuestros modelos, botones que rebotan.

## 1.14 El “jugo” (lo que lo hace bonito y adictivo)

- Burbujas con **reflejo arcoíris** que se mueve (material con brillo + textura iridiscente).
- Números que saltan, monedas que vuelan a la barra, rebote de botones.
- Cámara: sigue la burbuja un instante, zoom al susto, cámara lenta en revelaciones raras.
- El susto: el animal salta con ojos enormes y “!!”, y corre hacia ti dejando polvito. Debe dar risa.
- Partículas por rareza; pompitas pequeñas por todos lados.
- Sonidos: “fiuuu” al soplar, POP satisfactorio, fanfarria por rareza, música alegre por zona.
- Animales que reaccionan: saltan felices al recoger, bostezan de noche.

## 1.15 Economía (fórmulas de partida)

- $/s de un animal = base_zona × rareza × tamaño × mutación × Gran Pop.
- base_zona: Pradera 1 · Bosque 6 · Desierto 40 · Nieve 300 · Arrecife 2.500 · Volcán 25K · Chicle 300K · Cosmos 5M.
- Cada jabón cuesta entre 10 y 80 veces el anterior; el salto crece al avanzar.
- Todo en **un solo archivo Config.lua** para equilibrar sin tocar el código. Ajustar con los datos de analítica.

# PARTE 2 — Robux (monetización)

> Regla de oro: quien no paga se divierte; quien paga va MÁS RÁPIDO y se ve MÁS BONITO. Nada de trucos engañosos: el público son niños.

## 2.1 Pases (se compran una vez)

| Pase | Precio sugerido | Qué da |
|---|---|---|
| x2 Dinero | 199 R$ | Todo el dinero x2 |
| x2 Suerte | 249 R$ | Más chance de animales raros, tamaños y mutaciones |
| x2 Pulmones | 149 R$ | Entrenamiento doble |
| Pulmones automáticos | 299 R$ | Las dos barras se mantienen solas a ~70% (tocar tú sigue siendo mejor) |
| Recoger automático | 99 R$ | Las monedas se recogen solas |
| Brazos Fuertes | 149 R$ | Cargas 2 animales a la vez |
| +10 Espacios | 199 R$ | Más animales en el corral |
| Mochila infinita | 129 R$ | Sin límite |
| Corral directo | 179 R$ | El animal va solo a tu corral (no tienes que llevarlo) |
| VIP | 399 R$ | Etiqueta VIP, +10% de todo, zona VIP, cartel dorado |

## 2.2 Productos (se compran varias veces)

- Bolsas de dinero (3 tamaños, escalan con tu progreso).
- Poción de suerte 15 min (personal) y **Suerte para todo el servidor** 10 min con anuncio “¡Ana activó x3 suerte!” (muy viral).
- x2 ganancias offline al volver.
- Burbuja Dorada (un soplido con suerte x10).
- **Pack de inicio** (una sola vez, muy barato): dinero + poción + skin exclusiva.
- Regalar cualquier pase a un amigo.

## 2.3 Skins (con Robux Y al azar jugando)

| Tipo de skin | Con Robux | Al azar jugando |
|---|---|---|
| Burbuja (estrella, corazón, cubo, fuego, galaxia) | ✓ | ✓ 1 en 500 al soplar |
| Pompero | ✓ | ✓ en cofres del sendero |
| Calabaza de Entrenamiento (aspecto: dulces, espacio, dragón) | ✓ | ✓ premios de Índice |
| Explosión ¡POP! (confeti, estrellas, rayos) | ✓ | ✓ al llegar a la última zona |
| Corral (suelo, cerca, fuente) | ✓ | ✓ racha diaria |
| Aura de animal (solo visual) | ✓ | ✓ muy rara |

- **Caja de skins con Robux:** tabla de probabilidades visible antes de pagar (obligatorio) y oculta donde PolicyService lo prohíbe.
- **Tienda rotativa diaria** con 4 skins (da ganas de volver).
- **Skins limitadas** de temporada.

## 2.4 Pase de temporada

30 niveles por temporada (4–6 semanas), se sube con misiones diarias/semanales. Carril gratis + carril premium (~399 R$) con skins y animal exclusivo.

## 2.5 Otros ingresos

- Servidores privados (de pago, baratos).
- Pagos por tiempo de jugadores Premium (Roblox paga si juegan mucho).
- Anuncios recompensados de Roblox (si tu cuenta califica).

# PARTE 3 — Etapas de desarrollo

Cada etapa: casillas para tachar + prompt para pegar después del PROMPT MAESTRO. Al final de cada etapa: **/code-review**, prueba en celular, zip y commit.

## ETAPA 0 — Preparación

- [ ] Crear un repositorio nuevo en GitHub (Bubble-Panic ✓ ya creado).
- [ ] Crear el lugar nuevo en Roblox Studio (privado mientras se hace).
- [ ] Crear o usar un grupo de Roblox como dueño del juego.
- [ ] Rojo (programa + plugin, misma versión) y Studio MCP conectados a tu Claude local.
- [ ] Copiar tools/modelos (generador de modelos) al repo nuevo.
- [ ] Crear CLAUDE.md con las reglas (Anexo B).
- [ ] Instalar las skills elegidas (Parte 5).
- [ ] Nombre elegido: Bubble Panic ✓

```text
Etapa 0: crea la estructura del repo para Rojo (default.project.json, src/shared, src/server,
src/client), Config.lua con secciones vacías (Jabones, Pomperos, Recámara (Calabaza), Zonas, Animales,
Rarezas, Tamaños, Mutaciones, Pases, Productos, Skins), copia tools/modelos y escribe CLAUDE.md.
Dame el zip y los pasos para conectar Rojo.
```

## ETAPA 1 — Prototipo gris (¿es divertido?)

Sin arte bonito: bloques grises. Solo comprobar que soplar y hacer POP ya es divertido.

- [ ] Mapa de prueba: 1 corral + plaza + sendero con 3 zonas de colores.
- [ ] Dos barras de pulmón que se llenan tocando rápido y bajan solas; promedio al final del tiempo = fuerza. PC y celular.
- [ ] Soltar: la burbuja vuela, ¡POP!, asusta al animal “bloque” más cercano, que corre hacia ti.
- [ ] Tarjeta simple “1 en X”; llevar el animal en brazos y colocarlo en el corral.
- [ ] El animal genera $/s con número flotante; botón RECOGER.
- [ ] Tienda con 3 jabones.
- [ ] Probar con 2 jugadores a la vez.

```text
Etapa 1: prototipo gris. Dos barras de pulmón (tocar rápido, bajan solas, promedio al final
× Pulmones = distancia), burbuja que vuela en arco hasta esa distancia, ¡POP! que asusta al animal más cercano (el servidor valida
y decide con la tabla del jabón y la zona), el animal corre hacia ti, tarjeta "1 en X", llevarlo
al corral, $/s y RECOGER, tienda de 3 jabones. Sin guardado. PC y celular. Prueba con 2 jugadores.
```

## ETAPA 2 — Datos y guardado

- [ ] Módulo de datos: dinero, Pulmones, animales (id, tamaño, mutación), mochila, pases, skins, Índice, ajustes, Gran Pops.
- [ ] UpdateAsync + bloqueo de sesión + autoguardado cada 2 min + al salir + BindToClose.
- [ ] Versión de datos y migraciones.
- [ ] Base de datos de prueba separada.
- [ ] Prueba: salir/entrar sin perder nada; dos servidores no duplican.

```text
Etapa 2: sistema de datos robusto (UpdateAsync, bloqueo de sesión, reintentos, versión y
migraciones, BindToClose). Nombre de DataStore configurable; en Studio usa la copia de prueba.
Incluye una prueba de duplicación.
```

## ETAPA 3 — Arte estilo STUD (mapa + primeros animales)

- [ ] Kit de mapa stud: pasto, tierra, piedra, arena, nieve, lava, agua; cercas, árboles, rocas, fuentes de burbujas.
- [ ] Corral bonito (suelo, cerca, cartel con nombre; sin casillas: los animales pasean libres) + línea de soplado.
- [ ] Plaza de las Pompas con tiendas (mostradores con toldo).
- [ ] Sendero de zonas con muros de tierra y túneles.
- [ ] Burbuja bonita: transparente con reflejo arcoíris y brillo.
- [ ] 6 familias de animales en el generador.
- [ ] Los 10 animales de Pradera + animaciones por código (reposo, caminar, comer, dormir, feliz, susto, correr, en brazos).
- [ ] Pomperos y Calabaza de Entrenamiento 3D (calabaza de bloques biselados que cambia de material con cada mejora); burbuja iridiscente y su explosión.
- [ ] Importar los .glb a Studio y pasar los IDs de malla.
- [ ] Probar en celular (animales de pocos miles de triángulos).

```text
Etapa 3: con tools/modelos crea las 6 familias y los 10 animales de Pradera en el estilo del
Dragoncito (NO cubos). Exporta .glb + textura + rig.json, imágenes y GIFs para que yo apruebe.
Luego el código que carga las mallas por ID y las anima por pivotes.
```

## ETAPA 4 — La burbuja completa (sensación perfecta)

- [ ] Dos barras de pulmón bonitas (vibración al tocar, brillo cuando están parejas), círculo de tiempo, regla de zonas; burbuja que crece en el pompero del avatar.
- [ ] Animación del avatar soplando (Animation Editor).
- [ ] Vuelo en arco con brillo arcoíris; explosión ¡POP! con pompitas y sonido satisfactorio.
- [ ] Animales con IA simple: pasean por su zona, se asustan, corren hacia el jugador.
- [ ] Animación de susto + carrera + salto a los brazos; cámara que acompaña.
- [ ] Tarjeta “1 en X” completa: rareza, tamaño, mutación, $/s, efectos, anuncio al servidor.
- [ ] Animales raros que brillan en el sendero para poder apuntarles.

```text
Etapa 4: pule la mecánica de soplar: dos barras de pulmón con regla de zonas, marca de destino, vuelo en arco,
¡POP!, susto y carrera hacia el jugador (servidor valida distancia y elige el animal más cercano
a la explosión), tarjeta completa, tamaños y mutaciones. Que se sienta increíble en celular.
```

## ETAPA 5 — El corral

- [ ] Llevar el animal en brazos, portón que brilla con “¡ENTRA AQUÍ!”, se suelta solo al entrar y pasea libre.
- [ ] Corral lleno → mochila; VENDER, VENDER COMUNES, EQUIPAR LO MEJOR.
- [ ] Animales que pasean, juegan y duermen en el corral; monedas y RECOGER.
- [ ] Comprar más capacidad (🐾 8 > 10).
- [ ] Ganancias offline.

## ETAPA 6 — Pulmones: la Calabaza de Entrenamiento

- [ ] Calabaza de Entrenamiento al lado del corral (sobre un círculo): pararse en el círculo, el avatar la abraza y sopla por la boquilla, +Pulmones por segundo, SALTAR para salir.
- [ ] Mejoras con monedas, sin fin: Barro, Plata, Oro, Diamante (con alas)...
- [ ] Pulmones aumentan la distancia máxima del soplo.
- [ ] El servidor cuenta el tiempo dentro (no el cliente).

```text
Etapa 6: Calabaza de Entrenamiento (una calabaza al lado del corral). Mientras el jugador la sopla
gana Pulmones por segundo según su calabaza (calculado en el servidor). Mejoras con monedas sin fin:
Barro, Plata, Oro, Diamante (con alas)... Los Pulmones no se compran.
```

## ETAPA 7 — Progresión completa

- [ ] 8 zonas con desbloqueo por distancia y aviso “¡Nueva zona!”.
- [ ] 10 jabones y 6 pomperos.
- [ ] Gran Pop (renacer).
- [ ] Índice con premios, logros, tablero (OrderedDataStore).
- [ ] Formato corto de números.

```text
Etapa 7: toda la progresión de la sección 1.10. Todo en Config.lua. Dame una tabla del ritmo
esperado (minutos por hito) y una ayuda de prueba para saltar progreso que se pueda apagar.
```

## ETAPA 8 — Todos los animales

- [ ] Zonas 2 a 8: 70 animales más, en tandas de 10 (aprobar las previews de cada tanda).
- [ ] 8 Secretos con efecto especial (aura, música propia, anuncio al servidor).
- [ ] Mutaciones visuales (iridiscente, dorado, diamante, arcoíris, galaxia).
- [ ] Iconos 3D automáticos para Índice y mochila.

## ETAPA 9 — UI completa y jugo

- [ ] Kit de UI (botones, ventanas, pestañas, barras).
- [ ] Todas las pantallas de la sección 1.13.
- [ ] Números que saltan, monedas que vuelan, transiciones.
- [ ] Sonidos y música + ajustes de volumen.
- [ ] Probado en celular pequeño, tablet y PC.

## ETAPA 10 — Monetización

- [ ] Crear pases y productos en el Creator Hub; IDs en Config.lua.
- [ ] ProcessReceipt a prueba de repetición + registro de compras.
- [ ] Ventana de Pases con vista previa de cada beneficio.
- [ ] Skins: tienda, inventario, equipar, tienda rotativa diaria.
- [ ] Skins al azar jugando (tablas en el servidor).
- [ ] Caja de skins con probabilidades visibles + PolicyService.
- [ ] Pack de inicio, suerte de servidor, regalos.
- [ ] Pase de temporada.
- [ ] Probar cada compra en Studio y en el juego con cuenta de prueba.

```text
Etapa 10: monetización de la Parte 2. ProcessReceipt idempotente, GamePass con
UserOwnsGamePassAsync en caché + PromptGamePassPurchaseFinished, productos, regalos, skins
(directas, al azar y caja con probabilidades + PolicyService), pack de inicio, suerte de servidor,
pase de temporada. Dame la lista de pases/productos para crear en el Creator Hub
(nombre, precio, descripción, imagen sugerida).
```

## ETAPA 11 — Retención y social

- [ ] Racha diaria (7 días) y ruleta diaria.
- [ ] Misiones diarias y semanales.
- [ ] Códigos (“¿Conoces un código secreto?”) con caducidad.
- [ ] Bono de amigos, Invitar, visitar corrales + ❤️.
- [ ] Animal Estrella, Hora Arcoíris, Viento a favor.
- [ ] Primer evento de temporada listo.
- [ ] Notificaciones de la experiencia (con permiso del jugador).
- [ ] Premio por unirse al grupo (sin obligar).

## ETAPA 12 — Tutorial, analítica, rendimiento y pruebas

- [ ] Tutorial de 30 segundos con flechas: inflar → ¡POP! → el animal corre a ti → llevarlo al corral → recoger → soplar la Calabaza de Entrenamiento.
- [ ] AnalyticsService: embudo del tutorial, economía (fuentes/gastos), eventos propios (primer Legendario, primer Gran Pop, compras).
- [ ] Rendimiento: animar solo animales cercanos, menos detalle lejos, límite de burbujas en pantalla.
- [ ] Modo gráficos bajos.
- [ ] Anti-trampas: límites en remotos, validar distancias.
- [ ] Prueba con 5–10 amigos: anotar dónde se aburren.
- [ ] Lista de bugs vacía (o solo menores).

## ETAPA 13 — Lanzamiento y marketing

- [ ] Logo e icono finales (con el nombre elegido) + 3–5 miniaturas + video corto.
- [ ] Título y descripción con palabras clave (español e inglés).
- [ ] Cuestionario de madurez completo.
- [ ] Géneros, dispositivos (celular, tablet, PC, consola), 8 jugadores por servidor.
- [ ] Publicar; anuncios pagados con presupuesto pequeño para medir.
- [ ] Mirar retención D1/D7, tiempo de sesión, compras, y ajustar.
- [ ] Grupo/Discord para avisos y códigos.

## ETAPA 14 — Después del lanzamiento

- [ ] Actualización cada semana (animal, evento o skin) con cartel “¡ACTUALIZACIÓN!”.
- [ ] Zona nueva cada 2–4 semanas.
- [ ] Pase de temporada nuevo cada 4–6 semanas.
- [ ] Revisar analítica y equilibrar.

# PARTE 4 — Lo que tienes que tener

## 4.1 Cuentas

- [ ] Cuenta de Roblox verificada (correo; identidad si te la pide para vender o anunciar).
- [ ] Grupo de Roblox como dueño del juego (recomendado).
- [ ] GitHub con el repositorio nuevo.
- [ ] Robux para pruebas y anuncios iniciales.
- [ ] (Opcional) ElevenLabs con créditos, solo para arte final de marketing.

## 4.2 Programas en tu PC

- [ ] Roblox Studio actualizado.
- [ ] Rojo (programa + plugin, la misma versión).
- [ ] Claude Code con Studio MCP.
- [ ] Git.
- [ ] Python 3 (para correr el generador de modelos tú mismo, opcional).
- [ ] (Opcional) Blender, grabador de pantalla (OBS) para el video.

## 4.3 Ajustes en el Creator Hub

- [ ] Enable Studio Access to API Services (para probar el guardado en Studio).
- [ ] Pases y productos creados.
- [ ] Cuestionario de madurez.
- [ ] Dispositivos, máximo de jugadores, idiomas.
- [ ] Icono, miniaturas, video.

## 4.4 Lista final antes de publicar

- [ ] El guardado no pierde ni duplica nada.
- [ ] Soplar burbujas: dos barras de pulmón, vuelo, ¡POP!, susto, carrera y revelación.
- [ ] Corral: llevar, colocar, mochila, vender, equipar lo mejor, recoger.
- [ ] Pulmones en la Calabaza de Entrenamiento, zonas, jabones, pomperos, Gran Pop.
- [ ] Índice, logros, tablero, ganancias offline.
- [ ] Pases, productos, skins, caja con probabilidades, pase de temporada.
- [ ] Diarios, misiones, códigos, amigos, eventos.
- [ ] Tutorial y analítica.
- [ ] Va fluido en celular.
- [ ] Ninguna ayuda de prueba encendida.

# PARTE 5 — Skills de Claude: cuáles, para qué y cómo

## 5.1 ¿Qué es una skill?

Una skill es un **paquete de instrucciones** que Claude carga solo cuando lo necesita. Es como darle una receta guardada: en vez de explicarle cada vez cómo hacer algo, la skill ya lo dice. Ahorra tiempo, errores y contexto.

- Las skills viven en carpetas: **.claude/skills/nombre-de-la-skill/SKILL.md** (en tu proyecto) o en tu carpeta de usuario (para todos tus proyectos).
- Los plugins (paquetes con varias skills) se instalan dentro de Claude Code con el comando **/plugin**.
- Para usar una skill: escribe **/nombre-de-la-skill** o simplemente pide la tarea; Claude la usa si encaja.
- **Solo instala desde la fuente oficial** (el repositorio del autor o el marketplace de plugins). Si una skill pide claves o permisos raros, no la uses.

## 5.2 Las skills de tu video

| Skill | Para qué sirve | Cuándo usarla en este proyecto | ¿La recomiendo? |
|---|---|---|---|
| Skill Creator (Anthropic) | Crear y mejorar tus propias skills | Etapa 0 y cada vez que repitamos algo 3 veces | SÍ, la más útil |
| Superpowers | Trabajo ordenado: lluvia de ideas → plan → pruebas → revisión | Mecánicas grandes (etapas 1, 5, 6, 10) | Sí, si te gusta trabajar con planes |
| GSD (Get Shit Done) | Divide proyectos en fases y tareas, con su propio seguimiento | Igual que esta guía | Usa GSD O esta guía, no las dos |
| Review / Ultra Review | Revisar el código buscando bugs | Al final de CADA etapa (/code-review) | SÍ |
| Context Mode | Gastar menos contexto con salidas largas | Sesiones largas | Opcional |
| Claude Mem | Memoria entre sesiones | Si sientes que repites mucho | Opcional: CLAUDE.md + esta guía ya hacen de memoria |

## 5.3 Skills NUESTRAS que vamos a crear (con Skill Creator)

| Skill | Qué hace sola |
|---|---|
| release-zip | Hace el zip de la versión, el commit, y escribe el prompt para tu Claude local (cerrar Rojo, Okay/Connect, copia de prueba, capturas en la carpeta vX) |
| animal-nuevo | Crea un animal con el generador, saca imagen y GIF, lo agrega a Config.lua y al Índice |
| balance | Revisa la economía y da una tabla de minutos por hito |
| prueba-studio | Para tu Claude local: pasos de prueba en Studio, capturas y reporte |
| evento-nuevo | Crea un evento de temporada (zona, animales, moneda, pase) desde una plantilla |

**Cómo crearlas:** en Claude Code escribe: “Usa skill-creator para crear una skill llamada release-zip que haga: …” y describe los pasos. Claude la escribe, la prueba y la guarda en .claude/skills/.

## 5.4 Comandos útiles de Claude Code

| Comando | Para qué |
|---|---|
| /clear | Empezar limpio entre tareas distintas (ahorra mucho) |
| /compact | Resumir la conversación cuando se hace larga |
| /code-review | Revisar los cambios buscando bugs |
| /model | Cambiar de modelo (uno más liviano para tareas simples) |
| /plugin | Instalar plugins y skills |
| /init | Crear el CLAUDE.md del proyecto |

# PARTE 6 — Cómo sacarme más provecho sin gastar más créditos

## 6.1 Con Claude (tu plan / tus límites de uso)

- **CLAUDE.md en el repo** con las reglas fijas (Anexo B). Así no hay que repetirlas y no se olvidan.
- **Una tarea por sesión.** Usa /clear al cambiar de tema. Las conversaciones largas gastan mucho más.
- **Pide en tandas:** “haz los 10 animales del bosque” en vez de uno por uno.
- **Sé concreto:** di qué archivo, qué botón, qué esperas. Pega el error exacto o una captura.
- **Videos cortos:** 10–20 segundos del momento exacto. Los videos largos cuestan mucho y aportan poco.
- **Divide el trabajo:** yo (en la nube) programo y hago modelos; tu Claude local prueba en Studio. No pagas dos veces por lo mismo.
- **Modelo liviano para cosas simples** (/model): renombrar, mover, textos. El potente para mecánicas y bugs difíciles.
- **Decide antes de producir:** nombre, colores, lista de animales. Rehacer arte es lo que más gasta.
- **Skills propias** para lo repetido (release-zip, animal-nuevo).
- **Git siempre:** si algo sale mal, se vuelve atrás gratis en vez de rehacerlo.

## 6.2 Con ElevenLabs (créditos de imágenes)

- Nuestro generador de modelos y los renders 3D son **gratis**: úsalos para icono, miniaturas y UI.
- IA de imágenes solo para el arte final de marketing, en calidad **media** (≈185 créditos) y no alta (≈1.285).
- Primero un boceto barato; la versión cara solo cuando estés seguro.
- Te diré siempre el costo estimado antes de gastar.

## 6.3 Herramientas gratis que suben el nivel

- **Nuestro generador tools/modelos** (modelos y animaciones en el estilo que te gustó).
- **Animation Editor** y **Animation Capture** de Roblox (gratis) para animaciones del avatar.
- **Blender** (gratis) si algún día quieres retocar a mano.
- **Google Fonts** (Titan One, Luckiest Guy) para logos y UI.
- **Analítica de Roblox** (gratis): te dice dónde se aburre la gente.
- **Tus amigos como probadores**: lo más valioso y gratis.

# PARTE 7 — Guías importantes

## 7.1 Algoritmo de Roblox (de tus videos)

- Los primeros **~28 días** son la ventana donde Roblox decide si te recomienda; el **día 8** es clave (cuántos siguen volviendo).
- **Regla de 30 segundos:** si en 30 s el jugador no entiende qué hacer ni consigue algo, se va. Por eso el primer animal llega en ~15 s.
- **Jugar con amigos** pesa mucho: bono de amigos, invitar, eventos compartidos.
- **Video al pasar el mouse** en la página del juego: según el video, +39% de clics.
- Roblox muestra el juego primero a ciertas **edades**; lo importante son los **jugadores fieles** (250 que bajan a 100 fijos sigue siendo bueno).
- Los **anuncios** sirven para arrancar; el crecimiento lo da la retención.

> Son consejos de creadores, no reglas oficiales. Lo seguro: retención + tiempo de juego + que vuelvan con amigos.

## 7.2 Modelos 3D

- De tus videos: Blender con MCP + imágenes de referencia, 5–10 mil caras por modelo.
- **Nuestro camino (ya probado):** tools/modelos crea el estilo bloque biselado directamente, con partes animables, ligero y uniforme.
- Para piezas difíciles (estatuas, jefes) se puede probar Roblox Cube, Meshy o Tripo y luego ajustarlas al estilo.
- Importar: Studio → Importador 3D → archivo .glb → te da el ID de malla → me lo pasas.

## 7.3 Animación

- De tus videos: video de referencia con IA (Kling / Veo 3) → captura de movimiento (RGBMocap o Animation Capture de Roblox) → pulir.
- **Animales:** por código con pivotes (como el GIF del Dragoncito). Ligero, siempre funciona, fácil de hacer muchas.
- **Avatar soplando:** animación de Roblox hecha con Animation Editor o capturada con tu cámara.

## 7.4 Reglas de Roblox que NO podemos romper

- Arte, nombres y textos originales. Ni logos ni personajes de otros juegos.
- Aleatorio pagado: probabilidades visibles antes de pagar y respetar PolicyService.
- No engañar: nada de cuentas regresivas falsas, botones de compra disfrazados o “compra o pierdes todo”.
- Todo lo comprado se entrega siempre (ProcessReceipt bien hecho).
- Público infantil: lenguaje amable, nada violento (las burbujas son perfectas para esto).
- Cuestionario de madurez honesto.
- Nada de enlaces externos no permitidos.

# Anexo A — PROMPT MAESTRO (pegar siempre primero)

```text
Eres mi desarrollador principal de un juego de Roblox llamado "Bubble Panic".
Proyecto con Rojo: src/shared → ReplicatedStorage.Shared, src/server → ServerScriptService.Server,
src/client → StarterPlayerScripts.Client. Código en Luau, ordenado por módulos.

QUÉ JUEGO ES:
Tycoon de colección en estilo STUD (bloques con biselado suave, texturas de píxeles, colores vivos;
los animales NO son cubos: tienen partes, ojos grandes y detalles, como el Dragoncito piloto).
Cada jugador tiene su CORRAL en un mapa compacto. La ÚNICA forma de atrapar es SOPLAR BURBUJAS:
  1) Apuntas hacia la zona/animal. Aparecen DOS BARRAS (los dos pulmones) que se llenan TOCANDO
     RÁPIDO (tocar y soltar, NO mantener), una con cada dedo. Las barras BAJAN solas como presión que
     se escapa. Al terminar el tiempo de soplido se suman y se saca el PROMEDIO: ese promedio × tus
     PULMONES = fuerza del soplo = qué tan lejos llega la burbuja.
  2) Al terminar el soplido la burbuja vuela, llega a su punto y EXPLOTA (¡POP!), asusta al animal más cercano
     a la explosión y ese animal sale CORRIENDO HACIA TI (animación) y salta a tus brazos.
  3) Sale la tarjeta "1 en X". Llevas el animal en brazos y al entrar a tu CORRAL se suelta solo y pasea libre.
Zonas más lejanas = animales más raros. Los animales del corral generan $/s. El dinero compra
jabones (mejor rareza) y pomperos (las barras bajan más lento). Los PULMONES (la "fuerza") se
farmean con el tiempo soplando la CALABAZA DE ENTRENAMIENTO (no se compran); la calabaza se
mejora con monedas. El Gran Pop (renacer) multiplica todo.

REGLAS DE TRABAJO:
- Nombres, arte, mapas y textos 100% ORIGINALES. Solo nos inspiramos en tipos de mecánicas.
- No insertar modelos gratuitos de la Toolbox. El arte sale de tools/modelos (nuestro generador).
- El servidor manda: dinero, suerte, compras y premios se calculan en el servidor.
  Validar cada RemoteEvent (tipos, distancia, cooldown).
- Guardado con DataStore propio: UpdateAsync, bloqueo de sesión, reintentos, versión de datos.
  En pruebas usar SIEMPRE la copia de prueba de la base de datos.
- Robux: ProcessReceipt a prueba de repetición (guardar PurchaseId entregados).
- Aleatorio pagado: probabilidades visibles ANTES de pagar + PolicyService.
- Celular primero: botones grandes, 60 FPS en un teléfono de gama media.
- Cada entrega: qué archivos cambiaste, cómo probar paso a paso, qué falta.
- Si usas ayudas de prueba (dinero gratis, suerte alta), dímelo y apágalas al terminar.
- Explícame en español sencillo, con clics.

Lee la guía maestra y CLAUDE.md. Dime en qué etapa vamos y trabaja SOLO en esa etapa.
```

# Anexo B — CLAUDE.md (archivo de reglas del repo)

```text
# Bubble Panic
- Rojo: src/shared, src/server, src/client. Luau por módulos. Config.lua tiene todos los números.
- Arte: solo tools/modelos (estilo bloques biselados). Nunca modelos gratuitos de la Toolbox.
- Servidor autoritativo. Validar todos los remotos.
- DataStore: UpdateAsync + bloqueo de sesión. En Studio: base de datos de prueba.
- Robux: ProcessReceipt idempotente. Aleatorio pagado con probabilidades + PolicyService.
- Nombres y arte originales. Público infantil.
- Cada versión: zip, commit, y prompt para el Claude local con pasos de prueba.
- Explicar al usuario en español sencillo, con clics.
```

# Anexo C — Prompt para tu Claude local (cada versión)

```text
Expand-Archive -Force "$HOME\Downloads\bubble-panic-vX.zip" "$HOME\Downloads"
1. Cierra el rojo serve viejo y abre uno nuevo en la carpeta descomprimida.
2. En el plugin de Rojo en Studio: Okay → Connect.
3. Verifica que los scripts en Studio sean iguales a los archivos del disco.
4. No insertes modelos gratuitos.
5. Usa la base de datos de PRUEBA y no guardes el lugar.
6. Si usas ayudas de prueba, dímelo y apágalas al final.
7. Prueba los pasos de esta versión y saca capturas de la ventana real de Studio,
   maximizada, en C:\Users\<tu usuario>\Downloads\bubble-panic-pruebas\vX\
```
