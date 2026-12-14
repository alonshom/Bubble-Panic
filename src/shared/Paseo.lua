-- Paseo libre de los animales del corral (v0.5.0): NO hay espacios asignados.
-- Cada animal camina de un punto a otro DENTRO de su corral, se detiene a hacer algo (comer, mirar,
-- festejar o dormir) y vuelve a caminar. Es una función pura del reloj del servidor
-- (Workspace:GetServerTimeNow()): todos los jugadores lo ven igual, el servidor no mueve nada cuadro
-- a cuadro y no gasta red. Lo usa el cliente (Animador.lua) en cada cuadro; el servidor solo lo usa
-- para poner el modelo en su lugar al crearlo (Corral.lua).
--
-- Cómo funciona: el tiempo se divide en ciclos de C segundos (cada animal tiene su C). En el ciclo k
-- el animal está quieto en el punto B(k), al final gira y camina hasta B(k+1) (acelera y frena).
-- Los puntos mezclan una deriva lenta (seno) con un salto al azar: así recorre TODO el corral, pero
-- con pasos cortos, como un animal que pasta. |w·sen + (1-w)·azar| <= 1: nunca sale del área.
-- Si el animal acaba de llegar (lo soltaste o lo sacaste de la mochila), su primer ciclo empieza
-- justo ahí: B(k0) = donde apareció, y lo festeja.
local Config = require(script.Parent.Config)

local P = Config.Corral.Paseo

local Paseo = {}

export type Datos = {
	Cx: number, -- centro del área de paseo
	Cz: number,
	Y: number, -- altura del piso (los pies del animal)
	Hx: number, -- medio ancho y medio fondo del área (ya sin el margen del tamaño del animal)
	Hz: number,
	Semilla: number,
	Ciclo: number, -- segundos por ciclo
	Desfase: number,
	Velocidad: number, -- studs por segundo al caminar
	Ax: number, -- deriva lenta: frecuencia (por ciclo) y fase en X y en Z
	Az: number,
	Px: number,
	Pz: number,
	K0: number?, -- primer ciclo (si acaba de llegar) y dónde apareció
	X0: number?,
	Z0: number?,
}

local MOD = 2147483647 -- 2^31 - 1
local EPOCA = 1750000000 -- se resta al reloj para que los números de ciclo sean chicos
local DOS_PI = 2 * math.pi
local sqrt, sin, floor, atan2, abs = math.sqrt, math.sin, math.floor, math.atan2, math.abs

-- Mezcla un entero: 4 rondas de "desplazar y mezclar bits" + multiplicar (MINSTD). Siempre exacto:
-- x < 2^31 y 48271 < 2^16, así que cada producto cabe de sobra en los 53 bits de un número.
local function ronda(x: number, s: number): number
	x = bit32.bxor(x, bit32.rshift(x, s))
	return (x * 48271) % MOD
end
local function mezclar(x: number): number
	x = ronda(ronda(ronda(ronda(x % MOD, 15), 13), 16), 11)
	return bit32.bxor(x, bit32.rshift(x, 16))
end

-- Número "al azar" en [0, 1) que siempre es el mismo para (semilla, k, sal).
local function azar(semilla: number, k: number, sal: number): number
	return mezclar(mezclar(semilla * 31 + sal) + k) / MOD
end
Paseo._Azar = azar -- para las pruebas

-- Datos del paseo de un animal.
-- centro: centro del área (Y = piso). medio: medio ancho (X) y medio fondo (Y) del área.
-- semilla: entero propio del animal. desde/inicio: dónde y cuándo apareció (opcional; inicio es la
-- hora del servidor).
function Paseo.Nuevo(centro: Vector3, medio: Vector2, semilla: number, desde: Vector3?, inicio: number?): Datos
	semilla = floor(math.abs(semilla)) % MOD
	local function r(sal: number): number
		return azar(semilla, 0, sal)
	end
	local ciclo = P.CicloMin + (P.CicloMax - P.CicloMin) * r(1)
	local d: Datos = {
		Cx = centro.X,
		Cz = centro.Z,
		Y = centro.Y,
		Hx = math.max(0, medio.X),
		Hz = math.max(0, medio.Y),
		Semilla = semilla,
		Ciclo = ciclo,
		Desfase = ciclo * r(2),
		Velocidad = P.Velocidad * (0.85 + 0.3 * r(3)),
		Ax = P.DerivaMin + (P.DerivaMax - P.DerivaMin) * r(4),
		Az = P.DerivaMin + (P.DerivaMax - P.DerivaMin) * r(5),
		Px = DOS_PI * r(6),
		Pz = DOS_PI * r(7),
	}
	if desde and inicio then
		-- el primer ciclo empieza justo cuando apareció (ahí el reloj del ciclo vale 0)
		local u = inicio - EPOCA
		local k0 = floor(u / ciclo) + 1
		d.Desfase = k0 * ciclo - u
		d.K0 = k0
		-- puede estar fuera del área de paseo (cerca del portón): el servidor ya lo dejó dentro de la
		-- cerca, y de ahí camina hacia adentro en línea recta (el corral es un rectángulo)
		d.X0 = desde.X
		d.Z0 = desde.Z
	end
	return d
