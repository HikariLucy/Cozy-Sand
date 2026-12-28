# Cozy Sand — Diseño de Física Granular

> **Estado:** Motor granular de producción **M1** implementado (`scripts/sand/sand_simulation.gd`, `scripts/sand/sand_renderer.gd`, `scripts/sand/sand_render.gdshader`, `scripts/sand/sand_collector.gd`). Integración con vehículos y estación de 5 espacios planificada para **M3**.

---

## 1. Principios de diseño de la arena

Uno de los principales problemas del prototipo web anterior fue una arena **excesivamente rápida** que desaparecía de golpe y arruinaba la sensación táctil/ASMR. En Cozy Sand la física granular es:

1. **Progresiva y placentera:** controles independientes de velocidad de simulación (`Lenta` / `Normal` / `Rápida`), cadencia de gravedad (`gravity_rate`) y caudal por recolector (`max_flow_per_tick`).
2. **Intacta antes de la interacción:** las ilustraciones se conservan sin colapsar mientras la partida espera al jugador (`hold_until_extraction`) y reaccionan físicamente en cuanto se activa la extracción.
3. **Estrictamente conservativa (total, por color y por matiz):**
   $$N_{\text{inicial}}(c) = N_{\text{en\_cuadrícula}}(c) + N_{\text{extraídas}}(c) \quad \forall c \in \{1 \dots 254\}$$
4. **Determinista y verificable por paridad:** mediante un PRNG sin estado basado en `(x, y, gravity_tick, rng_seed)`, el modo optimizado con *dirty chunks* produce exactamente los mismos bytes (`cells` y `shades`) que el modo de referencia de barrido completo.
5. **Desacoplada del framerate y del renderizado:** timestep fijo (`1/60 s`) con tope `max_steps_per_frame` y contrato de solo lectura mediante contador monotónico `state_revision`.
6. **Eficiente para móvil:** cero nodos `RigidBody2D` por grano; sin bucle RGBA en CPU.

---

## 2. Representación de datos y optimización M1.1

La simulación opera sobre una cuadrícula compacta de `width × height` celdas:

- `cells: PackedByteArray`: `0` = vacío, `1..254` = ID de color móvil, `255` (`CELL_SOLID`) = borde/obstáculo sólido.
- `shades: PackedByteArray`: variación tonal determinista (`0..255`) que viaja con cada grano al moverse para mantener textura orgánica estable sin parpadeo.
- `color_counts: PackedInt32Array` y `extracted_by_color: PackedInt32Array`: contabilidad incremental O(1) por color.
- **Dirty Chunks (`16×16` celdas, configurable):**
  - Dos buffers binarios (`_chunk_active` / `_chunk_next`) intercambiados sin asignaciones por tick.
  - Los bloques sin movimiento pasan automáticamente a estado dormido (*sleeping*).
  - Al producirse movimiento o extracción cerca de un borde de bloque, se despiertan los bloques vecinos (incluyendo propagación en el mismo tick hacia la fila superior `cy - 1` para preservar orden exacto de barrido fila por fila).
- **Eliminación de copias Copy-on-Write (CoW):** durante el bucle caliente de simulación se mueve temporalmente la referencia de `cells`/`shades` a variables locales manteniendo `refcount = 1`, combinando velocidad de registro local de GDScript con cero copias de memoria.

---

## 3. Renderizado GPU Shader M1.2 (`gl_compatibility`)

`SandRenderer` lee `sim.state_revision` (nunca muta `SandSimulation`) y soporta tres modos:

1. **`GPU_DUAL_R8` (producción M1):** sube directamente `sim.cells` (`Image.FORMAT_R8`) y `sim.shades` (`Image.FORMAT_R8`) a dos `ImageTexture`, evitando por completo cualquier bucle por píxel o intercalado en CPU. `scripts/sand/sand_render.gdshader` (`filter_nearest`, paleta `256×1` RGBA8) resuelve el color exacto y el matiz estable en GPU (compatible con OpenGL 3.3 Core y Android OpenGL ES 3.0).
2. **`GPU_RG8` (evaluación comparativa):** intercala `cells` y `shades` en un buffer `FORMAT_RG8` en CPU antes de subir una textura única.
3. **`CPU_RGBA8` (diagnóstico M0):** expansión LUT en CPU sin shader, conservada para comparación en vivo.

---

## 4. Extracción selectiva por color M1.4 (`SandCollector`)

Cada recolector (`scripts/sand/sand_collector.gd`) define `collector_id`, `color_id`, `max_capacity`, `max_flow_per_tick` y la región física de boquilla (`region_x_start..region_x_end`, `region_y`, `preferred_x`).

**Reglas físicas estrictas:**
- Solo se extraen granos que coinciden exactamente con `color_id` y tocan físicamente la superficie de extracción `region_y`.
- Nunca se atraviesan ni se aspiran capas de otros colores; si el color solicitado no está expuesto en `region_y`, el recolector entra en estado `WAITING_FOR_COLOR`.
- La capacidad restante nunca se excede y el consumo lógico ocurre exactamente una vez por grano; las partículas visuales que vuelan hacia el recolector en el laboratorio son puramente decorativas.
- La superficie inferior plana de ancho completo evita esquinas muertas donde queden granos atrapados permanentemente sin recurrir a teletransporte.
