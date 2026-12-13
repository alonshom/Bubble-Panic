-- Crea los RemoteEvents en ReplicatedStorage.Remotes (el cliente los espera con WaitForChild).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NOMBRES = {
	"Soplido", -- cliente -> servidor: ("Empezar", dir) / ("Toques", izq, der, dir)
	"SoplidoCliente", -- servidor -> cliente: ("Empezado", duracion) / ("Fin", promedio, distancia) / ("Rechazado", motivo)
	"Efectos", -- servidor -> todos: ("Vuelo", origen, destino, duracion) / ("Pop", pos) / ("Susto", modelo)
	"Revelar", -- servidor -> cliente: tabla con los datos del animal atrapado
	"Notificar", -- servidor -> cliente: texto
	"Recoger", -- cliente -> servidor
	"Colocar", -- cliente -> servidor: (numeroDeEspacio)
	"Tienda", -- cliente -> servidor: ("Comprar", id) / ("Equipar", id)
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

-- Mensaje corto en pantalla para un jugador.
function Remotos.Avisar(jugador: Player, texto: string)
	Remotos.Notificar:FireClient(jugador, texto)
end

return Remotos