end

-- Punto de descanso del ciclo k.
local function punto(d: Datos, k: number): (number, number)
	if k == d.K0 then
		return d.X0 :: number, d.Z0 :: number
	end
	local jx = 2 * azar(d.Semilla, k, 11) - 1
	local jz = 2 * azar(d.Semilla, k, 12) - 1
	local w = P.Deriva
	return d.Cx + d.Hx * (w * sin(d.Ax * k + d.Px) + (1 - w) * jx), d.Cz + d.Hz * (w * sin(d.Az * k + d.Pz) + (1 - w) * jz)
end
Paseo._Punto = punto -- para las pruebas

-- Ángulo de giro (en Y) para mirar hacia (dx, dz). Los modelos miran hacia -Z.
local function angulo(dx: number, dz: number): number
	return atan2(-dx, -dz)
end

-- Qué hace mientras está quieto en el ciclo k (dormir solo si el descanso es largo).
local function quieto(d: Datos, k: number, dura: number): string
	if k == d.K0 then
		return "feliz" -- ¡llegó a su corral!
	end
	local r = azar(d.Semilla, k, 14)
	if r < 0.36 then
		return "comer"
	elseif r < 0.68 then
		return "reposo"
	elseif r < 0.84 then
		return "feliz"
	end
	return dura >= P.DormirDesde and "dormir" or "reposo"
end

-- Pose del animal en el instante t (reloj del servidor):
-- x, z, ángulo en Y, animación ("caminar", "comer", "reposo", "feliz" o "dormir") y su velocidad.
function Paseo.Pose(d: Datos, t: number): (number, number, number, string, number)
	local C = d.Ciclo
	local u = t - EPOCA + d.Desfase
	local k = floor(u / C)
	local f = u - k * C
	local k0 = d.K0
	if k0 and k < k0 then
		k, f = k0, 0 -- todavía no "llega" (el reloj de este cliente va un pelito atrás)
	end
	local xa, za = punto(d, k)
	local xb, zb = punto(d, k + 1)
	local dx, dz = xb - xa, zb - za
	local dist = sqrt(dx * dx + dz * dz)

	-- hacia dónde mira mientras descansa: hacia donde venía caminando
	local antes: number
	if k == k0 then
		antes = dist > 0.05 and angulo(dx, dz) or 0 -- recién llegado: mira hacia donde irá
	else
		local xp, zp = punto(d, k - 1)
		local ex, ez = xa - xp, za - zp
		if ex * ex + ez * ez > 0.0025 then
			antes = angulo(ex, ez)
		else
			antes = DOS_PI * azar(d.Semilla, k, 13)
		end
	end
	if dist <= 0.05 then
		return xa, za, antes, quieto(d, k, C), 0
	end

	-- gira en su lugar (más tiempo si el giro es grande) y después camina
	local ang = angulo(dx, dz)
	local giro = (ang - antes + math.pi) % DOS_PI - math.pi
	local tGiro = P.GiroMin + P.GiroPorRadian * abs(giro)
	local vel = d.Velocidad
	local tCamino = dist / vel
	local maximo = math.max(C - P.QuietoMin - tGiro, 0.5)
	if tCamino > maximo then
		tCamino = maximo -- si el punto está lejos, trota más rápido
		vel = dist / tCamino
	end
	local empieza = C - tCamino - tGiro
	if f < empieza then
		return xa, za, antes, quieto(d, k, empieza), 0
	end
	local animVel = math.clamp(vel / 4, 0.6, 1.6)
	local g = f - empieza
	if g < tGiro then
		local s = g / tGiro
		s = s * s * (3 - 2 * s)
		return xa, za, antes + giro * s, "caminar", animVel
	end
	-- camina con rampa: acelera al salir y frena al llegar
	local w = g - tGiro
	local a = math.min(P.Rampa, tCamino / 3)
	local vmax = dist / (tCamino - a)
	local s: number
	if w < a then
		s = vmax * w * w / (2 * a)
	elseif w > tCamino - a then
		local resta = math.max(tCamino - w, 0)
		s = dist - vmax * resta * resta / (2 * a)
	else
		s = vmax * (w - a / 2)
	end
	local q = math.clamp(s / dist, 0, 1)
	return xa + dx * q, za + dz * q, ang, "caminar", animVel
end

-- CFrame de la base (los pies) del animal en el instante t.
function Paseo.CFrame(d: Datos, t: number): CFrame
	local x, z, ang = Paseo.Pose(d, t)
	return CFrame.new(x, d.Y, z) * CFrame.Angles(0, ang, 0)
end

return Paseo
