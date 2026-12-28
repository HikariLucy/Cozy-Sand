# Cozy Sand — Roadmap Oficial

Este documento refleja la secuencia oficial de hitos del proyecto. **Cada hito parte desde `main` actualizado en una rama `feat/*` y se integra en `main` únicamente tras auditoría y aprobación explícita.**

---

| Hito | Nombre | Estado | Resumen del alcance |
| :--- | :--- | :--- | :--- |
| **M0** | **Foundation** | **Integrado en `main` (PR #1)** | Diagnóstico del entorno, documentación completa, arquitectura Godot 4, Granular Physics Playground, Vehicle 3D Technical Playground, pruebas headless (`60/60`), benchmark de partículas, evidencia visual/video y preparación Android. |
| **M1** | **Granular Physics** | **Integrado en `main` (PR #2)** | Motor granular de producción: dirty chunks 16×16, renderizado GPU Dual-R8 (`gl_compatibility`), física gradual + 3 ilustraciones, extracción selectiva por color, laboratorio de 5 recolectores, benchmarks M0 vs M1 (`+64%` a `+83%`), `151/151` pruebas y primera APK debug probada en Xiaomi Android 16 a 60 FPS. |
| **M2** | **Vehicle Puzzle & Vertical Slice** | **Integrado en `main` (PR #3 • Tag `v0.3.0-m2`)** | Dirección artística *Cozy Sand Summer*, Camila (3 ilustraciones), menú principal tropical, 3 clases de vehículos 3D con carga de arena, 8 orientaciones, colisión barrida 2D SAT, integración vertical de estación de 5 espacios, 5 niveles originales verificados, victoria/derrota real, Ajustes, SFX procedurales, guardado offline, `247/247` pruebas y APK debug `0.3.0-m2` validada físicamente en Xiaomi `24115RA8EG`. |
| **M3** | **Gameplay Refinement & Journey Foundations** | **En auditoría (PR #4 borrador sobre `main` — pendiente de aprobación)** | Corrección estructural de tránsito y estación *drive-through*, fuente única cromática (`SandColorPalette`), pulido visual + batching `ArrayMesh`, catálogo de 10 destinos (`100` niveles planificados), 10 niveles jugables verificados (*Playa de las Cerezas*), Diario de Camila (2 postales), recompensas idempotentes, `SaveManager` v2, especificación de *Garage Challenge* y `362/362` pruebas. |
| **M4** | **Level Intelligence, Editor & Solver** | Planificado | Formato definitivo de niveles, editor/validador de producción y solucionador automatizado general para garantizar solucionabilidad y dificultad estratégica real antes de escalar a 100 niveles. |
| **M5** | **Visual Experience & Themed Destinations** | Planificado | Dirección artística pulida por destino, ambientaciones temáticas diferenciadas, partículas ambientales sutiles y acabados visuales móviles de gama comercial. |
| **M6** | **ASMR & Audio** | Planificado | Diseño sonoro táctil ASMR: caída y succión granular orgánica, efectos de vehículos, feedback no punitivo de bloqueo, ambientación sonora por destino y música original opcional. |
| **M7** | **Arcade Campaign — 100 niveles** | Planificado | Construcción y validación mediante el solver de M4 de los 100 niveles completos distribuidos en los 10 destinos temáticos (10 niveles por destino) y sus 20 postales narrativas de Camila. |
| **M8** | **Rewards, Memories & Progression** | Planificado | Expansión del diario de recuerdos, logros y estadísticas de campaña, recompensas cosméticas 100% gratuitas ganadas jugando y respaldo local robusto. |
| **M9** | **Garage Challenge** | Planificado | Modo secundario independiente de rompecabezas de vehículos deslizantes en eje propio: tablero con obstáculos, salida de vehículo especial, contador de movimientos, 3 medallas por eficiencia, pistas gratuitas y solver automático. |
| **M10** | **Android Release** | Planificado | Optimización final en dispositivos Android reales de gama media y alta, empaquetado firmado (APK/AAB local), QA exhaustivo de campaña completa y checklist de publicación 100% offline sin publicidad ni micropagos. |
