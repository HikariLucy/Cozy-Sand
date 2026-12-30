# Cozy Sand

**Cozy Sand** es un videojuego móvil original de rompecabezas para Android desarrollado en **Godot 4.8-stable**, creado especialmente para Camila, que combina estacionamientos congestionados de vehículos direccionales, una estación *drive-through* de 5 espacios e ilustraciones construidas con miles de granos de arena de colores con física granular progresiva.

**100% offline • Cero publicidad • Cero micropagos • Cero vidas limitadas.**

> **Estado actual:** `main` consolidado con **M0–M4 (`eb87509`)**; **M7 + M7.1** completo en Draft PR #6 (`feat/m5-visual-travel-experience`, `v0.8.1-m7`); **M8 — Rewards, Memories & Progression** completo en Draft PR #7 (`feat/m8-rewards-memories-progression`, Pre-release **`v0.9.0-m8`**, `versionCode=18`) con **100 niveles jugables**, **10 destinos**, **20 postales**, **50 niveles de XP**, **44 logros originales**, **55 cosméticos 100 % gratuitos (2D Pixel Art + Miniatura 3D)**, **Vestidor Interactivo**, **Álbum de 5 pestañas**, **migración retroactiva `SaveManager` v2→v3**, **`1.893/1.893` aserciones headless PASS** (17 suites) y **`0` colisiones en los 100 niveles** (`50.852` ticks).

---

## Capturas Reales — Campaña Pulida de 10 Destinos (`v0.8.1-m7`)

| 1. Playa de las Cerezas | 2. Bosque de Luciérnagas | 3. Jardín de Sakura | 4. Pueblo de los Dulces | 5. Alpes Nevados |
| :---: | :---: | :---: | :---: | :---: |
| ![Playa](docs/evidence/m71/m71_dest01_beach.png) | ![Bosque](docs/evidence/m71/m71_dest02_forest.png) | ![Sakura](docs/evidence/m71/m71_dest03_sakura.png) | ![Dulces](docs/evidence/m71/m71_dest04_candy.png) | ![Alpes](docs/evidence/m71/m71_dest05_alps.png) |

| 6. Valle de los Girasoles | 7. Oasis Dorado | 8. Ciudad de los Faroles | 9. Islas de las Nubes | 10. Hogar, dulce hogar (L100) |
| :---: | :---: | :---: | :---: | :---: |
| ![Girasoles](docs/evidence/m71/m71_dest06_sunflower.png) | ![Oasis](docs/evidence/m71/m71_dest07_oasis.png) | ![Faroles](docs/evidence/m71/m71_dest08_lanterns.png) | ![Nubes](docs/evidence/m71/m71_dest09_clouds.png) | ![Hogar](docs/evidence/m71/m71_dest10_home.png) |

| Mapa con Botón "Mi Nivel" | Ajustes + Respaldo Offline | Pantalla 20:9 Android | Derrota Cálida (Modal Aislado) |
| :---: | :---: | :---: | :---: |
| ![Mapa](docs/evidence/m71/m71_travel_map_jump_button.png) | ![Ajustes](docs/evidence/m71/m71_settings_backup_and_hint.png) | ![20:9](docs/evidence/m71/m71_android_20x9_dest10_home.png) | ![Derrota](docs/evidence/m71/m71_defeat_modal_clean.png) |

## Capturas Reales — M8: Progresión, Vestidor y Recuerdos (`v0.9.0-m8`)

| Perfil "Mi Viaje" (50 Niveles XP) | Vestidor Interactivo (Diorama) | Ceremonia Retroactiva v2 → v3 | Partida con Cosméticos 2D |
| :---: | :---: | :---: | :---: |
| ![Perfil](docs/evidence/m8/m8_profile_mi_viaje.png) | ![Vestidor](docs/evidence/m8/m8_wardrobe_vehicles_preview.png) | ![Recuerdos](docs/evidence/m8/m8_retroactive_memories_ceremony.png) | ![Cosméticos](docs/evidence/m8/m8_gameplay_pixel_cosmetics.png) |

---

## Qué es Cozy Sand (y qué NO es)

