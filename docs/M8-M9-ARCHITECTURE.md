# Cozy Sand — Arquitectura Técnica de Preparación para M8 y M9

Este documento define los puntos de integración desacoplados, contratos de eventos y extensiones retrocompatibles de `SaveManager` que permiten construir **M8 (Logros, Estadísticas, Cosméticos Gratuitos y Colecciones de Recuerdos)** y **M9 (Garage Challenge)** sin acoplar ninguna de estas capas al núcleo determinista (`SandSimulation`, `VehicleBlocker`, `PuzzleSession`) ni romper las partidas guardadas existentes de 20, 50 o 100 niveles.

---

## 1. Principio Rector de Desacoplamiento

```mermaid
flowchart TD
    Core["Núcleo Determinista Puro\n(SandSimulation, VehicleBlocker, PuzzleSession)"]
    Events["Bus de Eventos de Sesión\n(last_events / señales en GameLevel)"]
    Save["SaveManager (JSON Offline Atómico)\nversion: 2 -> futuro version: 3"]
    M8["M8: Progresión & Cosméticos Gratuitos\n(AchievementTracker, StatsRecorder, CosmeticCatalog)"]
    M9["M9: Garage Challenge Independiente\n(GaragePuzzleSession, GarageBoardView)"]
    UI["Presentación Visual\n(PixelPlayfieldView, StylizedVehicle3D, TravelDiaryView)"]

    Core -->|"solo eventos de lectura\n(vehicle_full, victory, defeat, grains)"| Events
    Events --> M8
    M8 <-->|"bloque 'm8_progression' aislado"| Save
    M8 -->|"skin_id / frame_id solo lectura"| UI
    M9 <-->|"bloque 'garage_challenge' ya reservado"| Save
    Core -. "CERO dependencia inversa" .- M8
    Core -. "CERO dependencia mutua" .- M9
```

**Reglas inquebrantables:**
1. `SandSimulation` y `PuzzleSession` **nunca** importan ni consultan logros, cosméticos ni `GarageChallenge`.
2. Todo cosmético (pieles de vehículos, marcos del cuadro de arena, insignias de viaje) es **100 % gratuito y desbloqueable únicamente jugando offline** (cero monedas pagas, cero microtransacciones, cero anuncios).
3. Todo cosmético es **estrictamente visual** y **jamás** altera las dimensiones OBB de colisión (`VehicleSpec.get_dimensions()`), la paleta funcional de color (`SandColorPalette`), las capacidades ni la dificultad de los puzzles.

---

## 2. Contrato de Eventos Existente para M8 (Sin Modificar Física)

`PuzzleSession` ya emite eventos estructurados y deterministas en `session.consume_events()` que `GameLevel._process_session_events()` procesa en el hilo de presentación:

| Evento actual en `PuzzleSession` | Payload relevante | Uso directo en M8 (`StatsRecorder` / `AchievementTracker`) |
|---|---|---|
| `vehicle_tapped` | `vehicle_id`, `color_id`, `type` | Contador de movimientos totales y rachas limpias sin toques bloqueados |
| `vehicle_blocked` | `vehicle_id`, `blocker_id` | Detección de partida "sin errores de bloqueo" |
| `vehicle_arrived` | `vehicle_id`, `slot` | Medición de ocupación máxima de bahías por partida |
| `vehicle_full` | `vehicle_id`, `color_id`, `collected` | Total histórico de vehículos llenados y combos consecutivos |
| `victory` | `level_number`, `initial_total_particles`, `moves` | Total de granos recolectados, victorias sin derrota previa, racha diaria offline |
| `defeat` | `level_number`, `reason` | Registro estadístico no punitivo (persistencia y superación tras reintento) |

### Punto de enganche recomendado (M8)
Crear un observador liviano `scripts/progression/progression_observer.gd` (`RefCounted`) instanciado en `GameLevel` y `MainMenu`:
- Método `on_session_event(ev: Dictionary, session: PuzzleSession, save: SaveManager) -> Array[String]` (retorna IDs de logros recién desbloqueados para mostrar un toast discreto en `CeremonyLayer`).
- Método `on_level_victory(level_num: int, grains: int, peak_bays: int, blocked_taps: int, save: SaveManager) -> Dictionary`.

---

## 3. Extensión Retrocompatible del Esquema de `SaveManager` (v2 → v3)

Actualmente `SaveManager` (`FORMAT_VERSION = 2`) ya incluye los bloques `arcade`, `stats`, `settings` y `garage_challenge`, con escritura atómica (`.tmp` → `rename`), respaldo rodante (`.bak`) y respaldo manual offline (`export_backup_to_file` / `import_backup_from_file`).

Al activar **M8**, la migración `v2 → v3` será **100 % aditiva y no destructiva**:
- Todos los campos v2 se conservan intactos.
- Los logros retroactivos (p. ej., "Completar Destino 1", "Desbloquear 10 postales", "Completar los 100 niveles") se evalúan idempotentemente al cargar una partida v2 mediante `AchievementCatalog.backfill_from_save(save_manager)`.

