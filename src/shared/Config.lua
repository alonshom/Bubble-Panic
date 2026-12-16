-- Bubble Panic: TODOS los números del juego viven aquí.
-- Ver docs/PLAN.md. Las secciones vacías se llenan en cada etapa.

local Config = {}

Config.Version = "0.10.0"

-- Nombre del DataStore. En Studio se usa SIEMPRE la copia de prueba. (Guardado: Etapa 2)
Config.DataStore = {
	Real = "BubblePanic_Data_v1",
	Prueba = "BubblePanic_Data_v1_PRUEBA",
}

-- Guardado (Etapa 2)
Config.Datos = {
	Version = 3, -- súbela al cambiar la forma de los datos y agrega una migración en Datos.lua
	Reintentos = 5,
	AutoguardadoSegundos = 60,
	BloqueoSegundos = 180, -- un bloqueo de sesión sin renovar por más tiempo se considera viejo
	EsperaBloqueoSegundos = 30, -- cuánto esperar a que otro servidor suelte los datos
}

-- AYUDA DE PRUEBA: solo funciona en Studio y solo si Activo = true.
-- Sirve para probar zonas lejanas sin farmear en la Calabaza de Entrenamiento.
-- Dejar SIEMPRE en false al terminar de probar.
Config.Pruebas = {
	Activo = false,
	Pulmones = 100,
	Dinero = 5000,
}

-- Soplido con dos pulmones
Config.Soplido = {
	DuracionSegundos = 5, -- tiempo fijo del soplido
	SubidaPorToque = 0.08, -- cuánto sube una barra por cada toque (0..1)
	BajadaPorSegundo = 0.35, -- cuánto baja sola cada barra (presión que se escapa)
	ToquesMaxPorSegundo = 15, -- límite humano por pulmón que revisa el servidor
	PromedioMinimo = 0.05, -- con menos, la burbuja sale "floja" y no vuela
	EsperaEntreSoplidos = 0.75, -- segundos
	FundidoSegundos = 0.4, -- al pisar la línea: la pantalla se oscurece y aclara en este tiempo; después empieza
	IntroSegundos = 3, -- animación de entrada (sacas el pompero del "bolsillo" y lo llevas a la boca); después empieza el soplido
	InflarSegundos = 1.6, -- al terminar de soplar, la burbuja crece en el pompero antes de salir volando (cámara en la cabeza)
	FOVInflar = 55, -- zoom de la cámara mientras la burbuja crece
	FOV = 70, -- campo de visión normal de la cámara (la entrada y la tarjeta lo cambian y lo devuelven a este)
	VueloSegundosMin = 2, -- mínimo para alcanzar a ver la burbuja subir de color (Config.Burbuja)
	VueloSegundosPorStud = 0.012,
	AlturaArco = 0.15, -- altura del arco = distancia * esto
	AlturaArcoMax = 18, -- tope para que la burbuja no se esconda detrás de la barra de arriba
	DireccionZMin = 0.3, -- la burbuja siempre va hacia el campo (si miras al corral, se refleja)
	RadioEstrella = 22, -- si la burbuja revienta así de cerca del Animal Estrella, te llevas ese animal
	TeclasPC = { Izquierdo = Enum.KeyCode.A, Derecho = Enum.KeyCode.D },
	-- Distancia = DistanciaMaxima(Pulmones) * promedio de las dos barras
}

-- Pulmones: la "fuerza". El alcance sale de esta tabla { Pulmones, studs } (interpolada en escala log).
-- Cada punto deja justo al inicio de una zona (ver Config.Zonas): Bosque 50, Desierto 400, Nieve 3K...
Config.Pulmones = {
	Iniciales = 1,
	Alcance = {
		{ 0, 50 }, { 50, 78 }, { 400, 138 }, { 3000, 198 }, { 25000, 258 }, { 250000, 318 }, { 5000000, 372 },
	},
	PerfectoDesde = 0.9, -- promedio de las barras para "¡PERFECTO!"
	PerfectoSuerte = 1.5, -- suerte extra de un soplido perfecto
}

