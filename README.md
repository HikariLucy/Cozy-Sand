# Cozy Sand

**Cozy Sand** es un videojuego móvil original de rompecabezas para Android desarrollado en **Godot 4.8-stable**, creado especialmente para Camila, que combina estacionamientos congestionados de vehículos direccionales en 3D, una estación *drive-through* de 5 espacios e ilustraciones construidas con miles de granos de arena de colores con física granular progresiva.

**100% offline • Cero publicidad • Cero micropagos • Cero vidas limitadas.**

> **Estado actual:** `main` consolidado con **M0–M4 (`eb87509`)**; **M5 — Visual Experience & Themed Destinations** completo en PR #6 (`feat/m5-visual-travel-experience`, Pre-release **`v0.6.0-m5`**) con dirección artística kawaii artesanal, tipografía redondeada **Fredoka** (SIL OFL 1.1), vehículos miniatura 3D renovados, shader granular táctil GPU, arquitectura reutilizable de 10 destinos (*Playa de las Cerezas* `1–10` y *Bosque de las Luciérnagas* `11–20` jugables + 8 perfiles visuales preparados), Diario de Viaje de Camila, **app 100% limpia sin opciones Dev/Editor**, **`559/559` aserciones headless PASS** y **`0` colisiones en `24.618` ticks auditados**.

---

## Capturas Reales (M5 — `v0.6.0-m5`)

| Diario de Viaje (Playa) | Diario de Viaje (Bosque) | Playa de las Cerezas (L01) | Bosque de las Luciérnagas (L11) |
| :---: | :---: | :---: | :---: |
| ![Menú Playa](docs/reports/evidence/m5/after_01_menu_beach.png) | ![Menú Bosque](docs/reports/evidence/m5/after_02_menu_forest.png) | ![Playa L01](docs/reports/evidence/m5/after_05_beach_l01.png) | ![Bosque L11](docs/reports/evidence/m5/after_06_forest_l11.png) |

| Recolección Granular Activa (L15) | Miniaturas 3D (L05 — 30 veh.) | Mapa de 10 Destinos | Victoria con Camila y Recuerdo |
| :---: | :---: | :---: | :---: |
| ![Recolección L15](docs/reports/evidence/m5/after_07_gameplay_collecting.png) | ![Vehículos L05](docs/reports/evidence/m5/after_08_vehicles_showcase.png) | ![Mapa 10 Destinos](docs/reports/evidence/m5/after_03_destinations_10.png) | ![Victoria](docs/reports/evidence/m5/after_09_victory.png) |

---

## Qué es Cozy Sand (y qué NO es)

- **Es** un videojuego de rompecabezas estratégico que combina:
  - Estacionamientos irregulares con miniaturas 3D coleccionables (autos compactos, minibuses retro y buses turísticos de 6 ruedas) en 8 orientaciones con flechas direccionales y bloqueos físicos reales.
  - Una estación *drive-through* con **5 espacios de espera** y control de tráfico determinista sin colisiones ni interbloqueos.
  - Ilustraciones formadas por miles de partículas individuales de arena que caen por gravedad con textura granular en GPU y revelan nuevos colores al ser recolectadas desde la base accesible.
  - Condición auténtica de derrota al saturar los 5 espacios con vehículos cuyos colores no son accesibles (estrictamente separada de fallos técnicos de tráfico).
  - Un viaje visual protagonizado por **Camila** a través de 10 destinos temáticos con postales coleccionables desbloqueables exclusivamente jugando.
  - Un futuro modo secundario independiente **Garage Challenge** (documentado en `docs/GARAGE-CHALLENGE.md`, planificado para M9).
- **NO es** un sandbox libre de dibujo, un simulador genérico de partículas ni un modo creativo de usuario.

---

## Principios No Negociables

- Sin publicidad, sin micropagos, sin monetización agresiva ni vidas o temporizadores artificiales.
- Funcionamiento **100% offline** (`permissions/internet=false`) con guardado local seguro (`SaveManager` v2 con migración automática y respaldo `.bak`).
- Orientación vertical (`720 × 1280` lógico con adaptación responsive hasta `20:9` / Xiaomi `1220×2712` y *safe areas*) y controles táctiles.
- Rompecabezas estratégicos verificados como archivos fijos y versionados con soluciones reales comprobadas en `PuzzleSession` (sin generación procedural en partida ni botones de desarrollo visibles para el jugador).
- Código, arte, tipografía, efectos de sonido y niveles originales o con licencias compatibles documentadas.

