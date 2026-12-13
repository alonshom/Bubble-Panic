-- Música de fondo y efectos de sonido. Los IDs están en Config.Sonidos (vacío = no suena).
-- La música sube durante el vuelo de la burbuja. Se puede apagar en Ajustes (se guarda).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local S = Config.Sonidos
local jugador = Players.LocalPlayer
local Sonidos = {}

local musica: Sound? = nil
local cache: { [string]: Sound } = {}
local enVuelo = false

local VOLUMEN = {
	Pop = 0.8, Soplar = 0.5, Moneda = 0.6, Nivel = 0.8, Perfecto = 0.8, Letra = 0.35, Nuevo = 0.8,
	Compra = 0.6, Venta = 0.6, Boton = 0.4, Error = 0.5, Susto = 0.6,
}

local function efectosActivos(): boolean
	return jugador:GetAttribute("EfectosSonido") ~= false
end

function Sonidos.Tocar(nombre: string)
	local id = S[nombre]
	if type(id) ~= "string" or id == "" or not efectosActivos() then
		return
	end
	local s = cache[nombre]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Sfx_" .. nombre
		s.SoundId = id
		s.Volume = VOLUMEN[nombre] or 0.6
		s.Parent = SoundService
		cache[nombre] = s
	end
	-- pequeñas variaciones para que no canse oír lo mismo
	s.PlaybackSpeed = (nombre == "Letra" or nombre == "Moneda" or nombre == "Pop") and (0.92 + math.random() * 0.16) or 1
	SoundService:PlayLocalSound(s)
end

local function volumenMusica(): number
	if jugador:GetAttribute("Musica") == false then
		return 0
	end
	return enVuelo and S.MusicaVolumenVuelo or S.MusicaVolumen
end

local function ajustarMusica()
	if musica then
		TweenService:Create(musica, TweenInfo.new(0.6), { Volume = volumenMusica() }):Play()
	end
end

function Sonidos.Vuelo(activo: boolean)
	enVuelo = activo
	ajustarMusica()
end

function Sonidos.Iniciar()
	if S.Musica ~= "" then
		local m = Instance.new("Sound")
		m.Name = "Musica"
		m.SoundId = S.Musica
		m.Looped = true
		m.Volume = volumenMusica()
		m.Parent = SoundService
		m:Play()
		musica = m
	end
	jugador:GetAttributeChangedSignal("Musica"):Connect(ajustarMusica)
	Remotes.Sonido.OnClientEvent:Connect(Sonidos.Tocar)
end

return Sonidos
