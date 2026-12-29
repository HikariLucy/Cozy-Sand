# Cozy Sand — Manual del Editor Visual Interno de Niveles (M4.4)

**Escena:** [`scenes/tools/level_editor.tscn`](../scenes/tools/level_editor.tscn)  
**Script:** [`scripts/tools/level_editor.gd`](../scripts/tools/level_editor.gd)  
**Acceso en la app:** *Menú Principal → Ajustes (⚙) → Opciones de desarrollo → M4 — Editor Visual de Niveles & Solver*  
*(Estrictamente separado de la experiencia normal de la jugadora).*

---

## 1. Zonas de la interfaz

1. **Barra superior (Archivo):**
   - `← Menú`: vuelve al menú principal.
   - `Duplicar`: clona el nivel en memoria con un nuevo `level_id` (`*_copy`) para iterar sin sobrescribir.
   - `Guardar`: guarda el nivel en `user://custom_levels/<level_id>.json` (Formato Schema v2).
   - `Exportar`: abre el diálogo de archivo para exportar el JSON v2 a cualquier ruta local (p. ej. `resources/levels/`).
2. **Selector de nivel, ilustración, PNG y generador:**
   - Selector de nivel de campaña (`N01`–`N20`).
   - Selector de ilustración procedural (Playa, Bosque y M1).
   - `Importar PNG`: abre un diálogo de archivo, redimensiona la imagen a la grilla de simulación (`96×96` con borde sólido de 2 celdas) y cuantiza perceptualmente cada píxel opaco a la paleta calibrada de 6 colores (`LevelSchema.quantize_image_to_sand()`), almacenando el resultado en `artwork_rle`.
   - `Generar`: invoca `LevelGenerator.generate_verified_level()` para producir un candidato constructivo validado y resuelto automáticamente sobre la ilustración actual.
3. **Previsualización granular y auditoría de capacidades:**
   - Muestra la ilustración granular real renderizada con `SandRenderer`.
   - Indicador en vivo de `LevelValidator` (`✓ VÁLIDO` o lista de errores exactos).
   - Conteo exacto `Capacidad / Granos` por color (`✓` o `≠`) y botón `Auto-Calibrar Capacidades`.
4. **Lienzo interactivo de estacionamiento (`_EditorLotCanvas`):**
   - Dibuja la carretera de llegada (`ROAD_Z`), las 5 bahías de estación (`STATION_Z`), cada vehículo con su OBB orientado real, color calibrado y flecha direccional.
   - Flechas rojas discontinuas de dependencias (`Bloqueos: ON/OFF`): conectan cada vehículo bloqueado con su bloqueador directo según `VehicleBlocker.check_path()`.
   - **Interacción:** clic para seleccionar; arrastrar para mover libremente; en modo `+ Añadir`, clic en el estacionamiento crea un nuevo vehículo.
5. **Barra de edición de vehículos:**
   - `+ Añadir` / `Eliminar` / `Rotar 45°` (cicla las 8 orientaciones: `N, NE, E, SE, S, SW, W, NW`) / `Clase` (`Auto / Minibús / Bus`) / `Color` (`1..6`).
   - Ajuste fino de posición (`← X`, `X →`, `↑ Z`, `Z ↓` en pasos de `0.25`) y capacidad (`Cap -50`, `Cap +50`).
6. **Barra de inteligencia (Solver, Reproducción y Dificultad):**
   - `Resolver (Solver)`: ejecuta `PuzzleSolver.solve_level()` y muestra estado (`SOLVED / UNSOLVABLE / UNKNOWN`), nodos expandidos, milisegundos y resultado de verificación real (`col=0, stall=0`).
   - `Paso ►` / `▶ Auto` / `↺ Reset`: reproduce la solución paso a paso sobre un `PuzzleSession` real mostrando la arena caer y los vehículos moverse.
   - `Dificultad`: ejecuta `DifficultyAnalyzer.analyze_level()` y muestra la categoría (`Relajante / Estratégico / Difícil / Experto`), puntaje `0–100`, profundidad de dependencias, presión de bahías y tasa de victoria aleatoria vs solver.

---

## 2. Flujo recomendado para diseñar un nuevo nivel de campaña

1. Selecciona una ilustración procedural o pulsa `Importar PNG` con arte original.
2. Usa `Generar` como punto de partida o coloca manualmente autos, minibuses y buses con `+ Añadir`, `Clase`, `Color` y `Rotar 45°`.
3. Activa `Bloqueos: ON` para diseñar cadenas estratégicas de dependencias (idealmente profundidad `≥ 2` y orientaciones diagonales en niveles intermedios/avanzados).
4. Pulsa `Auto-Calibrar Capacidades` y verifica que la barra muestre `✓ VÁLIDO`.
5. Pulsa `Resolver (Solver)` para comprobar que el nivel es `SOLVED` con `0` colisiones y `0` bloqueos técnicos.
6. Pulsa `Dificultad` y confirma que la tasa aleatoria sea baja en niveles de desafío.
7. Pulsa `Exportar` para guardar el archivo `resources/levels/<level_id>.json` (Schema v2).
