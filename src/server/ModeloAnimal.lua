-- Arma el modelo de un animal a partir de su rig (src/shared/Rigs.lua):
--  * Si en ServerStorage.ModelosAnimales.<Especie> está el modelo importado (3D Importer, el .glb de
--    arte/animales), usa sus MeshParts (una por pieza, se buscan por nombre).
--  * Si no, arma cada pieza con bloques (las "cajas" del rig), para poder jugar antes de importar.
-- Cada pieza se une a su padre con un Motor6D en su pivote; el cliente (Animador.lua) la anima con
-- Motor6D.Transform según el atributo "Anim" del modelo. La base (pies) es la parte "Base", anclada.
-- Los ojos y la boca son piezas aparte (Ojos_<tipo>, Boca_<tipo>); solo la de la expresión se ve.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rigs = require(Shared:WaitForChild("Rigs"))

local ModeloAnimal = {}

local function apagar(p: BasePart)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
end

local function nuevaParte(nombre: string, tam: Vector3, cf: CFrame, color: Color3?): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tam
	p.CFrame = cf
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if color then
		p.Color = color
	end
	apagar(p)
	return p
end

local function rotCaja(eje: string?, grados: number): CFrame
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

local function buscarMalla(importado: Instance?, nombre: string): MeshPart?
	if not importado then
		return nil
	end
	for _, d in ipairs(importado:GetDescendants()) do
		if d:IsA("MeshPart") and d.Name == nombre then
			return d
		end
	end
	return nil
end

function ModeloAnimal.TieneRig(especieId: string): boolean
	return Rigs[especieId] ~= nil
end

-- escala = tamaño del animal (Mini, Grande...). colorMutacion tiñe las piezas de bloques (respaldo).
function ModeloAnimal.Crear(especieId: string, escala: number, colorMutacion: Color3?): Model
	local rig = Rigs[especieId]
	assert(rig, "sin rig: " .. especieId)
	local k = Config.Arte.EscalaAnimales * escala
	local carpeta = ServerStorage:FindFirstChild(Config.Arte.CarpetaModelos)
	local importado = carpeta and carpeta:FindFirstChild(especieId)

	local modelo = Instance.new("Model")
	modelo.Name = especieId
	local base = nuevaParte("Base", Vector3.new(0.2, 0.2, 0.2), CFrame.identity)
	base.Transparency = 1
	base.Anchored = true
	base.Parent = modelo
	modelo.PrimaryPart = base

	local cara = rig.Cara
	local visible: { [string]: boolean } = {}
	if cara then
		visible["Ojos_" .. cara.Ojos] = true
		if cara.Boca then
			visible["Boca_" .. cara.Boca] = true
		end
	end

	local hosts: { [string]: BasePart } = {}
	for _, nombre in ipairs(rig.Orden) do
		local pz = rig.Piezas[nombre]
		local esCara = string.sub(nombre, 1, 5) == "Ojos_" or string.sub(nombre, 1, 5) == "Boca_"
		local oculta = esCara and not visible[nombre]
		local grupo = Instance.new("Model")
		grupo.Name = nombre
		local host: BasePart
		local malla = buscarMalla(importado, nombre)
		if malla then
			local mp = malla:Clone()
			mp.Name = "Host"
			mp.Size = pz.Tamano * k
			mp.CFrame = CFrame.new(pz.Centro * k) * (Config.Arte.GirarMallas and CFrame.Angles(0, math.pi, 0) or CFrame.identity)
			apagar(mp)
			mp.CastShadow = not esCara
			if oculta then
				mp.Transparency = 1
			end
			mp.Parent = grupo
			host = mp
		else
			-- respaldo: una parte invisible en el pivote + bloques soldados
			host = nuevaParte("Host", Vector3.new(0.1, 0.1, 0.1), CFrame.new(pz.Pivote * k))
			host.Transparency = 1
			host:SetAttribute("Invisible", true)
			host.Parent = grupo
			for i, c in ipairs(pz.Cajas) do
				local color = Color3.fromHex(string.format("%06X", c[7]))
				if colorMutacion and not esCara then
					color = color:Lerp(colorMutacion, 0.55)
				end
				local cf = CFrame.new(Vector3.new(c[1], c[2], c[3]) * k) * rotCaja(c[8], c[9])
				local b = nuevaParte("B" .. i, Vector3.new(c[4], c[5], c[6]) * k, cf, color)
				b.CastShadow = not esCara
				if oculta then
					b.Transparency = 1
				end
				b.Parent = grupo
				local w = Instance.new("WeldConstraint")
				w.Part0 = host
				w.Part1 = b
				w.Parent = b
			end
		end
		hosts[nombre] = host
		-- articulación en el pivote (sin giro: así Transform usa los mismos ejes que el visor)
		local padre = pz.Padre and hosts[pz.Padre] or base
		local piv = CFrame.new(pz.Pivote * k)
		local m6 = Instance.new("Motor6D")
		m6.Name = nombre
		m6.Part0 = padre
		m6.Part1 = host
		m6.C0 = padre.CFrame:Inverse() * piv
		m6.C1 = host.CFrame:Inverse() * piv
		m6.Parent = host
		grupo.Parent = modelo
	end

	modelo:SetAttribute("Especie", especieId)
	modelo:SetAttribute("Familia", rig.Familia)
	modelo:SetAttribute("Escala", k)
	modelo:SetAttribute("Anim", "reposo")
	CollectionService:AddTag(modelo, "Animal")
	return modelo
end

return ModeloAnimal
