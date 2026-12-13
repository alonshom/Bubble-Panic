---
name: etapa
description: Trabaja una etapa del plan de Bubble Panic. Úsala cuando el usuario escriba "etapa N", "/etapa N", "sigue", "continúa" o "siguiente etapa".
---

# Trabajar una etapa de Bubble Panic

El argumento es el número de etapa (ej. "1"). Si dice "sigue"/"continúa", usa la etapa actual de
docs/ESTADO.md. Si la etapa es grande, divídela en partes (1.1, 1.2…) y haz UNA parte por sesión.

## 1. Preparar (gasta poco contexto)
1. `git pull` (otro Claude puede haber subido cambios).
2. Lee docs/ESTADO.md y docs/MEMORIA.md.
3. De docs/PLAN.md lee SOLO la sección "## ETAPA N" y las secciones 1.x que esa etapa necesite
   (búscalas con grep; no leas el archivo entero).
4. Si hay una pregunta pendiente en MEMORIA.md que afecte a esta etapa, pregúntala primero.
5. Dile al usuario en 3–6 líneas qué vas a hacer.

## 2. Hacer
- Código en src/ siguiendo CLAUDE.md. Números nuevos → Config.lua.
- Si `rojo serve` no está corriendo en la carpeta del repo, inícialo en una ventana aparte
  (cierra antes cualquier rojo viejo: `Get-Process rojo -ErrorAction SilentlyContinue | Stop-Process`).
  Si el plugin no está conectado, pide al usuario: Plugins > Rojo > Connect (Okay).
- Modelos 3D: usa tools/modelos (requiere Python 3 con Pillow y numpy; si faltan, pide permiso
  para `pip install pillow numpy`). Importar a Roblox lo hace el usuario: Studio > Importador 3D >
  archivo .glb; pídele el ID de malla y ponlo en Config.

## 3. Probar
- Con el Studio MCP: verifica que los scripts en Studio sean iguales al disco, haz Play, lee el
  Output y prueba lo de la etapa. Prueba en modo celular cuando haya UI (Device Emulator).
- Capturas de la ventana real de Studio, maximizada, en
  C:\Users\aloon\Downloads\bubble-panic-pruebas\etapaN\
- Si usaste ayudas de prueba, dilo y apágalas.
- No insertes modelos gratuitos. No publiques el juego.

## 4. Cerrar
1. Marca en docs/ESTADO.md las casillas terminadas, cambia "Etapa actual" y añade una línea al Registro.
2. Si se decidió algo nuevo con el usuario, agrégalo a docs/MEMORIA.md.
3. `git add -A`, `git commit -m "Etapa N: <resumen>"`, `git push`.
4. Responde al usuario en español sencillo:
   - qué quedó hecho (con capturas),
   - cómo probarlo él mismo, con clics,
   - qué falta o qué decidir.
5. Recuérdale: escribir `/clear` y luego `etapa <siguiente>` para ahorrar créditos.
