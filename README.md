# Cozy Sand

**Cozy Sand** es un videojuego móvil original de rompecabezas para Android desarrollado en **Godot 4.8-stable**, creado especialmente para Camila, que combina estacionamientos congestionados de vehículos direccionales en 3D, una estación *drive-through* de 5 espacios e ilustraciones construidas con miles de granos de arena de colores con física granular progresiva.

**100% offline • Cero publicidad • Cero micropagos • Cero vidas limitadas.**

> **Estado actual:** `main` consolidado en **M0–M3 + Hotfix Tráfico (`v0.4.1-m3`)**; **M4 — Level Intelligence, Editor & Solver** completo en PR #5 (`feat/m4-level-intelligence`, Pre-release **`v0.5.0-m4`**) con **20 niveles originales verificados** (*Playa de las Cerezas* `1–10` + *Bosque de las Luciérnagas* `11–20`), **4 postales originales de Camila**, formato Schema v2, solucionador real (`PuzzleSolver`), analizador de dificultad, editor visual interno, generador asistido y **`484/484` aserciones headless PASS (`0` colisiones en `64.656` ticks auditados)**.

---

## Capturas Reales (`main` — `v0.4.1-m3`)

| Menú Principal con Camila | Partida Pulida y Tránsito sin Colisiones | Calibración Cromática Antes/Después | Diario de Recuerdos de Camila |
| :---: | :---: | :---: | :---: |
| ![Menú Principal](docs/reports/evidence/m3/03_menu_updated_m3.png) | ![Tránsito sin Colisiones](docs/reports/evidence/m3/15_traffic_long_bus_clear.png) | ![Calibración Cromática](docs/reports/evidence/m3/01_color_calibration_before_after.png) | ![Diario de Camila](docs/reports/evidence/m3/06_memories_gallery_unlocked.png) |

---

## Qué es Cozy Sand (y qué NO es)

- **Es** un videojuego de rompecabezas estratégico que combina:
  - Estacionamientos irregulares con vehículos 3D estilizados (autos pequeños, minibuses y buses largos) en 8 orientaciones con flechas direccionales y bloqueos físicos reales.
  - Una estación *drive-through* con **5 espacios de espera** y control de tráfico determinista sin colisiones ni interbloqueos.
  - Ilustraciones formadas por miles de partículas individuales de arena que caen por gravedad y revelan nuevos colores al ser recolectadas desde la base accesible.
  - Condición auténtica de derrota al saturar los 5 espacios con vehículos cuyos colores no son accesibles (estrictamente separada de fallos técnicos de tráfico).
  - Un futuro modo secundario independiente **Garage Challenge** (documentado en `docs/GARAGE-CHALLENGE.md`, planificado para M9).
- **NO es** un sandbox libre de dibujo ni un simulador genérico de partículas.

---

## Principios No Negociables

- Sin publicidad, sin micropagos, sin monetización agresiva ni vidas o temporizadores artificiales.
- Funcionamiento **100% offline** (`permissions/internet=false`) con guardado local seguro (`SaveManager` v2 con migración automática y respaldo `.bak`).
- Orientación vertical (`720 × 1280` lógico con adaptación responsive y *safe areas*) y controles táctiles.
- Rompecabezas estratégicos verificados con soluciones y trampas de derrota reales (nunca resolubles pulsando al azar).
- Código, arte, efectos de sonido y niveles originales o con licencias compatibles documentadas.

---

## Stack Tecnológico y Requisitos

- **Motor:** Godot `4.8-stable` (GDScript con tipado estático estricto).
- **Renderizador:** `gl_compatibility` (OpenGL ES 3.0 en Android / OpenGL 3.3 en escritorio).
- **Simulación granular:** Autómata celular 2D sobre `PackedByteArray` con *dirty chunks* `16×16`, shader GPU Dual-R8 y extracción selectiva desacoplada de la capa visual (nunca un `RigidBody2D` por grano).
- **Motor de puzzles y tráfico 3D:** Vehículos estilizados consolidados en `ArrayMesh` multi-superficie en caché, cámara ortográfica (`SubViewport`), detección SAT OBB barrida, prioridad monótona 1D en anillo perimetral y exclusión mutua en bulevar de salida.
- **Pruebas automatizadas:** Runner headless propio (`godot --headless`) sin dependencias externas.

### Abrir y probar desde `main`

