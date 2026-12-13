-- Bubble Panic: TODOS los números del juego viven aquí.
-- Ver docs/PLAN.md. Las secciones vacías se llenan en cada etapa.

local Config = {}

Config.Version = "0.3.0"

-- Nombre del DataStore. En Studio se usa SIEMPRE la copia de prueba. (Guardado: Etapa 2)
Config.DataStore = {
	Real = "BubblePanic_Data_v1",
	Prueba = "BubblePanic_Data_v1_PRUEBA",
}

-- Guardado (Etapa 2)
Config.Datos = {
	Version = 1, -- súbela al cambiar la forma de los datos y agrega una migración en Datos.lua
	Reintentos = 5,
	AutoguardadoSegundos = 60,
	BloqueoSegundos = 180, -- un bloqueo de sesión sin renovar por más tiempo se considera viejo
	EsperaBloqueoSegundos = 30, -- cuánto esperar a que otro servidor suelte los datos
}

-- AYUDA DE PRUEBA: solo funciona en Studio y solo si Activo = true.
-- Sirve para probar zonas lejanas sin la Recámara de Globo (que llega en la Etapa 6).
-- Dejar SIEMPRE en false al terminar de probar.
Config.Pruebas = {
	Activo = false,
	Pulmones = 100,
	Dinero = 5000,
}

-- Soplido con dos pulmones
Config.Soplido = {
	DuracionSegundos = 3, -- tiempo fijo del soplido
	SubidaPorToque = 0.08, -- cuánto sube una barra por cada toque (0..1)
	BajadaPorSegundo = 0.35, -- cuánto baja sola cada barra (presión que se escapa)
	ToquesMaxPorSegundo = 15, -- límite humano por pulmón que revisa el servidor
	PromedioMinimo = 0.05, -- con menos, la burbuja sale "floja" y no vuela
	EsperaEntreSoplidos = 0.75, -- segundos
	RadioPlataforma = 14, -- hay que estar así de cerca de tu plataforma de soplado
	VueloSegundosMin = 0.8,
	VueloSegundosPorStud = 0.012,
	AlturaArco = 0.15, -- altura del arco = distancia * esto
	AlturaArcoMax = 18, -- tope para que la burbuja no se esconda detrás de la barra de arriba
	DireccionZMin = 0.3, -- la burbuja siempre va hacia el campo (si miras al corral, se refleja)
	RadioSusto = 22, -- el ¡POP! asusta al animal más cercano dentro de este radio
	VelocidadCarrera = 38, -- studs/s mínimos del animal asustado corriendo hacia ti
	CarreraSegundosMax = 2.2, -- si está lejos corre más rápido para llegar en este tiempo
	TeclaSoplar = Enum.KeyCode.E,
	TeclasPC = { Izquierdo = Enum.KeyCode.A, Derecho = Enum.KeyCode.D },
	-- Distancia = DistanciaMaxima(Pulmones) * promedio de las dos barras
}

-- Pulmones: la "fuerza". DistanciaMaxima = Base + PorRaiz * raíz(Pulmones)
Config.Pulmones = {
	Iniciales = 1,
	DistanciaBase = 40,
	DistanciaPorRaiz = 12,
}

-- Mapa del prototipo (bloques grises). Eje +Z = hacia el Sendero de Zonas.
Config.Mapa = {
	Corrales = 6,
	Separacion = 48, -- distancia en X entre corrales
	CorralAncho = 40,
	CorralFondo = 28,
	CorralZ = -32, -- centro del corral
	PlataformaZ = -10, -- plataforma de soplado delante del corral
	CampoX = 150, -- el campo va de -CampoX a +CampoX
	CampoZFin = 185,
	ParedAlto = 8,
	AnimalesPorZona = 10, -- si la zona no dice Cantidad
	RespawnSegundos = 3,
	VelocidadPaseo = 4,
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
}

-- Zonas: van una detrás de otra en el Sendero. ZDesde/ZHasta = franja del campo.
-- Base = $/s base de los animales de esa zona. Suerte = multiplica tamaños y mutaciones.
Config.Zonas = {
	{
		Id = "Pradera", Nombre = "Pradera Pompa", ZDesde = 5, ZHasta = 65, Suerte = 1, Base = 1, Cantidad = 24, -- más animales: es la zona al alcance al empezar
		Color = Color3.fromRGB(110, 200, 90),
		Animales = {
			{ "Pollito", 32 }, { "Conejito", 26 }, { "Patito", 14 }, { "Cerdito", 12 }, { "Ovejita", 6 },
			{ "Vaquita", 5 }, { "Erizo", 2.5 }, { "Ciervo", 2 }, { "CaballoBrillo", 0.4 }, { "Dragoncito", 0.1 },
		},
	},
	{
		Id = "Bosque", Nombre = "Bosque Burbuja", ZDesde = 65, ZHasta = 125, Suerte = 1.5, Base = 6,
		Color = Color3.fromRGB(50, 130, 70),
		Animales = { { "Ardilla", 60 }, { "Zorro", 28 }, { "Buho", 9 }, { "Oso", 2.5 }, { "Lobo", 0.5 } },
	},
	{
		Id = "Desierto", Nombre = "Desierto Jabón", ZDesde = 125, ZHasta = 185, Suerte = 2, Base = 40,
		Color = Color3.fromRGB(225, 195, 120),
		Animales = { { "Lagartija", 60 }, { "Suricata", 28 }, { "Fennec", 9 }, { "Camello", 2.5 }, { "GatoEsfinge", 0.5 } },
	},
}

-- Jabones: el equipado multiplica la Suerte (tamaños y mutaciones). Etapa 1: 3 jabones.
Config.Jabones = {
	{ Id = "Comun", Nombre = "Jabón Común", Precio = 0, Suerte = 1 },
	{ Id = "Lavanda", Nombre = "Jabón de Lavanda", Precio = 100, Suerte = 2 },
	{ Id = "Menta", Nombre = "Jabón de Menta", Precio = 1500, Suerte = 4 },
}

Config.Corral = {
	EspaciosIniciales = 8,
	Columnas = 4,
	SegundosPorCobro = 1, -- cada cuánto se suman las monedas pendientes
}

Config.Pomperos = {} -- Etapa 7: 6 pomperos (las barras bajan más lento)
Config.Recamara = {} -- Etapa 6: Recámara de Globo (Pulmones por segundo, mejoras con monedas)
Config.Pases = {} -- Etapa 10: IDs de GamePass
Config.Productos = {} -- Etapa 10: IDs de Developer Products
Config.Skins = {} -- Etapa 10

return Config