- **Es** un videojuego de rompecabezas estratégico que combina:
  - **100 niveles fijos y verificados** a lo largo de **10 destinos temáticos** (*Playa de las Cerezas*, *Bosque de las Luciérnagas*, *Jardín de Sakura*, *Pueblo de los Dulces*, *Alpes Nevados*, *Valle de los Girasoles*, *Oasis Dorado*, *Ciudad de los Faroles*, *Islas de las Nubes* y *Hogar, dulce hogar*).
  - Vehículos direccionales en 3 clases (autos compactos, minibuses y buses largos) y 8 orientaciones con bloqueos físicos reales.
  - Una estación *drive-through* con **5 espacios de espera** y control de tráfico determinista sin colisiones ni interbloqueos.
  - Ilustraciones formadas por miles de partículas individuales de arena (densidades Estándar `1×1`, Alta `2×2` y Ultra `3×3`) con física granular progresiva en GPU.
  - Condición auténtica de derrota al saturar los 5 espacios con colores inaccesibles en la base de extracción (`is_extraction_floor_sealed()`).
  - Un viaje narrativo protagonizado por **Camila** con **20 postales ilustradas coleccionables**, **10 distintivos de destino** y una **Ceremonia Gran Final** al completar el Nivel 100.
  - Un futuro modo secundario independiente **Garage Challenge** (documentado en `docs/GARAGE-CHALLENGE.md`, planificado para M9).
- **NO es** un sandbox libre de dibujo, un simulador genérico de partículas ni un modo creativo de usuario.

---

## Principios No Negociables

- Sin publicidad, sin micropagos, sin monetización agresiva ni vidas o temporizadores artificiales.
- Funcionamiento **100% offline** (`permissions/internet=false`) con guardado local seguro (`SaveManager` v3 atómico con migración retroactiva automática v1/v2 → v3, recuperación triple `.json → .tmp → .bak` y respaldo offline).
- Orientación vertical (`720 × 1280` lógico con adaptación responsive hasta `20:9` / Xiaomi `1220×2712` y *safe areas*) y controles táctiles con inercia (`CozyTouchScroll`).
- Rompecabezas estratégicos verificados como archivos fijos y versionados con soluciones reales comprobadas en `PuzzleSession` (sin generación procedural en partida ni botones de desarrollo visibles para el jugador).
- Código, arte, tipografía, efectos de sonido y niveles originales o con licencias compatibles documentadas.

---

## Stack Tecnológico y Requisitos

- **Motor:** Godot `4.8-stable` (GDScript con tipado estático estricto).
- **Renderizador:** `gl_compatibility` (OpenGL ES 3.0 en Android / OpenGL 3.3 en escritorio).
- **Tipografía:** `Fredoka-Variable.ttf` (SIL Open Font License 1.1, ver `assets/fonts/OFL-Fredoka.txt`).
- **Simulación granular:** Autómata celular 2D sobre `PackedByteArray` con *dirty chunks* `16×16`, shader GPU Dual-R8 con micro-bisel por grano y brillos de cuarzo deterministas, y extracción selectiva desacoplada de la capa visual.
- **Arte y escalabilidad:** Dirección artística **Pixel Art Premium** unificada con `PixelBiomeAtlas` (caché LRU acotada a 3 biomas Wang y 4 vistas 16-bit), Mapa de 100 niveles con *viewport culling* (`<= 4` regiones residentes), Diario de 20 postales con caché de miniaturas `440 px`, paisajes sonoros procedurales ASMR (`<= 3` ambientes en RAM) y alternativa **Miniatura 3D** preservada en Ajustes.
- **Pruebas automatizadas:** Runner headless propio (`godot --headless`) sin dependencias externas.

### Abrir y probar localmente

**Windows (PowerShell):**
```powershell
# Abrir juego / editor
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path .

# Suite completa de pruebas headless (1.893/1.893 aserciones en 17 suites)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd

# Auditoría continua de colisiones sobre los 100 niveles (0 colisiones)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/audit_traffic_collisions.gd

# Catálogo completo y auditoría de dificultad de los 100 niveles
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/export_m7_100_level_catalog.gd
```

**Linux:**
```bash
godot --path .
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/audit_traffic_collisions.gd
```

---

## Instalación en Android