-- LA BURBUJA SUBE DE COLOR MIENTRAS VUELA (v0.8.0). Sale BLANCA y en el aire puede subir a la rareza
-- siguiente de la zona donde va a reventar: blanco (Común) → verde → azul → morado → dorado → arcoíris.
-- Al hacer ¡POP! te sale un animal de ese color y de esa zona, directo a tus brazos.
-- Con suerte 1 sale igual que la tabla de la zona (Config.Zonas[n].Animales). La suerte son "dados":
-- cada subida se intenta tantas veces como dados tengas (dados = suerte ^ SuerteDados).
-- La suerte de los colores es jabón x Índice x eventos x perfecto (la zona NO cuenta: ya tiene su tabla).
Config.Burbuja = {
	Colores = {
		Comun = Color3.fromRGB(245, 248, 255), -- blanco
		PocoComun = Color3.fromRGB(80, 225, 90), -- verde
		Raro = Color3.fromRGB(60, 150, 255), -- azul
		Epico = Color3.fromRGB(175, 80, 255), -- morado
		Legendario = Color3.fromRGB(255, 200, 40), -- dorado
		Mitico = Color3.fromRGB(255, 120, 200), -- arcoíris (cambia de color sin parar)
		Secreto = Color3.fromRGB(255, 120, 200), -- arcoíris
	},
	Arcoiris = { Mitico = true, Secreto = true },
	Nombres = { Comun = "Común", PocoComun = "Verde", Raro = "Azul", Epico = "Morado", Legendario = "Dorado", Mitico = "¡ARCOÍRIS!", Secreto = "¡ARCOÍRIS!" },
	SuerteDados = 0.35, -- con suerte x10 tienes ~2,2 dados
	-- Variantes: al final del vuelo la burbuja puede dar un salto extra con brillo especial.
	-- Prob = probabilidad con 1 dado; sus dados usan TODA la suerte (zona x jabón x Índice x eventos x perfecto).
	Variantes = {
		{ Id = "Gigante", Nombre = "¡GIGANTE!", Tamano = "Gigante", Prob = 0.03, Color = Color3.fromRGB(120, 255, 200) },
		{ Id = "Oro", Nombre = "¡DE ORO!", Mutacion = "Dorado", Prob = 0.015, Color = Color3.fromRGB(255, 205, 50) },
	},
	VarianteMax = 0.5, -- tope de probabilidad de cada variante, por mucha suerte que tengas
	TamanoMin = 1.6, -- tamaño de la burbuja con un soplido muy débil...
	TamanoMax = 5.5, -- ...y con las dos barras llenas (crece en el pompero según la fuerza)
}

-- Tarjeta del animal (como el video de ejemplo): al ¡PLOP! el animal aparece donde reventó la burbuja con
-- destello blanco, rayos de luz detrás, brillos, [1 en X], ¡NUEVA!, nombre y rareza; después pasa a tus brazos.
Config.Revelar = {
	EsperaPop = 0.5, -- segundos entre el ¡PLOP! y que aparezca el animal
	Segundos = 3.2, -- lo que dura la tarjeta
}

-- Mapa estilo bloques. Eje +Z = hacia el Sendero de Zonas.
-- El Sendero es un PASILLO ANGOSTO entre muros altos (como una zanja): -CampoX..+CampoX.
-- En la boca del pasillo está la LÍNEA DE SOPLADO: una franja a cuadros naranja y amarillo de lado a
-- lado del pasillo, con borde blanco brillante del lado de las granjas. Es una sola para todos: al
-- pisarla (en cualquier punto) la pantalla se oscurece, quedas parado en la línea mirando derecho al
-- pasillo y el soplido empieza solo. Detrás están los 6 corrales en UNA SOLA FILA de lado a lado (nada
-- atrás): mirando hacia el pasillo, el corral 1 queda a la izquierda y el 6 a la derecha. Al lado de cada corral, hacia afuera y
-- frente a su esquina, está su Calabaza de Entrenamiento. La plaza queda a un costado (a la izquierda).
Config.Mapa = {
	Corrales = 6,
	LineaZ = 2, -- al pisar la línea quedas parado aquí (al medio de sus 2 filas de cuadritos)
	FranjaZ = -1, -- la línea (2 filas de cuadritos a nivel del pasto) va desde aquí hasta la boca del pasillo
	DistanciaDesdeZ = -10, -- las distancias del soplido se miden desde aquí (así el alcance de cada zona no cambia)
	Bajada = 4, -- el pasillo de los animales está así de MÁS ABAJO que la línea (no se puede entrar)
	BaseViejaTope = -9, -- la base gris del lugar (Baseplate) se baja hasta aquí para que no tape el pasillo hundido
	SalidaAdelante = 5, -- apareces así de delante del portón de tu corral, mirando al pasillo
	Separacion = 48, -- distancia en X entre corrales vecinos (entre cerca y cerca quedan 8 studs)
	CorralAncho = 40,
	CorralFondo = 48,
	CorralZ = -62, -- centro de los corrales: la cerca de adelante (con el portón) queda en z = -38
	RecamaraLado = 13, -- la Calabaza de Entrenamiento queda hacia afuera del centro del corral...
	RecamaraAdelante = 9, -- ...y así de adelante de la cerca: a pocos pasos del portón
	MejorarAdelante = 7.5, -- el círculo amarillo de MEJORAR va adelante de la calabaza
	PlazaX = 200, -- centro de la plaza (a un costado)
	PlazaZ = -62,
	CampoX = 24, -- ancho del pasillo = 48 studs (angosto, como el video de referencia)
	CampoZFin = 365,
	ParedAlto = 24, -- muros altos a los lados del pasillo; arriba hay pasto con adornos
	Meseta = 44, -- ancho del pasto de arriba de cada muro
	Losa = 12, -- tamaño de los cuadros del pasto (dos tonos)
	AnimalesPorZona = 10, -- si la zona no dice Cantidad
	RespawnSegundos = 3,
	VelocidadPaseo = 4,
	Navidad = true, -- adornos de temporada (luces, pinos, duende). false = sin adornos
}

