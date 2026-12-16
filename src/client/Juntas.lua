-- Juntas: mover articulaciones del avatar (brazos, cintura, cuello) desde los scripts.
-- Roblox tiene DOS tipos de articulación: el viejo Motor6D y el nuevo AnimationConstraint (la "mejora de
-- articulaciones" de los avatares). Las animaciones del avatar escriben .Transform en cada cuadro, así que
-- NO lo usamos: giramos la BASE de la articulación (Motor6D.C0 o el Attachment0 del AnimationConstraint)
-- y guardamos la original para devolverla al soltar. Lo usan Pompero.lua (la línea) y
-- RecamaraCliente.lua (la calabaza); como guardan la original en un solo lugar, no se pisan.
local Juntas = {}

-- original de cada articulación que movimos (se borra al soltarla)
local originales: { [Instance]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
-- articulaciones ya encontradas de cada personaje
local cache: { [Model]: { [string]: Instance } } = setmetatable({}, { __mode = "k" }) :: any

local function esJunta(m: Instance?): boolean
	return m ~= nil and (m:IsA("Motor6D") or m:IsA("AnimationConstraint"))
end

local function buscar(personaje: Model, parte: string, nombre: string): Instance?
	local delPersonaje = cache[personaje]
	if not delPersonaje then
		delPersonaje = {}
		cache[personaje] = delPersonaje
	end
	local clave = parte .. "/" .. nombre
	local j = delPersonaje[clave]
	if j and j:IsDescendantOf(personaje) then
		return j
	end
	local p = personaje:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nombre)
	if not esJunta(m) then
		m = nil
		for _, d in ipairs(personaje:GetDescendants()) do
			if d.Name == nombre and esJunta(d) then
				m = d
				break
			end
		end
	end
	if m then
		delPersonaje[clave] = m
	end
	return m
end

-- ¿El personaje tiene esta articulación? (para saber si es R15)
function Juntas.Tiene(personaje: Model, parte: string, nombre: string): boolean
	return buscar(personaje, parte, nombre) ~= nil
end

-- Gira la articulación `giro` respecto de su posición original.
function Juntas.Poner(personaje: Model, parte: string, nombre: string, giro: CFrame)
	local j = buscar(personaje, parte, nombre)
	if not j then
		return
	end
	if j:IsA("Motor6D") then
		local orig = originales[j] or j.C0
		originales[j] = orig
		j.C0 = orig * giro
	elseif j:IsA("AnimationConstraint") then
		local a = j.Attachment0
		if a then
			local orig = originales[j] or a.CFrame
			originales[j] = orig
			a.CFrame = orig * giro
		end
	end
end

-- Devuelve la articulación a su lugar original (si la habíamos movido).
function Juntas.Soltar(personaje: Model, parte: string, nombre: string)
	local j = buscar(personaje, parte, nombre)
	local orig = j and originales[j]
	if not (j and orig) then
		return
	end
	originales[j] = nil
	if j:IsA("Motor6D") then
		j.C0 = orig
	elseif j:IsA("AnimationConstraint") and j.Attachment0 then
		j.Attachment0.CFrame = orig
	end
end

return Juntas
