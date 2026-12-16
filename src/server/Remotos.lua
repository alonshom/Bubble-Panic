-- Crea los RemoteEvents en ReplicatedStorage.Remotes (el cliente los espera con WaitForChild).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NOMBRES = {
	"Soplido", -- cliente -> servidor: ("Toques", izq, der) (el soplido empieza solo al pisar la línea)
	"SoplidoCliente", -- servidor -> cliente: ("Llegada", fundido) / ("Empezado", duracion) / ("Fin", promedio, distancia) / ("Rechazado", motivo)
	"Efectos", -- servidor -> todos: ("Vuelo", origen, destino, duracion) / ("Pop", pos) / ("Susto", modelo)
	"Revelar", -- servidor -> cliente: tabla con los datos del animal atrapado
	"Notificar", -- servidor -> cliente: texto
	"Recoger", -- cliente -> servidor
	"Tienda", -- cliente -> servidor: ("Comprar", id) / ("Equipar", id)
	"Inventario", -- servidor -> cliente: { Corral = {...}, Mochila = {...}, Indice = {...}, Premios = {...} }
	"Animales", -- cliente -> servidor: ("Vender", id) / ("Guardar", id) / ("Colocar", id) / ("Mejor") / ("Ampliar") / ("Pedir")
	"Recamara", -- cliente -> servidor: ("Salir") al saltar / ("Dedo", id) / ("Activo") / ("Mejorar"); servidor -> cliente: ("Nivel", nivel, bono) / ("Jabon", nombre) / ("Calabaza", nombre, porSegundo) / ("Dedo", id, segundos)
	"Offline", -- servidor -> cliente: (cantidad, segundos); cliente -> servidor: ("Reclamar") / ("X2")
	"Indice", -- cliente -> servidor: ("Reclamar", zonaId)
	"Ajustes", -- cliente -> servidor: (clave, valor)
	"Sonido", -- servidor -> cliente: (nombre)
}

local carpeta = ReplicatedStorage:FindFirstChild("Remotes")
if not carpeta then
	carpeta = Instance.new("Folder")
	carpeta.Name = "Remotes"
	carpeta.Parent = ReplicatedStorage
end

local Remotos = {}
for _, nombre in ipairs(NOMBRES) do
	local r = carpeta:FindFirstChild(nombre)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = nombre
		r.Parent = carpeta
	end
	Remotos[nombre] = r
end

-- Mensaje corto en pantalla para un jugador. color: "verde" | "azul" | "rojo" | "oro" (opcional)
function Remotos.Avisar(jugador: Player, texto: string, color: string?)
	Remotos.Notificar:FireClient(jugador, texto, color)
end

function Remotos.Sonar(jugador: Player, nombre: string)
	Remotos.Sonido:FireClient(jugador, nombre)
end

return Remotos
