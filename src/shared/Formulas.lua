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

-- XP (Pulmones ganados soplando la Calabaza de Entrenamiento) que pide pasar del nivel n al n+1.
function Formulas.XPNecesaria(nivel: number): number
	local r = Config.Recamara
	return math.floor(r.XPBase * r.XPFactor ^ (nivel - 1))
end

-- Número romano (2 -> "II", 14 -> "XIV"). Desde 4000 se escribe con cifras.
local ROMANOS = { { 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" }, { 100, "C" }, { 90, "XC" }, { 50, "L" }, { 40, "XL" }, { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }
function Formulas.Romano(n: number): string
	n = math.floor(n)
	if n < 1 or n >= 4000 then
		return tostring(n)
	end
	local partes = {}
	for _, par in ipairs(ROMANOS) do
		while n >= par[1] do
			table.insert(partes, par[2])
			n -= par[1]
		end
	end
	return table.concat(partes)
end

-- Calabaza de Entrenamiento número n (sin fin). Devuelve { Nombre, Color, Material, Reflejo, Cordon,
-- Alas, Gema, Arcoiris, PorSegundo, Precio }. Después de la última de la lista sigue con números
-- romanos (Supernova II, Supernova III...), cada una de otro color y siempre con alas.
function Formulas.Calabaza(n: number)
	n = math.max(1, math.floor(tonumber(n) or 1))
	local r = Config.Recamara
	local lista = r.Calabazas
	local base = lista[math.min(n, #lista)]
	local nombre = base.Nombre
	local color = base.Color
	if n > #lista then
		nombre ..= " " .. Formulas.Romano(n - #lista + 1)
		color = Color3.fromHSV((n * 0.13) % 1, 0.7, 1)
	end
	return {
		Nombre = nombre,
		Color = color,
		Material = base.Material,
		Reflejo = base.Reflejo or 0,
		Cordon = base.Cordon,
		Alas = base.Alas == true,
		Gema = base.Gema == true,
		Arcoiris = base.Arcoiris == true,
		PorSegundo = math.floor(r.PorSegundoBase * r.PorSegundoFactor ^ (n - 1) + 0.5),
		Precio = n <= 1 and 0 or math.floor(r.PrecioBase * r.PrecioFactor ^ (n - 2)),
	}
end

-- MAYÚSCULAS que también cambian las letras con acento (string.upper no lo hace).
local ACENTOS = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ñ"] = "Ñ", ["ü"] = "Ü" }
function Formulas.Mayus(s: string): string
	s = string.upper(s)
	for min, may in pairs(ACENTOS) do
		s = string.gsub(s, min, may)
	end
	return s
end

-- "1 ticket" / "3 tickets" / "1.250 tickets"
function Formulas.Plural(n: number, singular: string, plural: string?): string
	return Formulas.Miles(n) .. " " .. (n == 1 and singular or (plural or (singular .. "s")))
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

-- ───── Burbuja que sube de color (Config.Burbuja)

-- Dados de suerte: suerte 1 = 1 dado; más suerte = más intentos por subida (crece despacio).
function Formulas.Dados(suerte: number): number
	return math.max(1, suerte) ^ Config.Burbuja.SuerteDados
end

-- Probabilidad de acertar al menos una vez con p por dado.
function Formulas.ConDados(p: number, dados: number): number
	return 1 - (1 - math.clamp(p, 0, 1)) ^ dados
end

-- Escalera de colores de una zona: las rarezas que tiene (de menor a mayor), con el peso total de cada
-- una y sus especies { { Rareza, Peso, Especies = { {Id, Peso} } } }.
function Formulas.Escalera(zonaIndice: number)
	local porRareza = {}
	local lista = {}
	for _, par in ipairs(Config.Zonas[zonaIndice].Animales) do
		local r = Config.Animales[par[1]].Rareza
		local e = porRareza[r]
		if not e then
			e = { Rareza = r, Peso = 0, Especies = {} }
			porRareza[r] = e
			table.insert(lista, e)
		end
		e.Peso += par[2]
		table.insert(e.Especies, { Id = par[1], Peso = par[2] })
	end
	table.sort(lista, function(a, b)
		return Config.Rarezas[a.Rareza].Orden < Config.Rarezas[b.Rareza].Orden
	end)
	return lista
end

-- Probabilidad de subir del escalón i al i+1 con esos dados. Con 1 dado respeta la tabla de la zona.
function Formulas.ProbSubir(escalera, i: number, dados: number): number
	if i >= #escalera then
		return 0
	end
	local aqui, arriba = 0, 0
	for j = i, #escalera do
		aqui += escalera[j].Peso
		if j > i then
			arriba += escalera[j].Peso
		end
	end
	return aqui > 0 and Formulas.ConDados(arriba / aqui, dados) or 0
end

-- Probabilidad de que la burbuja termine justo en el escalón i.
function Formulas.ProbEscalon(escalera, i: number, dados: number): number
	local p = 1
	for k = 1, i - 1 do
		p *= Formulas.ProbSubir(escalera, k, dados)
	end
	return p * (1 - Formulas.ProbSubir(escalera, i, dados))
end

-- Probabilidad de una variante (Config.Burbuja.Variantes) con esa suerte total.
function Formulas.ProbVariante(variante, suerte: number): number
	return math.min(Config.Burbuja.VarianteMax, Formulas.ConDados(variante.Prob, Formulas.Dados(suerte)))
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

-- Miles con punto: 2601 -> "2.601" (sin notación científica aunque el número sea enorme)
function Formulas.Miles(n: number): string
	n = tonumber(n) or 0
	if n ~= n then
		return "0"
	end
	local signo = n < 0 and "-" or ""
	n = math.abs(n)
	if n == math.huge then
		return signo .. "∞"
	end
	local s = string.format("%.0f", math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return (s == "0" and "" or signo) .. out
end

-- "1 en X" a partir de una probabilidad.
function Formulas.UnoEn(p: number): string
	if p <= 0 then
		return "1 en ∞"
	end
	return "1 en " .. Formulas.Miles(math.max(1, 1 / p))
end

local SUFIJOS = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- Número corto: 1234 -> "1,23K", 2500000 -> "2,5M", 999999 -> "1M"
function Formulas.Corto(n: number): string
	n = tonumber(n) or 0
	if n ~= n then
		return "0"
	end
	local negativo = n < 0
	n = math.abs(n)
	if n == math.huge then
		return (negativo and "-" or "") .. "∞"
	end
	local i = 1
	while n >= 1000 and i < #SUFIJOS do
		n /= 1000
		i += 1
	end
	local function cifras(x: number): string
		if i == 1 then
			if x == math.floor(x) then
				return string.format("%.0f", x)
			end
			return string.format("%.1f", x)
		elseif x < 10 then
			return string.format("%.2f", x)
		elseif x < 100 then
			return string.format("%.1f", x)
		end
		return string.format("%.0f", x)
	end
	local s = cifras(n)
	-- al redondear puede llegar a 1000 (999,96K -> "1000K"): pasa al sufijo siguiente (1M)
	if (tonumber(s) or 0) >= 1000 and i < #SUFIJOS then
		n /= 1000
		i += 1
		s = cifras(n)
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
