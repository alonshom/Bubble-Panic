--!strict
-- Bubble Panic: TODOS los números del juego viven aquí.
-- Ver docs/Bubble_Panic_Guia_Maestra.pdf. Las secciones vacías se llenan en cada etapa.

local Config = {}

Config.Version = "0.0.1"

-- Nombre del DataStore. En Studio se usa SIEMPRE la copia de prueba.
Config.DataStore = {
	Real = "BubblePanic_Data_v1",
	Prueba = "BubblePanic_Data_v1_PRUEBA",
}

-- Soplido con dos pulmones (Etapa 1)
Config.Soplido = {
	DuracionSegundos = 3, -- tiempo fijo del soplido
	SubidaPorToque = 0.08, -- cuánto sube una barra por cada toque (0..1)
	BajadaPorSegundo = 0.35, -- cuánto baja sola cada barra (presión que se escapa)
	ToquesMaxPorSegundo = 15, -- límite humano que revisa el servidor
	TeclasPC = { Izquierdo = Enum.KeyCode.A, Derecho = Enum.KeyCode.D },
	-- Distancia = DistanciaMaxima(Pulmones) * promedio de las dos barras
}

Config.Zonas = {} -- Etapa 1/7: Pradera Pompa, Bosque Burbuja, ...
Config.Rarezas = {} -- Común ... Secreto
Config.Tamanos = {} -- Mini, Normal, Grande, Gigante, Colosal
Config.Mutaciones = {} -- Iridiscente, Dorado, Diamante, Arcoíris, Galaxia
Config.Animales = {} -- 80 + 8 secretos
Config.Jabones = {} -- 10 niveles (rareza)
Config.Pomperos = {} -- 6 (las barras bajan más lento)
Config.Recamara = {} -- Recámara de Globo: niveles, Pulmones/seg, costo en monedas
Config.Corral = {} -- espacios iniciales, costos de espacios
Config.Pases = {} -- IDs de GamePass (Etapa 10)
Config.Productos = {} -- IDs de Developer Products (Etapa 10)
Config.Skins = {} -- Etapa 10

return Config