```json
{
  "version": 3,
  "arcade": { "...": "sin cambios, 100% compatible con v2" },
  "stats": {
    "total_victories": 100,
    "total_defeats": 12,
    "total_grains_collected": 2845000,
    "total_vehicles_dispatched": 1680,
    "perfect_clears_no_blocked_tap": 24,
    "best_combo_chain": 9,
    "favorite_destination_id": "dest_03_sakura_garden"
  },
  "achievements": {
    "unlocked_ids": ["ach_first_sand", "ach_dest_01", "ach_postcards_10"],
    "unlocked_at_unix": { "ach_first_sand": 1798590000 }
  },
  "cosmetics": {
    "unlocked_vehicle_skins": ["classic_toy", "cherry_summer"],
    "equipped_vehicle_skin": "classic_toy",
    "unlocked_frame_skins": ["natural_wood", "sakura_lacquer"],
    "equipped_frame_skin": "natural_wood"
  },
  "collections": {
    "souvenir_pins": ["pin_cherry_shell", "pin_firefly_jar"]
  },
  "garage_challenge": {
    "completed_puzzles": [],
    "best_moves": {},
    "medals": {},
    "current_pack": "pack_01_sunny_driveway"
  }
}
```

---

## 4. Puntos de Integración para Cosméticos Gratuitos (M8)

| Tipo de cosmético | Consumidor visual | Contrato de lectura | Garantía de jugabilidad |
|---|---|---|---|
| **Skins de Vehículos** (p. ej., *Clásico*, *Retro Pastel*, *Expreso Sakura*, *Alpino*) | `PixelArtSprites.get_vehicle_sprite(...)` y `StylizedVehicle3D` | `save_manager.equipped_vehicle_skin` (fallback `"classic_toy"`) | Conserva silueta, orientación de 8 direcciones y el **mismo `SandColorPalette`** para legibilidad inmediata |
| **Marcos del Cuadro de Arena** (p. ej., *Madera Natural*, *Bambú*, *Laca Sakura*, *Oro del Oasis*) | `GameLevel._apply_visual_style_mode()` (`_sand_frame_panel`) | `save_manager.equipped_frame_skin` (fallback `"biome_auto"`) | No cambia el área interna del `TextureRect` ni la resolución `96×96 / 192×192 / 288×288` |
| **Colección de Recuerdos / Pines** | Nueva pestaña ligera dentro de `TravelDiaryView` | `save_manager.unlocked_postcards`, `earned_badges`, `souvenir_pins` | Reutiliza `CozyTouchScroll` y el caché liviano de miniaturas sin inflar VRAM |

---

## 5. Arquitectura Independiente para Garage Challenge (M9)

**Garage Challenge** es un modo secundario de rompecabezas de **deslizamiento vehicular espacial** orientado a minimizar movimientos (sin arena granular ni estación de 5 espacios). Su diseño arquitectónico queda completamente aislado del modo Arcade:

### 5.1 Módulos dedicados (cero contaminación de Arcade)
- `scripts/garage/garage_puzzle_spec.gd` — Recurso/datos de un tablero de deslizamiento (`grid_w`, `grid_h`, vehículos con eje `H`/`V`, salida objetivo, meta de movimientos óptimos `par_moves`).
- `scripts/garage/garage_session.gd` — Lógica pura headless y determinista (`slide_vehicle(id, delta_cells)`, deshacer movimiento `undo()`, reinicio, detección de victoria, evaluación de medalla `oro/plata/bronce` según movimientos).
- `scripts/garage/garage_solver.gd` — Buscador BFS exacto de camino mínimo (garantiza que cada nivel de Garage Challenge sea resoluble y que `par_moves` sea matemáticamente exacto).
- `scenes/garage/garage_level.tscn` + `scripts/garage/garage_level_view.gd` — Escena jugable reutilizando los sprites de vehículos Pixel Art Premium (`PixelArtSprites`), `CozyCraftWidgets`, `SoundFX` y `CanvasLayer` modal estándar.

### 5.2 Integración en la UI y Guardado
- **Acceso:** Tarjeta/botón discreto **"Desafío de Garaje"** en `MainMenu` (junto al botón del Mapa de Viaje, sin invadir el flujo principal de la campaña Arcade ni introducir monetización).
- **Persistencia:** El bloque `garage_challenge` (`completed_puzzles`, `best_moves`, `medals`) **ya existe** en `SaveManager` desde M3 y se preserva intacto durante respaldos y migraciones.
- **Pruebas:** Suite dedicada `tests/unit/test_m9_garage_challenge.gd` verificando BFS de solución mínima, cero colisiones, `undo()`, y aislamiento total respecto a `SaveManager.arcade`.

---

## 6. Resumen de Preparación Actual (Verificado en M7.1)

- `SaveManager` ya opera con escritura atómica (`.tmp` → `rename`), recuperación triple (`.json` → `.tmp` → `.bak`), respaldo manual offline y bloque `garage_challenge` reservado.
- `GameLevel` y `MainMenu` mantienen una jerarquía limpia de `CanvasLayer` (`10` BoardFX, `20` Modals, `30` Navigation, `40` Ceremony) lista para mostrar toasts de logros M8 sin interferir con el tablero.
- `PixelArtSprites`, `PixelBiomeAtlas` y `SandColorPalette` están completamente centralizados y desacoplados de la lógica del puzzle, listos para aceptar variantes cosméticas en M8 y reutilización en M9.