Config.Rarezas = {
	Comun = { Nombre = "Común", Orden = 1, Color = Color3.fromRGB(190, 190, 190), Mult = 1 },
	PocoComun = { Nombre = "Poco común", Orden = 2, Color = Color3.fromRGB(90, 210, 90), Mult = 3 },
	Raro = { Nombre = "Raro", Orden = 3, Color = Color3.fromRGB(70, 150, 255), Mult = 10 },
	Epico = { Nombre = "Épico", Orden = 4, Color = Color3.fromRGB(170, 90, 255), Mult = 40 },
	Legendario = { Nombre = "Legendario", Orden = 5, Color = Color3.fromRGB(255, 200, 40), Mult = 200 },
	Mitico = { Nombre = "Mítico", Orden = 6, Color = Color3.fromRGB(255, 70, 70), Mult = 1500 },
	Secreto = { Nombre = "Secreto", Orden = 7, Color = Color3.fromRGB(255, 120, 230), Mult = 25000 },
}

-- Peso = probabilidad relativa. Escala = tamaño del modelo. Mult = multiplica el $/s.
-- La Suerte (zona x jabón) multiplica el peso de los tamaños con Suerte = true.
Config.Tamanos = {
	{ Id = "Mini", Nombre = "MINI", Peso = 20, Escala = 0.75, Mult = 0.8 },
	{ Id = "Normal", Nombre = "", Peso = 65, Escala = 1, Mult = 1 },
	{ Id = "Grande", Nombre = "GRANDE", Peso = 12, Escala = 1.3, Mult = 1.5, Suerte = true },
	{ Id = "Gigante", Nombre = "GIGANTE", Peso = 2.7, Escala = 1.7, Mult = 3, Suerte = true },
	{ Id = "Colosal", Nombre = "COLOSAL", Peso = 0.3, Escala = 2.4, Mult = 10, Suerte = true },
}

Config.Mutaciones = {
	{ Id = "Ninguna", Nombre = "", Peso = 100, Mult = 1 },
	{ Id = "Iridiscente", Nombre = "IRIDISCENTE", Peso = 4, Mult = 2, Color = Color3.fromRGB(180, 230, 255), Suerte = true },
	{ Id = "Dorado", Nombre = "DORADO", Peso = 1.5, Mult = 3, Color = Color3.fromRGB(255, 205, 50), Suerte = true },
	{ Id = "Diamante", Nombre = "DIAMANTE", Peso = 0.4, Mult = 5, Color = Color3.fromRGB(120, 240, 255), Suerte = true },
	{ Id = "Arcoiris", Nombre = "ARCOÍRIS", Peso = 0.1, Mult = 8, Color = Color3.fromRGB(255, 110, 200), Suerte = true },
	{ Id = "Galaxia", Nombre = "GALAXIA", Peso = 0.02, Mult = 15, Color = Color3.fromRGB(90, 60, 200), Suerte = true },
}

-- Animales del prototipo (Etapa 1: 3 zonas x 5). Color = cuerpo, Cabeza = color de la cabeza.
-- Cómo se ven y se animan los animales en el juego (Etapa 3).
Config.Arte = {
	EscalaAnimales = 1.5, -- 1 unidad del generador = 1,5 studs (el Pollito queda de ~2,3 studs y el Dragoncito de ~7)
	CarpetaModelos = "ModelosAnimales", -- ServerStorage.ModelosAnimales.<Especie> = modelo importado con el 3D Importer
	DistanciaAnimar = 150, -- más lejos que esto el cliente no anima (ahorra en celular)
	EnBrazosEscala = 0.6, -- tamaño del animal cuando lo llevas en brazos
	GirarMallas = true, -- el 3D Importer deja cada malla mirando al revés: se gira 180° en su centro
}

