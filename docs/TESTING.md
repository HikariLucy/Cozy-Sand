# Cozy Sand — Estrategia de Pruebas y Benchmarks

> **Estado en M0:** Suite automatizada headless y benchmark de partículas implementados y verificables en Windows y Linux sin dependencias externas.

---

## 1. Principios de pruebas

- **Ejecución headless determinista:** toda la suite corre con `godot --headless` en pocos segundos, sin requerir ventana gráfica ni servicios externos.
- **Sin dependencias de terceros:** runner ligero y auto-contenido en GDScript (`tests/run_tests.gd`) con códigos de salida estándar (`0` = éxito, `1` = fallo).
- **Cobertura funcional mínima obligatoria en M0:**
  1. Inicialización del proyecto y carga de recursos/escenas clave.
  2. Gravedad vertical en la simulación granular.
  3. Desplazamiento diagonal al encontrar soporte debajo.
  4. Respeto de límites sólidos (bordes y paredes internas).
  5. Conservación estricta de partículas (cerrado y con drenaje contabilizado).
  6. Pausa y reanudación sin pérdida ni movimiento en pausa.
  7. Reproducibilidad exacta con misma semilla (`rng_seed`) y divergencia controlada con semilla distinta.
  8. Independencia total entre `SandSimulation` (lógica) y `SandRenderer` / nodos visuales.
  9. Detección de bloqueo físico entre vehículos (`VehicleBlocker`).
  10. Movimiento permitido en línea recta cuando la trayectoria está libre.

---

## 2. Comandos reproducibles

### Ejecutar suite de pruebas headless

**Windows (PowerShell):**
```powershell
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd
```

**Linux / macOS:**
```bash
godot --headless --path . --script res://tests/run_tests.gd
```

### Ejecutar benchmark granular (10k, 25k, 50k, 100k partículas)

**Windows (PowerShell):**
```powershell
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --headless --path . --script res://tools/benchmark_sand.gd
```

**Linux / macOS:**
```bash
godot --headless --path . --script res://tools/benchmark_sand.gd
```

> **Advertencia metodológica:** Los benchmarks ejecutados en escritorio (CPU x86_64) miden el presupuesto de CPU de escritorio únicamente y **no deben interpretarse como rendimiento garantizado en Android**. El perfilado real en dispositivo móvil Android se realizará en **M1** y **M9**.

---

## 3. Estructura de pruebas

- `tests/run_tests.gd` — Orquestador `SceneTree` que ejecuta todos los módulos de prueba y emite resumen claro (`151` aserciones en M1).
- `tests/unit/test_sand_simulation.gd` — Suite base M0: gravedad, deslizamiento diagonal, límites sólidos, conservación, pausa/reanudación, semilla determinista y drenaje controlado.
- `tests/unit/test_sand_m1_engine.gd` — Suite M1.1/M1.2: paridad bit a bit *dirty chunks* vs. barrido completo, suspensión y reactivación automática, cruces de fronteras entre chunks, conservación por color y por matiz, contador `state_revision`, `hold_until_extraction` y contrato de solo lectura en `SandRenderer` (`GPU_DUAL_R8`, `GPU_RG8`, `CPU_RGBA8`).
- `tests/unit/test_sand_collectors.gd` — Suite M1.3/M1.4/M1.8: extracción selectiva únicamente del color correcto, imposibilidad de atravesar capas, tope exacto de capacidad con consumo único, múltiples recolectores simultáneos, estado `WAITING_FOR_COLOR`, drenaje completo sin esquinas muertas, integridad inicial de las 3 ilustraciones M1 y pruebas de regresión contra granos duplicados/perdidos/congelados.
- `tests/unit/test_vehicle_blocker.gd` — Trayectoria bloqueada por otro vehículo, trayectoria libre, movimiento rectilíneo permitido, dimensiones diferenciadas (Auto, Minibús, Bus) y colisión con límites.
- `tests/integration/test_project_boot.gd` — Verificación de configuración `720 × 1280`, instanciación sin errores de escenas principales/laboratorios e independencia simulación vs. renderizado.

### Benchmark de fotograma real en ventana GPU (`gl_compatibility`)

```powershell
& "<RUTA_GODOT>\Godot_v4.8-stable_win64_console.exe" --path . --windowed --resolution 450x800 res://tools/benchmark_gui_fps.tscn
```
