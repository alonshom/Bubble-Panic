# Bubble Panic

Juego de Roblox: soplas burbujas con DOS barras de pulmón (tocar rápido, bajan solas, promedio
al final = fuerza), la burbuja vuela y hace ¡POP!, asusta a un animal que corre hacia ti, lo
llevas a tu corral y genera dinero. Los Pulmones se farmean con el tiempo en la Recámara de
Globo (se mejora con monedas). Diseño completo: docs/Bubble_Panic_Guia_Maestra.pdf
(fuente editable en docs/fuente/contenido.js).

## Reglas
- Rojo: src/shared → ReplicatedStorage.Shared, src/server → ServerScriptService.Server,
  src/client → StarterPlayer.StarterPlayerScripts.Client. Luau por módulos.
- Todos los números en src/shared/Config.lua.
- Arte: solo tools/modelos (estilo bloques biselados, animales NO cúbicos). Nunca modelos
  gratuitos de la Toolbox.
- Servidor autoritativo: dinero, suerte, distancia, compras. Validar todos los RemoteEvents.
- DataStore: UpdateAsync + bloqueo de sesión + reintentos + versión. En Studio: Config.DataStore.Prueba.
- Robux: ProcessReceipt idempotente. Aleatorio pagado con probabilidades visibles + PolicyService.
- Nombres y arte originales. Público infantil, nada violento.
- Celular primero.
- Cada versión: zip, commit y prompt para el Claude local con pasos de prueba.
- Ayudas de prueba: avisar y apagar al terminar.
- Explicar al usuario en español sencillo, con clics.