Config.Animales = {
	-- Pradera (modelos reales de tools/modelos; ver Rigs.lua). Color/Cabeza = colores de respaldo.
	Pollito = { Nombre = "Pollito", Rareza = "Comun", Color = Color3.fromRGB(255, 214, 51), Cabeza = Color3.fromRGB(255, 214, 51) },
	Conejito = { Nombre = "Conejito", Rareza = "Comun", Color = Color3.fromRGB(240, 240, 240), Cabeza = Color3.fromRGB(255, 200, 210) },
	Patito = { Nombre = "Patito", Rareza = "PocoComun", Color = Color3.fromRGB(245, 245, 245), Cabeza = Color3.fromRGB(255, 160, 40) },
	Cerdito = { Nombre = "Cerdito", Rareza = "PocoComun", Color = Color3.fromRGB(255, 143, 180), Cabeza = Color3.fromRGB(255, 111, 159) },
	Ovejita = { Nombre = "Ovejita", Rareza = "Raro", Color = Color3.fromRGB(250, 250, 245), Cabeza = Color3.fromRGB(80, 70, 70) },
	Vaquita = { Nombre = "Vaquita", Rareza = "Raro", Color = Color3.fromRGB(250, 250, 250), Cabeza = Color3.fromRGB(255, 170, 190) },
	Erizo = { Nombre = "Erizo", Rareza = "Epico", Color = Color3.fromRGB(140, 90, 60), Cabeza = Color3.fromRGB(230, 200, 150) },
	Ciervo = { Nombre = "Ciervo", Rareza = "Epico", Color = Color3.fromRGB(190, 130, 80), Cabeza = Color3.fromRGB(210, 150, 100) },
	CaballoBrillo = { Nombre = "Caballo Brillo", Rareza = "Legendario", Color = Color3.fromRGB(185, 140, 255), Cabeza = Color3.fromRGB(220, 200, 255) },
	Dragoncito = { Nombre = "Dragoncito", Rareza = "Mitico", Color = Color3.fromRGB(76, 194, 90), Cabeza = Color3.fromRGB(100, 215, 110) },

	Ardilla = { Nombre = "Ardilla", Rareza = "Comun", Color = Color3.fromRGB(200, 120, 60), Cabeza = Color3.fromRGB(220, 140, 80) },
	Zorro = { Nombre = "Zorro", Rareza = "PocoComun", Color = Color3.fromRGB(235, 120, 40), Cabeza = Color3.fromRGB(250, 245, 240) },
	Buho = { Nombre = "Búho", Rareza = "Raro", Color = Color3.fromRGB(140, 100, 70), Cabeza = Color3.fromRGB(230, 200, 150) },
	Oso = { Nombre = "Oso", Rareza = "Epico", Color = Color3.fromRGB(110, 70, 45), Cabeza = Color3.fromRGB(130, 85, 55) },
	Lobo = { Nombre = "Lobo", Rareza = "Legendario", Color = Color3.fromRGB(120, 125, 140), Cabeza = Color3.fromRGB(200, 205, 215) },

	Lagartija = { Nombre = "Lagartija", Rareza = "Comun", Color = Color3.fromRGB(150, 190, 80), Cabeza = Color3.fromRGB(170, 210, 100) },
	Suricata = { Nombre = "Suricata", Rareza = "PocoComun", Color = Color3.fromRGB(210, 180, 130), Cabeza = Color3.fromRGB(225, 195, 145) },
	Fennec = { Nombre = "Fennec", Rareza = "Raro", Color = Color3.fromRGB(240, 210, 160), Cabeza = Color3.fromRGB(250, 225, 180) },
	Camello = { Nombre = "Camello", Rareza = "Epico", Color = Color3.fromRGB(200, 160, 100), Cabeza = Color3.fromRGB(215, 175, 115) },
	GatoEsfinge = { Nombre = "Gato Esfinge", Rareza = "Legendario", Color = Color3.fromRGB(230, 190, 90), Cabeza = Color3.fromRGB(60, 90, 180) },

	Pinguino = { Nombre = "Pingüino", Rareza = "Comun", Color = Color3.fromRGB(40, 45, 60), Cabeza = Color3.fromRGB(40, 45, 60) },
	Foca = { Nombre = "Foca", Rareza = "PocoComun", Color = Color3.fromRGB(170, 180, 195), Cabeza = Color3.fromRGB(190, 200, 215) },
	ZorroArtico = { Nombre = "Zorro Ártico", Rareza = "Raro", Color = Color3.fromRGB(245, 248, 255), Cabeza = Color3.fromRGB(235, 240, 250) },
	Reno = { Nombre = "Reno", Rareza = "Epico", Color = Color3.fromRGB(150, 100, 65), Cabeza = Color3.fromRGB(170, 120, 80) },
	OsoPolar = { Nombre = "Oso Polar", Rareza = "Legendario", Color = Color3.fromRGB(250, 250, 255), Cabeza = Color3.fromRGB(240, 240, 250) },

	PezGlobo = { Nombre = "Pez Globo", Rareza = "Comun", Color = Color3.fromRGB(255, 200, 80), Cabeza = Color3.fromRGB(255, 210, 100) },
	Medusa = { Nombre = "Medusa", Rareza = "PocoComun", Color = Color3.fromRGB(255, 150, 220), Cabeza = Color3.fromRGB(255, 180, 230) },
	Tortuga = { Nombre = "Tortuga", Rareza = "Raro", Color = Color3.fromRGB(90, 170, 90), Cabeza = Color3.fromRGB(140, 200, 120) },
	Pulpo = { Nombre = "Pulpo", Rareza = "Epico", Color = Color3.fromRGB(240, 110, 120), Cabeza = Color3.fromRGB(250, 130, 140) },
	Ballenita = { Nombre = "Ballenita", Rareza = "Legendario", Color = Color3.fromRGB(80, 130, 220), Cabeza = Color3.fromRGB(110, 160, 235) },

	AjoloteLava = { Nombre = "Ajolote de Lava", Rareza = "Comun", Color = Color3.fromRGB(255, 120, 90), Cabeza = Color3.fromRGB(255, 150, 110) },
	CabraBrasa = { Nombre = "Cabra Brasa", Rareza = "PocoComun", Color = Color3.fromRGB(80, 70, 75), Cabeza = Color3.fromRGB(255, 140, 50) },
	TortugaMagma = { Nombre = "Tortuga Magma", Rareza = "Raro", Color = Color3.fromRGB(60, 50, 55), Cabeza = Color3.fromRGB(255, 100, 40) },
	Fenix = { Nombre = "Fénix", Rareza = "Epico", Color = Color3.fromRGB(255, 90, 40), Cabeza = Color3.fromRGB(255, 200, 60) },
	DragonBrasa = { Nombre = "Dragón Brasa", Rareza = "Mitico", Color = Color3.fromRGB(200, 40, 50), Cabeza = Color3.fromRGB(255, 160, 40) },
}

