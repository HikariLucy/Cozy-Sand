# Cozy Sand — Arquitectura Técnica

> **Estado actual:** Estructura modular implementada para **M0**; capas de gameplay, solver y persistencia preparadas como directorios y contratos para hitos posteriores.

---

## 1. Principios arquitectónicos

1. **Separación estricta entre simulación y presentación:**
   - La lógica de arena (`SandSimulation`) y la lógica geométrica de bloqueo de vehículos (`VehicleBlocker`) extienden `RefCounted` y no dependen de `Node2D`, `Node3D`, `Viewport` ni shaders.
   - Esto garantiza determinismo con semilla, portabilidad y ejecución directa en pruebas headless (`godot --headless`).
2. **Datos de nivel desacoplados del motor:**
   - Los niveles y configuraciones se modelan como recursos (`Resource` / `.tres` / datos declarativos en `resources/`), no como escenas codificadas rígidamente.
3. **Composición híbrida 2D + 3D en una sola escena vertical:**
   - **UI y layout vertical:** nodos `Control` con `canvas_items` + aspecto `expand` sobre referencia `720 × 1280` y soporte para zonas seguras (`DisplayServer.get_display_safe_area()`).
   - **Arena granular:** simulada en CPU sobre matriz compacta `PackedByteArray` y presentada mediante `Image` + `ImageTexture` en un `TextureRect` con filtrado nítido y shader/marco opcional en hitos posteriores.
   - **Vehículos 3D:** renderizados dentro de un `SubViewport` dedicado con `Camera3D` en proyección **ortográfica** (`PROJECTION_ORTHOGONAL`), luz direccional suave y sombras compatibles con GPU móvil (`gl_compatibility`).
4. **Tipado estático estricto en GDScript:**
   - Todos los scripts usan tipos explícitos para mejorar claridad, detección temprana de errores y rendimiento de la VM de GDScript.

---

## 2. Estructura del proyecto

```text
Cozy-Sand/
  project.godot
  export_presets.cfg
  scenes/
    main/
      main.tscn                     # Menú lanzador de laboratorios M0 (Implementado M0)
    playground/
      granular_playground.tscn      # Laboratorio M0.3: arena granular + métricas (Experimental M0)
      vehicle_playground.tscn       # Laboratorio M0.4: vehículos 3D + bloqueo (Experimental M0)
      combined_playground.tscn      # Validación híbrida 2D arena + 3D vehículos (Experimental M0)
    gameplay/                       # Escena de juego completo (Planificado M3)
    vehicles/
      stylized_vehicle_3d.tscn      # Escena reutilizable de vehículo 3D provisional (Implementado M0)
    ui/
      perf_overlay.tscn             # Panel reutilizable de métricas de diagnóstico (Implementado M0)
  scripts/
    core/
      app_config.gd                 # Constantes globales, paleta pastel, safe area helper (Implementado M0)
      main_menu.gd                  # Navegación entre laboratorios M0 (Implementado M0)
    sand/
      sand_simulation.gd            # Autómata celular 2D puro, sin dependencias visuales (Implementado M0)
      sand_artwork_generator.gd     # Ilustraciones originales procedurales para M0 (Implementado M0)
      sand_renderer.gd              # Puente Image/ImageTexture desacoplado de la simulación (Implementado M0)
      granular_playground.gd        # Controlador del laboratorio granular (Experimental M0)
    vehicles/
      vehicle_spec.gd               # Definición de tipos, dimensiones y estado lógico (Implementado M0)
      vehicle_blocker.gd            # Detección geométrica pura de bloqueos rectilíneos (Implementado M0)
      stylized_vehicle_3d.gd        # Constructor de malla 3D estilizada y flecha direccional (Implementado M0)
      vehicle_playground.gd         # Controlador del laboratorio 3D de vehículos (Experimental M0)
      combined_playground.gd        # Integración vertical 2D + 3D en un viewport móvil (Experimental M0)
    levels/
      level_definition.gd           # Recurso base Resource para niveles futuros (Preparado M0 / Planificado M4)
    gameplay/                       # Controlador de estación y bucle de juego (Planificado M3)
    persistence/                    # Guardado local offline (Planificado M8)
  resources/
    levels/                         # Recursos de niveles (Planificado M4/M7)
    vehicles/                       # Presets de vehículos (Preparado M0)
    themes/                         # Temas visuales Control (Preparado M0 / Planificado M5)
  assets/
    models/                         # Modelos 3D finales (Planificado M5)
    textures/                       # Texturas e iconos (Planificado M5)
    audio/                          # Efectos ASMR y música (Planificado M6)
    fonts/                          # Tipografías con licencia compatible (Planificado M5)
  tests/
    unit/
      test_sand_simulation.gd       # Pruebas unitarias de simulación granular (Implementado M0)
      test_vehicle_blocker.gd       # Pruebas unitarias de bloqueo de vehículos (Implementado M0)
    integration/
      test_project_boot.gd          # Pruebas de inicialización y desacoplamiento (Implementado M0)
    run_tests.gd                    # Runner headless principal (Implementado M0)
  tools/
    benchmark_sand.gd               # Benchmark headless 10k / 25k / 50k / 100k (Implementado M0)
    capture_evidence.gd             # Captura reproducible de screenshots de laboratorios (Implementado M0)
```

> **Nota sobre directorios reservados:** `scenes/gameplay/`, `scripts/gameplay/`, `scripts/persistence/`, `resources/levels/`, `assets/models/`, `assets/textures/`, `assets/audio/`, `assets/fonts/` mantienen `.gitkeep` mientras corresponden a hitos M1–M9, preservando la arquitectura oficial desde M0.

---

## 3. Flujo de actualización (Fixed Timestep)

```mermaid
flowchart LR
    A["Control / Playground (_process delta)"] --> B["Acumulador de tiempo * speed_scale"]
    B --> C{"acumulador >= fixed_dt?"}
    C -- Sí --> D["SandSimulation.step() (determinista)"]
    D --> C
    C -- No --> E["SandRenderer.sync_texture(sim)"]
    E --> F["TextureRect (GPU upload)"]
```

- La simulación avanza en pasos discretos fijos (`fixed_dt = 1.0 / 60.0` por defecto), multiplicando la acumulación por `speed_scale` (`0.25x` a `2.0x`) y limitando pasos máximos por frame para evitar espirales de muerte en hardware lento.
- En modo pausa (`paused = true`), la simulación no ejecuta ningún `step()`, manteniendo las partículas congeladas sin pérdida ni deriva.

---

## 4. Estrategia de pantalla vertical y *Safe Areas*

- **Resolución lógica:** `720 × 1280` (`viewport_width = 720`, `viewport_height = 1280`).
- **Stretch Mode:** `canvas_items`, **Aspect:** `expand` (evita barras negras en pantallas Android `19.5:9` o `20:9` y preserva nitidez en paneles UI).
- **Orientación:** `portrait` (`display/window/handheld/orientation = "portrait"`).
- **Safe Area:** `AppConfig.apply_safe_area_margins()` consulta `DisplayServer.get_display_safe_area()` y ajusta márgenes de contenedores raíz para no solapar *notches*, cámaras frontales ni gestos inferiores de Android.
