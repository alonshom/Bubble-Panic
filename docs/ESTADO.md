# Estado del proyecto

Marca con [x] lo terminado. El Claude que termine algo lo actualiza aquí y hace commit.

Etapa actual: **3 (arte estilo STUD)**

## Etapa 0 — Preparación
- [x] Repositorio en GitHub (alonshom/Bubble-Panic)
- [x] Estructura Rojo (default.project.json, src/shared, src/server, src/client)
- [x] Config.lua con secciones
- [x] CLAUDE.md, docs/MEMORIA.md, docs/PLAN.md, skill `etapa`
- [x] Generador de modelos en tools/modelos + referencias en arte/referencias
- [x] Lugar creado en Studio y guardado en Roblox como "Bubble Panic"
- [x] Rojo conectado y probado (Output muestra "[Bubble Panic] Servidor listo")
- [x] Enable Studio Access to API Services
- [ ] (Opcional) Grupo de Roblox como dueño

## Etapas siguientes
- [x] 1 Prototipo gris (v0.1.0, probado en Studio)
  - [x] Mapa de prueba: 6 corrales + plaza + sendero con 3 zonas (Pradera, Bosque, Desierto)
  - [x] Dos barras de pulmón (tocar rápido, bajan solas, promedio al final) en PC (A/D) y celular
  - [x] Burbuja en arco, ¡POP!, susto del animal más cercano y carrera hacia el jugador
  - [x] Tarjeta "1 en X", animal en brazos, colocarlo en el corral (aviso solo en tu corral)
  - [x] $/s en el corral, botón RECOGER, tienda de 3 jabones
  - [x] Probado en Studio (1 jugador). 4 arreglos aplicados en v0.2.0 (arco, carrera, dirección, tarjeta)
  - [ ] Probado con 2 jugadores (el usuario lo saltó; se probará más adelante)
- [x] 2 Datos y guardado (v0.2.0, probado en Studio)
  - [x] Datos.lua: UpdateAsync, bloqueo de sesión, reintentos, versión + migraciones, autoguardado, BindToClose
  - [x] Nombre del DataStore en Config.DataStore; en Studio SIEMPRE la copia _PRUEBA
  - [x] Se guarda: dinero, pulmones, jabones, mochila, corral (con su espacio), pendiente, atrapados
  - [x] Animal en brazos al salir o si el servidor se cae → mochila
  - [x] PruebaDatos.lua: prueba de duplicación (servidores A y B simulados)
  - [x] Probado en Studio: salir/entrar conserva todo + PruebaDatos 15 PASS / 0 FAIL
- [ ] 3 Arte estilo STUD (v0.3.0 en curso)
  - [x] 13 animales generados en tools/modelos (10 de la Pradera + Pingüino, Pez Globo, Medusa): .glb + rig.json en arte/animales
  - [x] Estilo provisional: studs grandes, "tablas" apiladas, tamaño por animal, cara plana con ojos/boca de bloques (el usuario quiere mejorarlo más adelante)
  - [x] Rigs.lua (generado con tools/modelos/rigs_luau.py) + ModeloAnimal.lua (arma el animal: mallas importadas o bloques de respaldo, Motor6D por pieza)
  - [x] Animador.lua (cliente): reposo, caminar, correr, susto, feliz, comer, dormir, brazos, ciclo de corral + caras por animación (parpadeo, masticar)
  - [x] Pradera con los 10 animales del plan (Config.Animales y pesos de la zona)
  - [ ] Importar los 13 .glb en Studio (ServerStorage.ModelosAnimales) y probar
  - [ ] Mapa con piezas de arte: corral bonito, plaza con tiendas, sendero, burbuja bonita, Recámara 3D
  - [ ] Prueba en celular
- [ ] 4 La burbuja completa
- [ ] 5 El corral
- [ ] 6 Recámara de Globo
- [ ] 7 Progresión completa
- [ ] 8 Todos los animales
- [ ] 9 UI completa y jugo
- [ ] 10 Monetización
- [ ] 11 Retención y social
- [ ] 12 Tutorial, analítica, rendimiento y pruebas
- [ ] 13 Lanzamiento y marketing
- [ ] 14 Después del lanzamiento

## Registro (lo más nuevo arriba)
- v0.3.0 (parte 1): animales con rig y animaciones en el juego. Sin importar los .glb se ven hechos de bloques (respaldo). La Pradera vuelve a 10 animales (los del plan, con arte). Falta probar en Studio.
- v0.2.1: cámara mira al campo al aparecer, 24 animales en la Pradera (antes 10), el aviso va debajo de la tarjeta "1 en X". Falta comprobar en Studio (rápido) y la carrera de 2 s desde el Desierto (necesita la ayuda de prueba).
- Etapa 2 probada en Studio: PruebaDatos 15 PASS / 0 FAIL; dinero, pendiente, pulmones, corral y mochila se conservan; el animal en brazos pasa a la mochila. Capturas en v2.
- Etapa 2 (v0.2.0): guardado robusto + prueba de duplicación, y 4 arreglos de la prueba de la Etapa 1. Falta probar en Studio.
- Etapa 1 probada en Studio (1 jugador): todo OK salvo arco muy alto, carrera lenta desde el Desierto, burbuja de costado al mirar al corral y tarjeta que se va muy rápido. Capturas en v1.
- Etapa 1 (v0.1.0): prototipo gris programado por el Claude de la nube. Sin guardado (Etapa 2).
- Etapa 0 verificada en Studio (placeId 78459066780203): un solo plugin Rojo 7.7.1 (se quitó la copia de la Tienda), scripts iguales a GitHub, Play OK. Capturas en Downloads\bubble-panic-pruebas\v0.
- Etapa 0: estructura del repo creada por el Claude de la nube.