-- Zonas: van una detrás de otra en el Sendero. ZDesde/ZHasta = franja del campo.
-- Base = $/s base de los animales de esa zona. Suerte = multiplica tamaños y mutaciones.
-- Suelo = lo que salta del piso con el ¡PLOP! (pasto, arena, nieve, ceniza; con los colores de Tonos).
-- Tonos = los dos colores del pasto a cuadros; Muro = tierra + borde; Deco = adornos de la zona.
Config.Zonas = {
	{
		Id = "Pradera", Suelo = "pasto", Nombre = "Pradera Pompa", Icono = "🌼", ZDesde = 5, ZHasta = 65, Suerte = 1, Base = 1, Cantidad = 16,
		Color = Color3.fromRGB(110, 200, 90), Tonos = { Color3.fromRGB(84, 214, 64), Color3.fromRGB(110, 232, 84) },
		Muro = { Color3.fromRGB(150, 100, 60), Color3.fromRGB(125, 82, 50), Color3.fromRGB(84, 214, 64) }, Deco = "flores",
		Animales = {
			{ "Pollito", 32 }, { "Conejito", 26 }, { "Patito", 14 }, { "Cerdito", 12 }, { "Ovejita", 6 },
			{ "Vaquita", 5 }, { "Erizo", 2.5 }, { "Ciervo", 2 }, { "CaballoBrillo", 0.4 }, { "Dragoncito", 0.1 },
		},
	},
	{
		Id = "Bosque", Suelo = "pasto", Nombre = "Bosque Burbuja", Icono = "🌲", ZDesde = 65, ZHasta = 125, Suerte = 1.5, Base = 6,
		Color = Color3.fromRGB(50, 130, 70), Tonos = { Color3.fromRGB(46, 160, 70), Color3.fromRGB(62, 182, 86) },
		Muro = { Color3.fromRGB(120, 85, 55), Color3.fromRGB(100, 70, 45), Color3.fromRGB(46, 160, 70) }, Deco = "arboles",
		Animales = { { "Ardilla", 60 }, { "Zorro", 28 }, { "Buho", 9 }, { "Oso", 2.5 }, { "Lobo", 0.5 } },
	},
	{
		Id = "Desierto", Suelo = "arena", Nombre = "Desierto Jabón", Icono = "🌵", ZDesde = 125, ZHasta = 185, Suerte = 2, Base = 40,
		Color = Color3.fromRGB(225, 195, 120), Tonos = { Color3.fromRGB(240, 205, 120), Color3.fromRGB(250, 220, 145) },
		Muro = { Color3.fromRGB(215, 160, 90), Color3.fromRGB(195, 140, 75), Color3.fromRGB(250, 220, 145) }, Deco = "cactus",
		Animales = { { "Lagartija", 60 }, { "Suricata", 28 }, { "Fennec", 9 }, { "Camello", 2.5 }, { "GatoEsfinge", 0.5 } },
	},
	{
		Id = "Nieve", Suelo = "nieve", Nombre = "Nieve Espuma", Icono = "❄", ZDesde = 185, ZHasta = 245, Suerte = 3, Base = 300,
		Color = Color3.fromRGB(225, 240, 255), Tonos = { Color3.fromRGB(225, 240, 255), Color3.fromRGB(200, 225, 250) },
		Muro = { Color3.fromRGB(150, 185, 225), Color3.fromRGB(130, 165, 210), Color3.fromRGB(250, 252, 255) }, Deco = "pinos",
		Animales = { { "Pinguino", 55 }, { "Foca", 28 }, { "ZorroArtico", 11 }, { "Reno", 5 }, { "OsoPolar", 1 } },
	},
	{
		Id = "Arrecife", Suelo = "arena", Nombre = "Arrecife Burbuja", Icono = "🐚", ZDesde = 245, ZHasta = 305, Suerte = 5, Base = 2500,
		Color = Color3.fromRGB(80, 200, 230), Tonos = { Color3.fromRGB(245, 225, 170), Color3.fromRGB(235, 210, 150) },
		Muro = { Color3.fromRGB(70, 160, 210), Color3.fromRGB(55, 135, 190), Color3.fromRGB(90, 220, 235) }, Deco = "agua",
		Animales = { { "PezGlobo", 55 }, { "Medusa", 28 }, { "Tortuga", 11 }, { "Pulpo", 5 }, { "Ballenita", 1 } },
	},
	{
		Id = "Volcan", Suelo = "ceniza", Nombre = "Volcán Hervor", Icono = "🔥", ZDesde = 305, ZHasta = 365, Suerte = 8, Base = 25000,
		Color = Color3.fromRGB(90, 60, 70), Tonos = { Color3.fromRGB(95, 70, 80), Color3.fromRGB(110, 82, 92) },
		Muro = { Color3.fromRGB(60, 40, 70), Color3.fromRGB(45, 30, 55), Color3.fromRGB(255, 120, 40) }, Deco = "lava",
		Animales = { { "AjoloteLava", 55 }, { "CabraBrasa", 28 }, { "TortugaMagma", 11 }, { "Fenix", 5 }, { "DragonBrasa", 1 } },
	},
}