---

## Stack Tecnológico y Requisitos

- **Motor:** Godot `4.8-stable` (GDScript con tipado estático estricto).
- **Renderizador:** `gl_compatibility` (OpenGL ES 3.0 en Android / OpenGL 3.3 en escritorio).
- **Tipografía:** `Fredoka-Variable.ttf` (SIL Open Font License 1.1, ver `assets/fonts/OFL-Fredoka.txt`).
- **Simulación granular:** Autómata celular 2D sobre `PackedByteArray` con *dirty chunks* `16×16`, shader GPU Dual-R8 con micro-bisel por grano y brillos de cuarzo deterministas, y extracción selectiva desacoplada de la capa visual.
- **Motor de puzzles y tráfico 3D:** Vehículos estilizados consolidados en `ArrayMesh` multi-superficie en caché, cámara ortográfica (`SubViewport`), detección SAT OBB barrida, prioridad monótona 1D en anillo perimetral y exclusión mutua en bulevar de salida.
- **Pruebas automatizadas:** Runner headless propio (`godot --headless`) sin dependencias externas.

### Abrir y probar localmente

**Windows (PowerShell):**
```powershell
# Abrir juego / editor
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path .

# Suite completa de pruebas headless (559/559 aserciones en 9 suites)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd

# Auditoría continua de colisiones sobre los 20 niveles (0 colisiones)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/audit_traffic_collisions.gd

# Verificador de soluciones y auditoría de estrés de tráfico
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/verify_levels.gd
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/stress_test_traffic.gd
```

**Linux:**
```bash
godot --path .
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/audit_traffic_collisions.gd
```

---

## Instalación en Android

### Opción 1 — Descargar la GitHub Pre-release (`v0.6.0-m5`)
1. Descarga `cozy-sand-m5-debug.apk` y `SHA256SUMS.txt` desde [GitHub Releases](https://github.com/HikariLucy/Cozy-Sand/releases) (`com.hikarilucy.cozysand`, `arm64-v8a`, `100% offline`, sin herramientas de desarrollo).
2. Instala actualizando sin borrar datos (conserva todo el progreso y las postales existentes):
   ```powershell
   adb install -r cozy-sand-m5-debug.apk
   ```
   *(O ábrelo directamente desde la app **Archivos** del teléfono.)*

### Opción 2 — Compilar la APK debug localmente
Consulta [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md):
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m5-debug.apk"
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
| **M5** | Visual Experience & Themed Destinations | **Completado en PR #6** (Pre-release `v0.6.0-m5` — En auditoría) |
| **M6** | ASMR & Audio | Planificado |
| **M7** | Arcade Campaign — 100 niveles | Planificado |
| **M8** | Rewards, Memories & Progression | Planificado |
| **M9** | Garage Challenge | Planificado (`docs/GARAGE-CHALLENGE.md`) |
| **M10** | Android Release | Planificado |

---

## Documentación Técnica

- [AGENTS.md](AGENTS.md) — Reglas permanentes de ingeniería, autoría interna de niveles, flujo de ramas y releases.
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap oficial detallado M0–M10.
- [docs/STATUS.md](docs/STATUS.md) — Estado vivo del repositorio, PRs, pruebas y bloqueos.
- [docs/GAME-DESIGN.md](docs/GAME-DESIGN.md) — Diseño de juego, bucle principal y reglas estratégicas.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Arquitectura modular y separación de capas.
- [docs/PHYSICS-DESIGN.md](docs/PHYSICS-DESIGN.md) — Simulación granular 2D, *dirty chunks* y render GPU.
- [docs/SOLVER.md](docs/SOLVER.md) — Solucionador automatizado real (`PuzzleSolver`) y solidez matemática.
- [docs/LEVEL-EDITOR.md](docs/LEVEL-EDITOR.md) — Manual del editor interno de desarrollo (M4).
- [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) — Guía de compilación, exclusiones y registro de APKs Android.
- [docs/reports/M5.md](docs/reports/M5.md) — Informe técnico y visual de auditoría M5.
