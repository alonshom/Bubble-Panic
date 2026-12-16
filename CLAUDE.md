# Bubble Panic

Juego de Roblox: soplas burbujas con DOS barras de pulmón (tocar rápido, bajan solas, promedio
al final = fuerza), la burbuja vuela SUBIENDO DE COLOR (blanco→verde→azul→morado→dorado→arcoíris =
rareza), hace ¡POP! y el animal de ese color aparece en tus brazos (desde v0.8.0; ya no se asusta), lo
llevas a tu corral (ahí pasea libre) y genera dinero. Los Pulmones se farmean con el tiempo en la
Calabaza de Entrenamiento (en el código "Recamara"): una calabaza al lado de tu corral que el avatar abraza y
sopla por la boquilla; se mejora con monedas (Barro, Plata, Oro, Diamante con alas...).

## Dónde está todo (lee SOLO lo que necesites, para ahorrar)
- docs/ESTADO.md  → en qué etapa vamos y qué falta. LEER SIEMPRE PRIMERO.
- docs/MEMORIA.md → decisiones tomadas con el usuario, preferencias, preguntas pendientes.
- docs/INVESTIGACION.md → los 4 juegos de referencia y qué tomamos de cada uno.
- docs/PLAN.md    → diseño completo y las 14 etapas (texto). Lee solo la sección que toque
                    (busca con grep "## ETAPA N" o la sección 1.x que la etapa mencione).
- docs/Bubble_Panic_Guia_Maestra.pdf/.docx → lo mismo para el usuario. No lo leas: usa PLAN.md.
- arte/referencias/ → piloto aprobado del estilo (Dragoncito, Huevo): .glb, texturas, fotos, GIFs.
- tools/modelos/  → generador de modelos 3D en Python (voxlib.py, construir.py).

## Cuando el usuario escriba "etapa N" (o /etapa N)
Usa la skill `etapa` (.claude/skills/etapa/SKILL.md). Trabaja SOLO esa etapa.

## Reglas
- Rojo: src/shared → ReplicatedStorage.Shared, src/server → ServerScriptService.Server,
  src/client → StarterPlayer.StarterPlayerScripts.Client. Luau por módulos.
- Todos los números en src/shared/Config.lua.
- Arte: solo tools/modelos (estilo bloques biselados, animales NO cúbicos). Nunca modelos
  gratuitos de la Toolbox.
- Servidor autoritativo: dinero, suerte, distancia, compras. Validar todos los RemoteEvents.
- DataStore: UpdateAsync + bloqueo de sesión + reintentos + versión. En Studio: Config.DataStore.Prueba.
- Robux: ProcessReceipt idempotente. Aleatorio pagado con probabilidades visibles + PolicyService.
- Nombres y arte originales (solo nos inspiramos en TIPOS de mecánicas). Público infantil, nada violento.
- Celular primero (botones grandes, 60 FPS en gama media).
- Ayudas de prueba (dinero gratis, suerte alta): avisar y apagar al terminar.
- No publicar el juego ni cambiar su configuración pública sin preguntar.
- Explicar al usuario en español sencillo, con clics.
- Hay otro Claude (en la nube) que a veces también sube cambios: SIEMPRE `git pull` antes de empezar.