-- Jabones (la "comida" de la tienda): el equipado multiplica la Suerte (tamaños y mutaciones).
-- Nivel = nivel de soplador que pide (se sube soplando la Calabaza de Entrenamiento). Rareza = color de la carta.
Config.Jabones = {
	{ Id = "Comun", Nombre = "Jabón Común", Precio = 0, Suerte = 1, Nivel = 1, Rareza = "Comun", Color = Color3.fromRGB(235, 235, 240) },
	{ Id = "Lavanda", Nombre = "Jabón de Lavanda", Precio = 100, Suerte = 2, Nivel = 2, Rareza = "PocoComun", Color = Color3.fromRGB(185, 150, 255) },
	{ Id = "Menta", Nombre = "Jabón de Menta", Precio = 1500, Suerte = 4, Nivel = 3, Rareza = "PocoComun", Color = Color3.fromRGB(120, 240, 190) },
	{ Id = "Miel", Nombre = "Jabón de Miel", Precio = 20000, Suerte = 7, Nivel = 5, Rareza = "Raro", Color = Color3.fromRGB(255, 190, 60) },
	{ Id = "Perla", Nombre = "Jabón de Perla", Precio = 250000, Suerte = 12, Nivel = 7, Rareza = "Raro", Color = Color3.fromRGB(245, 240, 250) },
	{ Id = "Rubi", Nombre = "Jabón Rubí", Precio = 3000000, Suerte = 20, Nivel = 9, Rareza = "Epico", Color = Color3.fromRGB(240, 60, 90) },
	{ Id = "Esmeralda", Nombre = "Jabón Esmeralda", Precio = 40000000, Suerte = 35, Nivel = 11, Rareza = "Epico", Color = Color3.fromRGB(50, 210, 110) },
	{ Id = "Arcoiris", Nombre = "Jabón Arcoíris", Precio = 600000000, Suerte = 60, Nivel = 13, Rareza = "Legendario", Color = Color3.fromRGB(255, 120, 210) },
	{ Id = "Estelar", Nombre = "Jabón Estelar", Precio = 10000000000, Suerte = 100, Nivel = 15, Rareza = "Mitico", Color = Color3.fromRGB(120, 150, 255) },
	{ Id = "Cosmico", Nombre = "Jabón Cósmico", Precio = 200000000000, Suerte = 180, Nivel = 18, Rareza = "Secreto", Color = Color3.fromRGB(110, 60, 200) },
}

-- Corral: los animales NO tienen un espacio asignado: pasean libres por todo el corral.
-- "Espacios" = cuántos animales caben (el cartel 🐾 8 > 10 los amplía).
Config.Corral = {
	EspaciosIniciales = 8,
	EspaciosMax = 24, -- máximo de animales en un corral
	AmpliarDe = 2, -- cada mejora da 2 espacios
	PrecioAmpliar = 2000, -- 8 -> 10 cuesta esto
	FactorAmpliar = 4, -- cada mejora cuesta x4 la anterior
	SegundosPorCobro = 1, -- cada cuánto se suman las monedas pendientes
	-- Paseo libre (src/shared/Paseo.lua): camina a otro punto, se queda un rato y vuelve a caminar.
	Paseo = {
		Velocidad = 3.2, -- studs por segundo al caminar (cada animal +-15%)
		CicloMin = 6, -- cada ciclo = descansar + caminar a otro punto; cada animal tiene su largo
		CicloMax = 8.5,
		QuietoMin = 1.6, -- segundos mínimos de descanso por ciclo (si el punto está lejos, trota)
		DormirDesde = 4.5, -- solo se echa a dormir si el descanso dura al menos esto
		GiroMin = 0.15, -- segundos para girar antes de caminar...
		GiroPorRadian = 0.12, -- ...más esto por cada radián de giro
		Rampa = 0.45, -- segundos para acelerar al salir y para frenar al llegar
		Deriva = 0.5, -- 0..1: cuánto pesa la deriva lenta frente al salto al azar al elegir el punto
		DerivaMin = 0.8, -- cuánto avanza la deriva en cada ciclo (radianes): pasos cortos, pero
		DerivaMax = 1.3, -- con el tiempo recorre todo el corral
		Margen = 2, -- distancia mínima a la cerca (más medio animal)
		FrenteLibre = 9, -- la franja de adelante (portón, cartel y billetes) queda libre al pasear
	},
	AsentarCada = 0.2, -- segundos entre revisiones: ¿ya entró a su corral con el animal en brazos?
}

Config.Mochila = { Max = 60 }
Config.Venta = { SegundosDeIngreso = 120 } -- vender un animal da su $/s x esto