### Opción 1 — Descargar la GitHub Pre-release (`v0.9.0-m8`)
1. Descarga `cozy-sand-m8-rewards-progression-v0.9.0-debug.apk` y `SHA256SUMS.txt` desde [GitHub Releases](https://github.com/HikariLucy/Cozy-Sand/releases) (`com.hikarilucy.cozysand`, `versionCode=18`, `arm64-v8a`, `100% offline`, sin herramientas de desarrollo).
2. Instala actualizando sin borrar datos (conserva todo el progreso, ajustes y postales existentes y otorga recompensas retroactivas automáticamente):
   ```powershell
   adb install -r cozy-sand-m8-rewards-progression-v0.9.0-debug.apk
   ```
   *(O ábrelo directamente desde la app **Archivos** del teléfono.)*

### Opción 2 — Compilar la APK debug localmente
Consulta [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md):
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m8-rewards-progression-v0.9.0-debug.apk"
```

---

## Roadmap Oficial (M0 – M10)

| Hito | Nombre | Estado |
| :--- | :--- | :--- |
| **M0** | Foundation | **Integrado en `main`** (PR #1) |
| **M1** | Granular Physics | **Integrado en `main`** (PR #2) |
| **M2** | Vehicle Puzzle & Vertical Slice | **Integrado en `main`** (PR #3 • Release `v0.3.0-m2`) |
| **M3** | Gameplay Refinement & Journey Foundations + Hotfix Tráfico | **Integrado en `main`** (PR #4 • Release `v0.4.1-m3`) |
| **M4** | Level Intelligence, Editor & Solver | **Integrado en `main`** (PR #5 • `eb87509` • Release `v0.5.0-m4`) |
| **M5** | Visual Experience, Game Feel, Pixel Art Premium & Mobile UX | **Completado en PR #6** (`v0.6.0-m5` → `v0.7.2-m5`) |
| **M6** | ASMR & Audio | **Integrado en PR #6** (`v0.7.0-m5` / `v0.8.0-m7`) |
| **M7** | Complete Arcade Campaign — 100 niveles / 10 destinos / 20 postales | **Completado en PR #6** (Pre-release `v0.8.1-m7` — En auditoría) |
| **M8** | Rewards, Memories & Progression (50 XP / 44 logros / 55 cosméticos) | **Completado en PR #7** (Pre-release `v0.9.0-m8` — Apilado sobre PR #6) |
| **M9** | Garage Challenge | Planificado (`docs/GARAGE-CHALLENGE.md`) |
| **M10** | Android Release | Planificado |

---

## Documentación Técnica

- [AGENTS.md](AGENTS.md) — Reglas permanentes de ingeniería, autoría interna de niveles, flujo de ramas y releases.
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap oficial detallado M0–M10.
- [docs/STATUS.md](docs/STATUS.md) — Estado vivo del repositorio, PRs, pruebas y bloqueos.
- [docs/LEVEL-CATALOG-100.md](docs/LEVEL-CATALOG-100.md) — Catálogo oficial verificado de los 100 niveles y sus soluciones.
- [docs/DIFFICULTY-REPORT.md](docs/DIFFICULTY-REPORT.md) — Análisis cuantitativo de curva de dificultad y auditoría de atípicos (100 niveles).
- [docs/reports/M7.md](docs/reports/M7.md) — Informe técnico completo de M7 (`v0.8.0-m7`).
- [docs/reports/M7.1.md](docs/reports/M7.1.md) — Informe técnico completo de M7.1 (`v0.8.1-m7`).
- [docs/reports/M8.md](docs/reports/M8.md) — Informe técnico completo de M8 (`v0.9.0-m8`).
- [docs/M8-XP-PROGRESSION.md](docs/M8-XP-PROGRESSION.md) — Tabla de 50 niveles de XP y simulación de campaña.
- [docs/M8-ACHIEVEMENTS-CATALOG.md](docs/M8-ACHIEVEMENTS-CATALOG.md) — Catálogo de 44 logros originales.
- [docs/M8-COSMETICS-CATALOG.md](docs/M8-COSMETICS-CATALOG.md) — Catálogo de 55 cosméticos gratuitos y 5 colecciones.
- [docs/GAME-DESIGN.md](docs/GAME-DESIGN.md) — Diseño de juego, bucle principal y reglas estratégicas.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Arquitectura modular y separación de capas.
- [docs/PHYSICS-DESIGN.md](docs/PHYSICS-DESIGN.md) — Simulación granular 2D, *dirty chunks* y render GPU.
- [docs/SOLVER.md](docs/SOLVER.md) — Solucionador automatizado real (`PuzzleSolver`) y solidez matemática.
- [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) — Guía de compilación, exclusiones y registro de APKs Android.
