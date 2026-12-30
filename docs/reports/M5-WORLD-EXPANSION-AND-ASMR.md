# Informe Técnico — World Expansion, Visual Cohesion & ASMR Polish (`v0.7.0-m5`)

**Fecha:** 2026-12-29  
**Rama:** `feat/m5-visual-travel-experience` (Draft PR #6, base `main`, sin merge automático)  
**Versión Android:** `0.7.0-m5` (`versionCode=13`, `com.hikarilucy.cozysand`, 100 % offline)  
**Motor:** Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático)  
**Consumo de créditos PixelLab en esta iteración:** **0 llamadas / 0 créditos** (respetando la restricción vigente).

---

## 1. Fase A — Correcciones Visuales Críticas y Cohesión Artística

### A.1 Causa Raíz y Solución Estructural de Superposición sobre Modales
- **Causa raíz real auditada:** En `PixelPlayfieldView`, los nodos de utilería y vehículos asignaban `z_index` de `20..250` (`20 + int((wp.y + 15) * 5)` y `10 + int((v.position.y + 15) * 10)`). En Godot 4, `CanvasItem.z_index` es global dentro de un mismo `CanvasLayer`, por lo que todos esos `Sprite2D` se dibujaban **por encima** de Ajustes, Pausa, Victoria, Derrota, Mapa y Diario (`z_index = 0..25`).
- **Solución estructural (sin parches arbitrarios de Z-index):**
  1. **Aislamiento Y-Sort en `PixelPlayfieldView`:** Activado `y_sort_enabled = true` en `_props_root` y `_vehicles_root` manteniendo **`z_index = 0`** en absolutamente todos los nodos internos (auditado automáticamente vía `get_max_internal_z_index() == 0`).
  2. **Jerarquía estricta de `CanvasLayer` en `GameLevel` y `MainMenu`:**
     - **Capa 0:** Fondo unificado + cuadro de arena + escenario (`PixelPlayfieldView` / `SubViewportContainer`) + HUD.
     - **Capa 10 (`BoardFXLayer`):** Chorros de arena, estelas de dash y polvo (`_stream_overlay`), estrictamente debajo de cualquier modal.
     - **Capa 20 (`ModalLayer`):** Fondo atenuado bloqueante + Pausa, Ajustes, Victoria, Derrota y Confirmaciones.
     - **Capa 30 (`NavigationLayer`):** Mapa del Viaje (`TravelMapOverlay`) y Diario (`TravelDiaryView`).
     - **Capa 40 (`CeremonyLayer`):** Revelación de postales en gran formato (`PostcardRevealModal`).
     - **Capa 120:** Cortina de transición entre escenas (`AppConfig.transition_to_scene`).
  3. **Bloqueo total de entrada del tablero:** `GameLevel._on_playfield_input()` valida `is_any_modal_active()` y `CozyTouchScroll` verifica capas `CanvasLayer` superiores antes de procesar gestos táctiles.
- **Evidencia visual:** [m5_v070_modal_settings_clean.png](../evidence/m5_v070_modal_settings_clean.png) · [m5_v070_modal_victory_clean.png](../evidence/m5_v070_modal_victory_clean.png).

### A.2 Ajuste Fino de Velocidad Dash (-12,5 %)
Parámetros centralizados en [game_feel_config.gd](../../scripts/core/game_feel_config.gd):

| Parámetro | Anterior (`v0.6.5-m5`) | Ajustado (`v0.7.0-m5`) | Variación |
| :--- | :---: | :---: | :---: |
| `DASH_VELOCITY_TUNING_FACTOR` | `1.000` | **`0.875`** | **-12,5 %** |
| `DASH_SPEED_MULTIPLIER` | `4.50×` | **`3.94×`** | -12,4 % |
| `DASH_MIN_SPEED` | `46.0 u/s` | **`40.25 u/s`** | -12,5 % |
| `DASH_MAX_SPEED` | `84.0 u/s` | **`73.5 u/s`** | -12,5 % |
| `DASH_TARGET_MIN_SEC` / `MAX_SEC` | `250–400 ms` | **`280–450 ms`** | +12,5 % suavidad |
| `DASH_LAUNCH_SPEED` | `24.0 u/s` | **`21.5 u/s`** | Respuesta inmediata intacta |

### A.3 Unificación Artística en Pixel Art Premium (5 Destinos)
- Nuevo módulo [pixel_biome_atlas.gd](../../scripts/pixelart/pixel_biome_atlas.gd) que genera y cachea **una única vez** (0,0 ms por fotograma):
  - Vistas superiores en pixel art de 16 bits (`180×144` con dithering Bayer 2×2 y filtrado `NEAREST`) detrás del cuadro de arena para los 5 destinos: **Playa** (mar turquesa, islas, baranda costera), **Bosque** (cielo estrellado, luna creciente, pinos y faroles), **Sakura** (torii bermellón, pagoda, cerezos y estanque koi), **Pueblo de los Dulces** (pastelerías pastel con toldos rayados) y **Alpes Nevados** (aurora boreal, picos nevados y cabaña iluminada).
  - Paletas coherentes para el marco de madera/laca/chalet del cuadro de arena y el borde del escenario inferior.