-- Ganancias mientras no estás (con lo que tenías en el corral).
Config.Offline = { MinimoSegundos = 60, MaximoHoras = 8, Factor = 1 }

-- Calabaza de Entrenamiento (en el código se sigue llamando "Recamara"): una calabaza de dos
-- bolas, del alto de un jugador, al lado de tu corral. Párate en su círculo: el avatar se pone detrás
-- de ella, la abraza y SOPLA POR LA BOQUILLA para entrenar los Pulmones, solo, sin apretar nada y siempre a la
-- misma velocidad. Cada tanto aparece un círculo con 👆: tocarlo da x2 un momento. Para salir: SALTAR.
-- Si pasas mucho rato sin tocar nada, te saca.
-- Los Pulmones ganados ahí también llenan la barra de NIVEL; cada nivel da Pulmones extra y
-- desbloquea jabones. La CALABAZA se mejora con monedas SIN FIN: Barro, Plata, Oro, Diamante (con
-- alas de cristal desde aquí)... y después de la lista sigue con números romanos (Supernova II...).
-- Calabaza n: PorSegundo = PorSegundoBase x PorSegundoFactor^(n-1); Precio = PrecioBase x PrecioFactor^(n-2).
Config.Recamara = {
	-- Material = nombre de Enum.Material; Reflejo = brillo; Cordon = color del cordón con borla;
	-- Alas = alas de cristal. Gema = brilla con destellos.
	Calabazas = {
		{ Nombre = "Barro", Color = Color3.fromRGB(214, 122, 58), Material = "SmoothPlastic", Reflejo = 0, Cordon = Color3.fromRGB(205, 35, 40) },
		{ Nombre = "Plata", Color = Color3.fromRGB(205, 210, 220), Material = "SmoothPlastic", Reflejo = 0.25, Cordon = Color3.fromRGB(205, 35, 40) },
		{ Nombre = "Oro", Color = Color3.fromRGB(240, 182, 40), Material = "SmoothPlastic", Reflejo = 0.2, Cordon = Color3.fromRGB(40, 160, 70) },
		{ Nombre = "Diamante", Color = Color3.fromRGB(160, 228, 245), Material = "Glass", Reflejo = 0.2, Cordon = Color3.fromRGB(35, 105, 125), Alas = true, Gema = true },
		{ Nombre = "Esmeralda", Color = Color3.fromRGB(60, 220, 120), Material = "Glass", Reflejo = 0.2, Cordon = Color3.fromRGB(240, 182, 40), Alas = true, Gema = true },
		{ Nombre = "Rubí", Color = Color3.fromRGB(240, 50, 80), Material = "Glass", Reflejo = 0.2, Cordon = Color3.fromRGB(240, 182, 40), Alas = true, Gema = true },
		{ Nombre = "Amatista", Color = Color3.fromRGB(170, 90, 255), Material = "Glass", Reflejo = 0.2, Cordon = Color3.fromRGB(205, 210, 220), Alas = true, Gema = true },
		{ Nombre = "Arcoíris", Color = Color3.fromRGB(255, 120, 210), Material = "Neon", Reflejo = 0, Cordon = Color3.fromRGB(255, 255, 255), Alas = true, Gema = true, Arcoiris = true },
		{ Nombre = "Galaxia", Color = Color3.fromRGB(90, 60, 220), Material = "Neon", Reflejo = 0, Cordon = Color3.fromRGB(255, 240, 120), Alas = true, Gema = true },
		{ Nombre = "Estrellas", Color = Color3.fromRGB(255, 240, 120), Material = "Neon", Reflejo = 0, Cordon = Color3.fromRGB(90, 60, 220), Alas = true, Gema = true },
		{ Nombre = "Supernova", Color = Color3.fromRGB(170, 110, 255), Material = "Neon", Reflejo = 0, Cordon = Color3.fromRGB(255, 255, 255), Alas = true, Gema = true },
	},
	PorSegundoBase = 1,
	PorSegundoFactor = 3.2,
	PrecioBase = 500, -- calabaza 2 (Plata)
	PrecioFactor = 16,
	-- Círculo rosado/morado con 👆 que aparece mientras entrenas (en un lugar al azar de la pantalla)
	DedoCadaSegundos = 10, -- cada cuánto aparece
	DedoVisibleSegundos = 3, -- si no lo tocas, desaparece después de esto
	DedoMulti = 2, -- al tocarlo: Pulmones x2, el avatar sopla x2 de rápido y se ve morado con borde negro...
	DedoX2Segundos = 1, -- ...durante este tiempo
	InactivoMinutos = 15, -- sin tocar nada (pantalla, teclado ni mouse) este rato: te saca de la calabaza
	XPBase = 30, -- XP del nivel 1 -> 2
	XPFactor = 1.35, -- cada nivel pide x esto
	BonoNivel = 5, -- Pulmones extra al subir: BonoNivel x nivel
	Radio = 4.5, -- radio del círculo de la calabaza: parado ahí (un ratito) te pones a soplar
	EsperaEntrar = 0.75, -- segundos parado en el círculo antes de ponerte a soplar (cruzarlo corriendo no cuenta)
	Tamano = 0.94, -- escala de la calabaza: con 0.94 la boquilla queda a 4 studs del piso (la alcanza un avatar normal inclinado)
	PuestoAtras = 2.1, -- el avatar sopla parado así de atrás del centro de la calabaza, mirando a la línea
	RadioQuieto = 2, -- si algo te empuja así de lejos de tu puesto, dejas de soplar (caminar no se puede: velocidad 0)
	Inflar = 0.07, -- con cada soplido la calabaza se hincha hasta +7% y se deshincha al tomar aire
	SoploSegundos = 2.4, -- cada soplido (soplar y tomar aire) dura esto (la mitad con el x2 del 👆)
}

