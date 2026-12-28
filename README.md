# Cozy Sand

**Cozy Sand** es un videojuego móvil original de rompecabezas para Android construido en **Godot 4**, inspirado en las mecánicas de *Sandy Bus: ASMR Masterpiece*, con estética cozy, kawaii y pastel, sin publicidad, sin micropagos y 100% offline.

> **Estado actual:** Hito **M2 — Vehicle Puzzle Engine & Playable Vertical Slice ("Cozy Sand Summer")** completado y en espera de auditoría en rama `feat/m2-vehicle-puzzle` (PR #3; M0 en PR #1 y M1 en PR #2 aprobados sin merge automático).

---

## Qué es Cozy Sand (y qué NO es)

- **Es** un videojuego de rompecabezas estratégico que combina:
  - Estacionamientos congestionados con vehículos 3D estilizados (autos, minibuses, buses) con flechas direccionales y bloqueos físicos.
  - Una estación de recolección con 5 espacios de espera y gestión táctica del orden de extracción.
  - Ilustraciones construidas con miles de partículas de arena de colores con física granular progresiva y satisfactoria.
  - Condición real de derrota al saturar los 5 espacios sin poder recolectar.
- **NO es** un sandbox libre de partículas, una aplicación de dibujo ni un simulador genérico de materiales.

---

## Principios no negociables

- Sin publicidad, sin micropagos, sin monetización agresiva ni vidas limitadas artificialmente.
- Funcionamiento 100% offline con guardado local.
- Plataforma principal: **Android**, orientación vertical (`720 × 1280` lógico con adaptación responsive y safe areas), controles táctiles.
- Rompecabezas auténticos con estrategia real (nunca resolubles pulsando al azar).
- Todo el código, arte, sonidos, niveles e identidad visual son originales o con licencias compatibles.

---

## Estado de funcionalidades

| Área | Estado | Notas |
| :--- | :--- | :--- |
| Documentación base y arquitectura | **Implementado (M0)** | `docs/`, `AGENTS.md`, `README.md` |
| Proyecto Godot 4.8-stable (Compatibility, 720×1280) | **Implementado (M0)** | `project.godot`, escena principal y menú de laboratorio |
| Granular Physics Engine (Dirty Chunks 16×16 + GPU Shader + Extracción Selectiva) | **Implementado (M1)** | 3 ilustraciones de laboratorio + 5 ilustraciones de campaña, shader GPU Dual-R8 y extracción selectiva sin túneles |
| Motor de Puzzles 3D, Estación 5 Espacios y Vertical Slice Jugable ("Cozy Sand Summer") | **Implementado (M2)** | Menú tropical con Camila, 3 clases de vehículos 3D con carga de arena, 8 orientaciones, SAT swept-OBB, 5 niveles verificados, Victoria/Derrota, Ajustes, SFX procedurales y guardado offline |
| Laboratorios Técnicos M0/M1 | **Disponible en menú `Dev`** | Accesibles desde el botón discreto `Dev` del menú principal |
| Pruebas automatizadas headless y benchmarks activos | **Implementado (M0–M2)** | `tests/run_tests.gd` (**247/247 aserciones**), `tools/verify_levels.gd`, `tools/benchmark_sand.gd`, `tools/benchmark_m2_gameplay.tscn` |
| Preset y APK Debug Android local | **Implementado (M0–M2)** | `export_presets.cfg` (`0.3.0-m2`, `permissions/internet=false`, sin secretos); ver `docs/ANDROID-BUILD.md` |
| Refinamiento completo M3, Solver de producción y campaña extendida | **Planificado (M3–M4, M7)** | Ver `docs/GAME-DESIGN.md` y `docs/LEVEL-DESIGN.md` |
| Audio ASMR / música original, galería ampliada y lanzamiento Android | **Planificado (M5–M6, M8–M9)** | Ver `docs/ROADMAP.md` |

---

## Stack tecnológico

- **Motor:** Godot `4.8-stable` (GDScript con tipado estático estricto).
- **Renderizador:** `gl_compatibility` (Compatibility) para compatibilidad y estabilidad en Android de gama media.
- **Simulación granular:** Autómata celular 2D sobre matriz compacta `PackedByteArray`, desacoplado del nodo de renderizado (`Image` + `ImageTexture`). Nunca un `RigidBody2D` por grano.
- **Vehículos:** Modelos 3D estilizados con cámara ortográfica (`Camera3D` en modo `ORTHOGONAL`) renderizados mediante `SubViewport` sobre interfaz `Control`.
- **Pruebas:** Runner headless propio en GDScript (`godot --headless`) sin dependencias externas.

---

## Estructura del repositorio

```text
Cozy-Sand/
  project.godot
  export_presets.cfg
  AGENTS.md
  LICENSE
  README.md
  scenes/
    main/          # Escena principal / lanzador de laboratorio
    playground/    # Laboratorios técnicos M0 (arena, vehículos, combinado)
    gameplay/      # Reservado para M3 (gameplay completo)
    vehicles/      # Escenas reutilizables de vehículos 3D
    ui/            # Componentes UI reutilizables (HUD de rendimiento, etc.)
  scripts/
    core/          # Configuración compartida, utilidades de paleta/pantalla
    sand/          # Simulación granular pura (sin dependencias visuales) y renderer
    vehicles/      # Lógica de geometría/bloqueo y controlador visual 3D
    levels/        # Definición de recursos de nivel (base M0, expansión M4)
    gameplay/      # Reservado para M3
    persistence/   # Reservado para M8
  resources/
    levels/
    vehicles/
    themes/
  assets/
    models/
    textures/
    audio/
    fonts/
  tests/
    unit/
    integration/
    run_tests.gd
  tools/
    benchmark_sand.gd
    capture_evidence.gd
  docs/
    GAME-DESIGN.md
    ARCHITECTURE.md
    ROADMAP.md
    ART-DIRECTION.md
    PHYSICS-DESIGN.md
    LEVEL-DESIGN.md
    ANDROID-BUILD.md
    TESTING.md
    STATUS.md
    reports/
      M0.md
      M1.md
```

---

## Ejecución rápida

### Abrir en Godot 4.8-stable

1. Instala o descomprime **Godot 4.8-stable** (versión estándar GDScript).
2. Abre `project.godot` desde el Project Manager de Godot o ejecuta:
   - **Windows (PowerShell):** `& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path .`
   - **Linux:** `godot --path .`

### Ejecutar pruebas headless

- **Windows (PowerShell):**
  ```powershell
  & "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd
  ```
- **Linux:**
  ```bash
  godot --headless --path . --script res://tests/run_tests.gd
  ```

### Ejecutar benchmark granular headless

- **Windows (PowerShell):**
  ```powershell
  & "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/benchmark_sand.gd
  ```
- **Linux:**
  ```bash
  godot --headless --path . --script res://tools/benchmark_sand.gd
  ```

Consulta [docs/TESTING.md](docs/TESTING.md) y [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) para instrucciones completas.

---

## Documentación

- [AGENTS.md](AGENTS.md) — Reglas permanentes de ingeniería y Git para agentes de desarrollo.
- [docs/GAME-DESIGN.md](docs/GAME-DESIGN.md) — Diseño de juego, bucle principal y reglas estratégicas.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Arquitectura modular y separación de capas.
- [docs/PHYSICS-DESIGN.md](docs/PHYSICS-DESIGN.md) — Diseño de la simulación granular y optimización.
- [docs/ART-DIRECTION.md](docs/ART-DIRECTION.md) — Dirección artística cozy, kawaii y pastel.
- [docs/LEVEL-DESIGN.md](docs/LEVEL-DESIGN.md) — Estructura de niveles y principios de diseño de puzzles.
- [docs/ROADMAP.md](docs/ROADMAP.md) — Plan oficial por hitos M0–M9.
- [docs/ANDROID-BUILD.md](docs/ANDROID-BUILD.md) — Configuración y exportación Android.
- [docs/TESTING.md](docs/TESTING.md) — Estrategia de pruebas automatizadas y benchmarks.
- [docs/STATUS.md](docs/STATUS.md) — Estado vivo del proyecto, avance, pruebas, bloqueos y próximos pasos.
- [docs/reports/M0.md](docs/reports/M0.md) — Informe de auditoría del hito M0.
- [docs/reports/M1.md](docs/reports/M1.md) — Informe de auditoría del hito M1 (motor granular, GPU shader, extracción selectiva, benchmarks y APK Android).
- [docs/reports/M2.md](docs/reports/M2.md) — Informe de auditoría del hito M2 (Cozy Sand Summer, Camila, vehículos 3D de 8 orientaciones, 5 niveles verificados, 247 pruebas, benchmarks activos, videos y APK M2).
