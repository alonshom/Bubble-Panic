-- Retratos 3D de animales para la interfaz (ViewportFrame). Se arman con las cajas del rig
-- (Rigs.lua) o con un bloque de color si la especie aún no tiene modelo. Se guarda una plantilla
-- por especie y se clona. silueta = true -> negro (animal que todavía no atrapaste).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rigs = require(Shared:WaitForChild("Rigs"))

local Retratos = {}
local plantillas: { [string]: Model } = {}

local function caja(tam: Vector3, cf: CFrame, color: Color3, padre: Instance)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
end

local function rot(eje: string?, grados: number): CFrame
	if not eje then
		return CFrame.identity
	end
	local r = math.rad(grados)
	if eje == "x" then
		return CFrame.Angles(r, 0, 0)
	elseif eje == "y" then
		return CFrame.Angles(0, r, 0)
	end
	return CFrame.Angles(0, 0, r)
end

local function plantilla(especie: string): Model
	if plantillas[especie] then
		return plantillas[especie]
	end
	local m = Instance.new("Model")
	local rig = Rigs[especie]
	if rig then
		local cara = rig.Cara
		local ojos = cara and ("Ojos_" .. cara.Ojos)
		local boca = cara and cara.Boca and ("Boca_" .. cara.Boca)
		for nombre, pz in pairs(rig.Piezas) do
			local esCara = string.sub(nombre, 1, 5) == "Ojos_" or string.sub(nombre, 1, 5) == "Boca_"
			if not esCara or nombre == ojos or nombre == boca then
				for _, c in ipairs(pz.Cajas) do
					local color = Color3.fromHex(string.format("%06X", c[7]))
					caja(Vector3.new(c[4], c[5], c[6]), CFrame.new(c[1], c[2], c[3]) * rot(c[8], c[9]), color, m)
				end
			end
		end
	else
		local e = Config.Animales[especie]
		local cuerpo = e and e.Color or Color3.new(1, 1, 1)
		local cabeza = e and e.Cabeza or cuerpo
		caja(Vector3.new(1.6, 1.2, 2.2), CFrame.new(0, 1.3, 0), cuerpo, m)
		caja(Vector3.new(1.4, 1.3, 1.3), CFrame.new(0, 2.2, -1.2), cabeza, m)
		for _, x in ipairs({ -0.3, 0.3 }) do
			caja(Vector3.new(0.25, 0.35, 0.05), CFrame.new(x, 2.35, -1.86), Color3.fromRGB(30, 30, 40), m)
		end
		for _, p in ipairs({ { -0.5, -0.7 }, { 0.5, -0.7 }, { -0.5, 0.7 }, { 0.5, 0.7 } }) do
			caja(Vector3.new(0.45, 0.8, 0.45), CFrame.new(p[1], 0.4, p[2]), cuerpo:Lerp(Color3.new(0, 0, 0), 0.25), m)
		end
	end
	plantillas[especie] = m
	return m
end

-- Pone el retrato dentro de `padre` (un Frame). Devuelve el ViewportFrame.
function Retratos.Poner(padre: GuiObject, especie: string, silueta: boolean?): ViewportFrame
	local vp = padre:FindFirstChild("Retrato") :: ViewportFrame?
	if vp then
		vp:Destroy()
	end
	vp = Instance.new("ViewportFrame")
	vp.Name = "Retrato"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = padre.ZIndex + 1
	vp.LightColor = Color3.new(1, 1, 1)
	vp.Ambient = Color3.fromRGB(170, 170, 180)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	if silueta then
		vp.ImageColor3 = Color3.new(0, 0, 0)
	end
	local m = plantilla(especie):Clone()
	m.Parent = vp
	local cf, tam = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	local radio = math.max(tam.X, tam.Y, tam.Z)
	local centro = cf.Position
	local dir = Vector3.new(-0.75, 0.35, -1).Unit -- desde adelante y un poco de lado
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(centro + dir * radio * 2.4, centro)
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = padre
	return vp :: ViewportFrame
end

return Retratos