-- Índice: atrapar cada animal de una zona -> RECLAMAR = suerte permanente.
Config.Indice = { SuertePorZona = 0.1 }

-- Eventos del servidor (plan 1.11) y reparto de regalos de temporada.
Config.Eventos = {
	Viento = { CadaMinutos = 30, DuraMinutos = 5, Alcance = 1.3 }, -- burbujas +30% más lejos
	Arcoiris = { CadaMinutos = 60, DuraMinutos = 10, Suerte = 2 }, -- x2 suerte en el servidor
	Estrella = { CadaMinutos = 15 }, -- aparece un animal raro brillante
	Regalos = { CadaMinutos = 30, TicketPorAtrapado = 1, DineroPorTicket = 60 }, -- segundos de tu $/s por ticket
}

Config.Pomperos = {} -- Etapa 7: 6 pomperos (las barras bajan más lento)
Config.Pases = {} -- Etapa 10: IDs de GamePass
-- Developer Products (Robux). 0 = todavía no creado: el botón no aparece.
Config.Productos = {
	OfflineX2 = 0, -- "2X" en la ventana de bienvenida
}
Config.Skins = {} -- Etapa 10

-- Sonidos: sube los archivos de arte/audio con el Asset Manager y pega aquí los IDs
-- ("rbxassetid://123..."). Vacío = no suena (el juego funciona igual).
-- ESTILO STUD (referencias del usuario en arte/referencias/estilo_stud): tacos cuadrados en todas las
-- piezas del mapa. La textura (arte/texturas/stud_color.png y stud_normal.png) va en un MaterialVariant
-- que crea Rojo en MaterialService (default.project.json): color 92500861826985, relieve 134540543304624.
Config.Estilo = {
	Variante = "BurbujaStud", -- nombre del MaterialVariant (igual que en default.project.json)
	StudsPorCuadro = 3, -- tamaño del cuadro de la textura (2x2 tacos): 3 = cada taco mide 1,5 studs
	Brillo = { Intensidad = 0.5, Tamano = 24, Umbral = 0.92 }, -- BloomEffect (solo lo muy claro brilla)
	Activo = true, -- false = todo liso como antes (imágenes subidas: ids en default.project.json)
}

Config.Sonidos = {
	Musica = "rbxassetid://78614696540056", -- musica_pompas.ogg (144 BPM, en bucle)
	MusicaVolumen = 0.35,
	MusicaVolumenVuelo = 0.6,
	Pop = "rbxassetid://116971126959236", -- pop.ogg
	Soplar = "rbxassetid://83202225490729", -- soplar.ogg
	Moneda = "rbxassetid://118207009169894", -- moneda.ogg
	Nivel = "rbxassetid://89838622057610", -- nivel.ogg
	Perfecto = "rbxassetid://135970292324801", -- perfecto.ogg
	Letra = "rbxassetid://75411775807066", -- letra.ogg
	Nuevo = "rbxassetid://136781933958774", -- nuevo.ogg
	Compra = "rbxassetid://75536992897151", -- compra.ogg
	Venta = "rbxassetid://116265328478017", -- venta.ogg
	Boton = "rbxassetid://111166269079247", -- boton.ogg
	Error = "rbxassetid://137943194714038", -- error.ogg
	Susto = "rbxassetid://92042413014773", -- susto.ogg
	-- v0.10: sonidos nuevos (arte/audio), subidos con Open Cloud. Vacío = suena uno parecido (Sonidos.lua)
	Puf = "rbxassetid://88326483489750", -- puf.ogg (el pompero aparece en la mano)
	Inflar = "rbxassetid://91690393996833", -- inflar.ogg (la burbuja crece en el pompero)
	Whoosh = "rbxassetid://134332492905587", -- whoosh.ogg (la burbuja sale volando / la cámara se mueve)
	Plop = "rbxassetid://90660456875730", -- plop.ogg (la burbuja revienta en el piso)
	Confeti = "rbxassetid://84426858116833", -- confeti.ogg (tarjeta Épica o mejor)
	TarjetaNormal = "rbxassetid://84498066355864", -- tarjeta_normal.ogg (rareza Común a Rara)
	TarjetaEpica = "rbxassetid://105581057055000", -- tarjeta_epica.ogg (Épica)
	TarjetaLegendaria = "rbxassetid://119279778472006", -- tarjeta_legendaria.ogg (Legendaria o más)
}

return Config