**Windows (PowerShell):**
```powershell
# Abrir juego / editor
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path .

# Suite completa de pruebas headless (378/378 aserciones)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd

# Verificador de soluciones y trampas de derrota de los 10 niveles
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/verify_levels.gd

# Auditoría continua de colisiones (10 niveles) y auditoría de estrés (1.120 simulaciones)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/audit_traffic_collisions.gd
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/stress_test_traffic.gd
```

**Linux:**
```bash
godot --path .
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/verify_levels.gd
```

---

## Instalación en Android

### Opción 1 — Descargar la GitHub Release (`v0.4.1-m3`)
1. Descarga `cozy-sand-m3-hotfix-0.4.1-debug.apk` y `SHA256SUMS.txt` desde [GitHub Releases](https://github.com/HikariLucy/Cozy-Sand/releases) (`com.hikarilucy.cozysand`, `arm64-v8a`, `100% offline`).
2. Instala actualizando sin borrar datos (conserva el progreso anterior migrando automáticamente `v1 → v2`):
   ```powershell
   adb install -r cozy-sand-m3-hotfix-0.4.1-debug.apk
   ```
   *(O ábrelo directamente desde la app **Archivos** del teléfono.)*

### Opción 2 — Compilar la APK debug localmente
Consulta [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md):
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m3-hotfix-0.4.1-debug.apk"
```

---

## Roadmap Oficial (M0 – M10)

| Hito | Nombre | Estado |
| :--- | :--- | :--- |
| **M0** | Foundation | **Integrado en `main`** (PR #1) |
| **M1** | Granular Physics | **Integrado en `main`** (PR #2) |
| **M2** | Vehicle Puzzle & Vertical Slice | **Integrado en `main`** (PR #3 • Release `v0.3.0-m2`) |
| **M3** | Gameplay Refinement & Journey Foundations + Hotfix Tráfico | **Integrado en `main`** (PR #4 • Release `v0.4.1-m3`) |
| **M4** | Level Intelligence, Editor & Solver | **Completado en PR #5** (Pre-release `v0.5.0-m4`) |
| **M5** | Visual Experience & Themed Destinations | Planificado |
| **M6** | ASMR & Audio | Planificado |
| **M7** | Arcade Campaign — 100 niveles | Planificado |
| **M8** | Rewards, Memories & Progression | Planificado |
| **M9** | Garage Challenge | Planificado (`docs/GARAGE-CHALLENGE.md`) |
| **M10** | Android Release | Planificado |

---

## Documentación Técnica

- [AGENTS.md](AGENTS.md) — Reglas permanentes de ingeniería, flujo de ramas, integración en `main` y releases.
- [docs/ROADMAP.md](docs/ROADMAP.md) — Roadmap oficial detallado M0–M10.
- [docs/STATUS.md](docs/STATUS.md) — Estado vivo del repositorio, PRs, pruebas y bloqueos.
- [docs/GAME-DESIGN.md](docs/GAME-DESIGN.md) — Diseño de juego, bucle principal y reglas estratégicas.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Arquitectura modular y separación de capas.
- [docs/PHYSICS-DESIGN.md](docs/PHYSICS-DESIGN.md) — Simulación granular 2D, *dirty chunks* y render GPU.
- [docs/ART-DIRECTION.md](docs/ART-DIRECTION.md) — Dirección artística *Cozy Sand Summer*.
- [docs/LEVEL-DESIGN.md](docs/LEVEL-DESIGN.md) — Principios de diseño y verificación de niveles.
- [docs/SOLVER.md](docs/SOLVER.md) — Documentación técnica del solucionador automatizado real (`PuzzleSolver`).
- [docs/EDITOR-MANUAL.md](docs/EDITOR-MANUAL.md) — Manual del editor visual interno de niveles (importador PNG, dependencias, solver y reproducción).
- [docs/DIFFICULTY-REPORT.md](docs/DIFFICULTY-REPORT.md) — Informe de dificultad estratégica de los 20 niveles (`JSON`/`CSV`).
- [docs/GARAGE-CHALLENGE.md](docs/GARAGE-CHALLENGE.md) — Especificación arquitectónica del futuro modo *Garage Challenge* (M9).
- [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) — Exportación, instalación y registro de compilaciones Android.
- [docs/TESTING.md](docs/TESTING.md) — Estrategia de pruebas automatizadas headless y benchmarks.
- Informes de auditoría: [M0.md](docs/reports/M0.md) | [M1.md](docs/reports/M1.md) | [M2.md](docs/reports/M2.md) | [M3.md](docs/reports/M3.md) | [M3-HOTFIX.md](docs/reports/M3-HOTFIX.md) | [M4.md](docs/reports/M4.md).