- **Evidencia de los 5 destinos:**
  - [m5_v070_dest1_beach.png](../evidence/m5_v070_dest1_beach.png) · [m5_v070_dest2_forest.png](../evidence/m5_v070_dest2_forest.png) · [m5_v070_dest3_sakura.png](../evidence/m5_v070_dest3_sakura.png) · [m5_v070_dest4_candy.png](../evidence/m5_v070_dest4_candy.png) · [m5_v070_dest5_alps.png](../evidence/m5_v070_dest5_alps.png).

---

## 2. Fases B, C, D y E — Expansión a 50 Niveles, 5 Destinos y 10 Postales de Camila

- **30 nuevos dibujos de arena originales** en [sand_artwork_expansion.gd](../../scripts/sand/sand_artwork_expansion.gd) y **30 niveles Schema v2 verificados** en `resources/levels/level_21_*.json`..`level_50_*.json` con curva de dificultad progresiva y niveles de respiro (*Relajante*, *Estratégico*, *Difícil*): ver catálogo completo en [LEVEL-CATALOG-50.md](../LEVEL-CATALOG-50.md).
- **Procedencia de recursos (0 créditos PixelLab):**
  - Vehículos direccionales (24 PNG) y Camila RPG (idle/walk/celebrate): reutilizados intactos de los recursos aprobados en `assets/pixelart/`.
  - Tilesets Wang y utilería de **Jardín de Sakura**, **Pueblo de los Dulces** y **Alpes Nevados**: remapeo determinista de paleta sobre los tilesets Wang y props propios de Cozy Sand + sprites pixel art originales (`sakura_koi`, `alps_snowman`) en [pixel_biome_atlas.gd](../../scripts/pixelart/pixel_biome_atlas.gd).
  - **Tareas artísticas opcionales futuras cuando vuelvan créditos PixelLab:** generar props exclusivos de torii/pagoda 3D-isométrica, fachada de pastelería y cabaña alpina dedicada para sustituir variantes de paleta si se desea mayor detalle.
- **Mapa de Viaje ampliado a 5 regiones (1–50) + Horizontes (51–100):** [travel_map_overlay.gd](../../scripts/ui/travel_map_overlay.gd) con banner acogedor de bienvenida al cruzar de destino, terreno Wang por bioma y desplazamiento táctil con inercia. Capturas: [m5_v070_map_sakura.png](../evidence/m5_v070_map_sakura.png) · [m5_v070_map_candy.png](../evidence/m5_v070_map_candy.png) · [m5_v070_map_alps.png](../evidence/m5_v070_map_alps.png).
- **6 nuevas postales ilustradas de Camila en alta resolución** (`postcard_05_sakura_walk.jpg`..`postcard_10_alps_aurora.jpg`, 10/10 activas en [destination_catalog.gd](../../scripts/levels/destination_catalog.gd)), verificadas visualmente en el Diario: [m5_v070_diary_expansion_postcards.png](../evidence/m5_v070_diary_expansion_postcards.png).
- **Compatibilidad total de guardado:** las partidas existentes con 20/20 niveles completados desbloquean automáticamente el **Nivel 21 y Jardín de Sakura** conservando todo su progreso, postales y preferencias.

---

## 3. Fases F y G — Avances ASMR M6 y Rendimiento Medido

- **Audio granular ASMR y ambiente por destino ([sound_fx.gd](../../scripts/core/sound_fx.gd)):**
  - Flujo granular suavizado con 3 variantes band-shaped en ventana de Hann (115–125 ms) alternadas en 2 voces con compresión logarítmica para evitar saturación con múltiples vehículos, más chime sutil de combo y destello del último grano.
  - 5 paisajes sonoros procedurales sin bucles abruptos (oleaje de Playa, noche de Bosque, brisa y campanilla de Sakura, calidez de Pueblo de los Dulces y viento/hogar de Alpes), regulables/silenciables en vivo desde Ajustes y protegidos por `AudioState` (cero fugas de audio).
- **Mediciones reproducibles en escritorio Windows 11 (AMD Radeon RX Vega 10, OpenGL 3.3 `gl_compatibility`, `720×1280`, Nivel 25 con 3 vehículos recolectando simultáneamente):**
  - **Renderizado en vivo (`tools/capture_and_bench_v070.gd`, 90 frames):**
    - **Alta (`2×2`, 31.492 granos):** `avg = 33,02 ms` · `P95 = 70,42 ms` · `sim = 11,15 ms` · `GPU sync = 0,09 ms` (`~30,3 FPS` con compositor DWM).
    - **Ultra (`3×3`, 70.857 granos):** `avg = 45,61 ms` · `P95 = 85,52 ms` · `sim = 25,20 ms` · `GPU sync = 0,11 ms` (`~21,9 FPS`).
  - **Grabación Movie Maker (`m5_v070_world_expansion_demo.avi`, 351 frames @ 24 FPS, Alta `2×2`):** CPU promedio **`6,75 ms/frame`** · GPU promedio **`14,48 ms/frame`**.
  - **Nota de honestidad técnica:** No se extrapolan estos valores a Android; la validación física Android de `v0.7.0-m5` queda pendiente (`adb devices -l` sin dispositivo conectado).
