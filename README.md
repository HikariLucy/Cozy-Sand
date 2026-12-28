# Cozy Sand

**Cozy Sand** es un videojuego móvil original de rompecabezas para Android desarrollado en **Godot 4.8-stable**, que combina estacionamientos congestionados de vehículos direccionales en 3D, una estación de recolección de 5 espacios e ilustraciones construidas con miles de granos de arena de colores con física granular progresiva.

**100% offline • Cero publicidad • Cero micropagos • Cero vidas limitadas.**

> **Estado de `main`:** Consolidado con los hitos aprobados **M0 + M1 + M2** (PRs `#1`, `#2` y `#3` integrados; Release de prueba Android **`v0.3.0-m2`**). El hito **M3** (`feat/m3-gameplay-refinement`, [PR #4](https://github.com/HikariLucy/Cozy-Sand/pull/4)) se encuentra completado y a la espera de aprobación antes de integrarse en `main`.

---

## Capturas Reales (`main` — `v0.3.0-m2`)

| Menú Principal con Camila | Partida Real en Android (Xiaomi `24115RA8EG`) | Estación y Recolección Selectiva | Victoria y Recuerdo de Nivel |
| :---: | :---: | :---: | :---: |
| ![Menú Principal](docs/reports/evidence/m2/01_main_menu_camila.png) | ![Partida Real Android](docs/reports/evidence/m2/android_02_gameplay_level2.png) | ![Recolección Selectiva](docs/reports/evidence/m2/12_station_collecting_streams.png) | ![Victoria Android](docs/reports/evidence/m2/android_03_victory_level1.png) |

---

## Qué es Cozy Sand (y qué NO es)

- **Es** un videojuego de rompecabezas estratégico que combina:
  - Estacionamientos irregulares con vehículos 3D estilizados (autos pequeños, minibuses y buses largos) en 8 orientaciones con flechas direccionales y bloqueos físicos reales.
  - Una estación de recolección con **5 espacios de espera** que exige planificar el orden de extracción.
  - Ilustraciones formadas por miles de partículas individuales de arena que caen por gravedad y revelan nuevos colores al ser recolectadas desde la base accesible.
  - Condición auténtica de derrota al saturar los 5 espacios con vehículos cuyos colores no son accesibles.
- **NO es** un sandbox libre de dibujo ni un simulador genérico de partículas.

---

## Principios No Negociables

- Sin publicidad, sin micropagos, sin monetización agresiva ni vidas o temporizadores artificiales.
- Funcionamiento **100% offline** (`permissions/internet=false`) con guardado local.
- Orientación vertical (`720 × 1280` lógico con adaptación responsive y *safe areas*) y controles táctiles.
- Rompecabezas estratégicos verificados con soluciones y trampas de derrota reales (nunca resolubles pulsando al azar).
- Código, arte, efectos de sonido y niveles originales o con licencias compatibles documentadas.

---

## Stack Tecnológico y Requisitos

- **Motor:** Godot `4.8-stable` (GDScript con tipado estático estricto).
- **Renderizador:** `gl_compatibility` (OpenGL ES 3.0 en Android / OpenGL 3.3 en escritorio).
- **Simulación granular:** Autómata celular 2D sobre `PackedByteArray` con *dirty chunks* `16×16`, shader GPU Dual-R8 y extracción selectiva desacoplada de la capa visual (nunca un `RigidBody2D` por grano).
- **Motor de puzzles 3D:** Vehículos estilizados con cámara ortográfica (`SubViewport`) y detección de bloqueos 2D SAT barrida independiente del árbol de escena.
- **Pruebas automatizadas:** Runner headless propio (`godot --headless`) sin dependencias externas.

### Abrir y probar desde `main`

1. Clona el repositorio e instala/descomprime **Godot 4.8-stable** (estándar GDScript).
2. Ejecuta el proyecto o las pruebas automatizadas:

**Windows (PowerShell):**
```powershell
# Abrir juego / editor
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path .

# Suite completa de pruebas headless (247/247 en main)
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd

# Verificador real de soluciones y trampas de derrota de niveles
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/verify_levels.gd
```

**Linux:**
```bash
godot --path .
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/verify_levels.gd
```

---

## Instalación en Android

### Opción 1 — Descargar la GitHub Release de prueba (`v0.3.0-m2`)
1. Descarga `cozy-sand-m2-debug.apk` desde la sección [Releases](https://github.com/HikariLucy/Cozy-Sand/releases) (`com.hikarilucy.cozysand`, `arm64-v8a`, `100% offline`).
2. Verifica opcionalmente el SHA256 publicado en las notas de la release.
3. Instálala directamente desde la app **Archivos** del teléfono o mediante ADB:
   ```powershell
   adb install -r cozy-sand-m2-debug.apk
   ```

### Opción 2 — Compilar la APK debug localmente
Requiere **Godot 4.8-stable + Export Templates 4.8**, **OpenJDK 17** y **Android SDK** (`platform-tools`, `build-tools`, `platforms`). Consulta [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) para el procedimiento completo:
```powershell
New-Item -ItemType Directory -Force -Path build\android | Out-Null
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Debug" "build/android/cozy-sand-m2-debug.apk"
```

---

## Roadmap Oficial (M0 – M10)

| Hito | Nombre | Estado |
| :--- | :--- | :--- |
| **M0** | Foundation | **Integrado en `main`** (PR #1) |
| **M1** | Granular Physics | **Integrado en `main`** (PR #2) |
| **M2** | Vehicle Puzzle & Vertical Slice | **Integrado en `main`** (PR #3 • Release `v0.3.0-m2`) |
| **M3** | Gameplay Refinement & Journey Foundations | **En auditoría** (PR #4 borrador sobre `main`) |
| **M4** | Level Intelligence, Editor & Solver | Planificado |
| **M5** | Visual Experience & Themed Destinations | Planificado |
| **M6** | ASMR & Audio | Planificado |
| **M7** | Arcade Campaign — 100 niveles | Planificado |
| **M8** | Rewards, Memories & Progression | Planificado |
| **M9** | Garage Challenge | Planificado |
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
- [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) — Exportación, instalación y registro de compilaciones Android.
- [docs/TESTING.md](docs/TESTING.md) — Estrategia de pruebas automatizadas headless y benchmarks.
- [docs/reports/M0.md](docs/reports/M0.md) | [docs/reports/M1.md](docs/reports/M1.md) | [docs/reports/M2.md](docs/reports/M2.md) — Informes técnicos de auditoría integrados en `main`.
