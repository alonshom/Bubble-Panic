-- Bubble Panic: fórmulas compartidas por servidor y cliente.
local Config = require(script.Parent.Config)

local Formulas = {}

-- Distancia máxima de la burbuja según los Pulmones (tabla Config.Pulmones.Alcance, escala log).
function Formulas.DistanciaMaxima(pulmones: number): number
	local t = Config.Pulmones.Alcance
	local x = math.log10(1 + math.max(pulmones, 0))
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		local xa, xb = math.log10(1 + a[1]), math.log10(1 + b[1])
		if x <= xb then
			return a[2] + (b[2] - a[2]) * (x - xa) / (xb - xa)
		end
	end
	return t[#t][2]
end

-- XP (Pulmones ganados en la Recámara) que pide pasar del nivel n al n+1.
function Formulas.XPNecesaria(nivel: number): number
	local r = Config.Recamara
	return math.floor(r.XPBase * r.XPFactor ^ (nivel - 1))
end

-- Precio para ampliar el corral teniendo `espacios`.
function Formulas.PrecioAmpliar(espacios: number): number
	local c = Config.Corral
	local paso = (espacios - c.EspaciosIniciales) / c.AmpliarDe
	return math.floor(c.PrecioAmpliar * c.FactorAmpliar ^ paso)
end

function Formulas.PrecioVenta(ingreso: number): number
	return math.floor(ingreso * Config.Venta.SegundosDeIngreso)
end

-- Un paso de una barra de pulmón: baja sola por el tiempo y sube por los toques.
function Formulas.PasoBarra(valor: number, dt: number, toques: number): number
	local s = Config.Soplido
	return math.clamp(valor - s.BajadaPorSegundo * dt + toques * s.SubidaPorToque, 0, 1)
end

-- Dirección horizontal de la burbuja (la usan cliente y servidor, así coinciden).
-- Si miras hacia atrás (al corral) se refleja hacia el campo; nunca va de costado pegada al borde.
function Formulas.DireccionSoplido(dir: Vector3): Vector3?
	local d = Vector3.new(dir.X, 0, dir.Z)
	if d.Magnitude < 0.01 then
		return nil
	end
	d = d.Unit
	if d.Z < 0 then
		d = Vector3.new(d.X, 0, -d.Z)
	end
	local zMin = Config.Soplido.DireccionZMin
	if d.Z < zMin then
		local lado = d.X >= 0 and 1 or -1
		d = Vector3.new(lado * math.sqrt(1 - zMin * zMin), 0, zMin)
	end
	return d
end

function Formulas.Zona(indice: number)
	return Config.Zonas[indice]
end

-- Índice de la zona que contiene esa Z del campo (o nil si está fuera).
function Formulas.ZonaEnZ(z: number): number?
	for i, zona in ipairs(Config.Zonas) do
		if z >= zona.ZDesde and z < zona.ZHasta then
			return i
		end
	end
	return nil
end

function Formulas.Jabon(id: string)
	for _, j in ipairs(Config.Jabones) do
		if j.Id == id then
			return j
		end
	end
	return nil
end

-- Busca un tamaño o mutación por Id dentro de una lista de Config.
function Formulas.PorId(lista, id: string)
	for _, item in ipairs(lista) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

-- Pesos efectivos de una lista (tamaños o mutaciones) con la suerte aplicada.
function Formulas.Pesos(lista, suerte: number)
	local pesos, total = {}, 0
	for i, item in ipairs(lista) do
		local w = item.Peso * (item.Suerte and suerte or 1)
		pesos[i] = w
		total += w
	end
	return pesos, total
end

-- Elige un elemento de una lista con pesos. Devuelve el elemento y su probabilidad.
function Formulas.Elegir(lista, pesos, total: number, rng: Random)
	local r = rng:NextNumber() * total
	for i, item in ipairs(lista) do
		r -= pesos[i]
		if r <= 0 then
			return item, pesos[i] / total
		end
	end
	return lista[#lista], pesos[#lista] / total
end

-- Ingreso por segundo de un animal.
function Formulas.Ingreso(especieId: string, zonaIndice: number, tamanoId: string, mutacionId: string): number
	local especie = Config.Animales[especieId]
	local zona = Config.Zonas[zonaIndice]
	local rareza = Config.Rarezas[especie.Rareza]
	local tam = Formulas.PorId(Config.Tamanos, tamanoId)
	local mut = Formulas.PorId(Config.Mutaciones, mutacionId)
	return zona.Base * rareza.Mult * (tam and tam.Mult or 1) * (mut and mut.Mult or 1)
end

-- Miles con punto: 2601 -> "2.601"
function Formulas.Miles(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return out
end

-- "1 en X" a partir de una probabilidad.
function Formulas.UnoEn(p: number): string
	if p <= 0 then
		return "1 en ∞"
	end
	return "1 en " .. Formulas.Miles(math.max(1, 1 / p))
end

local SUFIJOS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- Número corto: 1234 -> "1,23K", 2500000 -> "2,5M"
function Formulas.Corto(n: number): string
	n = tonumber(n) or 0
	local negativo = n < 0
	n = math.abs(n)
	local i = 1
	while n >= 1000 and i < #SUFIJOS do
		n /= 1000
		i += 1
	end
	local s
	if i == 1 then
		if n == math.floor(n) then
			s = tostring(math.floor(n))
		else
			s = string.format("%.1f", n)
		end
	elseif n < 10 then
		s = string.format("%.2f", n)
	elseif n < 100 then
		s = string.format("%.1f", n)
	else
		s = string.format("%.0f", n)
	end
	if s:find("%.") then
		s = (s:gsub("0+$", ""))
		s = (s:gsub("%.$", ""))
	end
	s = (s:gsub("%.", ","))
	return (negativo and "-" or "") .. s .. SUFIJOS[i]
end

function Formulas.Dinero(n: number): string
	return "$" .. Formulas.Corto(n)
end

return Formulas
