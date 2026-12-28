# Cozy Sand — Roadmap Oficial

Este documento refleja la secuencia oficial de hitos del proyecto (actualizada en M3). **Ningún hito se inicia antes de auditar y cerrar el anterior.**

---

| Hito | Nombre | Estado | Resumen del alcance |
| :--- | :--- | :--- | :--- |
| **M0** | **Foundation** | **Aprobado (PR #1 pendiente de merge por propietario)** | Diagnóstico del entorno, documentación completa, arquitectura Godot 4, Granular Physics Playground, Vehicle 3D Technical Playground, pruebas headless (`60/60`), benchmark de partículas, evidencia visual/video, preparación Android y política de sincronización continua. |
| **M1** | **Granular Physics** | **Aprobado (PR #2 pendiente de merge por propietario)** | Motor granular de producción: dirty chunks 16×16, renderizado GPU Dual-R8 (`gl_compatibility`), física gradual + 3 ilustraciones, extracción selectiva por color, laboratorio de 5 recolectores, benchmarks M0 vs M1 (`+64%` a `+83%`), `151/151` pruebas, primera APK debug probada en Xiaomi Android 16 a 60 FPS. |
| **M2** | **Vehicle Puzzle & Vertical Slice** | **Aprobado con refinamientos para M3 (PR #3 pendiente de merge)** | Dirección artística *Cozy Sand Summer*, Camila (3 ilustraciones), menú principal tropical, 3 clases de vehículos 3D con carga de arena, 8 orientaciones, colisión barrida 2D SAT, integración vertical de estación de 5 espacios, 5 niveles originales verificados, victoria/derrota real, Ajustes, SFX procedurales, guardado offline, `247/247` pruebas y APK debug `0.3.0-m2` validada físicamente en Xiaomi `24115RA8EG`. |
| **M3** | **Gameplay Refinement & Journey Foundations** | **Completado — En auditoría (`100%`, PR #4)** | Resolución estructural de colisiones en carretera y estación *drive-through* (`0` colisiones en `12.544` ticks continuos), fuente única cromática (`SandColorPalette`) con materiales 3D compartidos y comparativa antes/después, pulido visual de cuadro/estación/estacionamiento/animaciones/UX, catálogo de 10 destinos (`100` niveles planificados), 10 niveles jugables y verificados (*Playa de las Cerezas*), diario de viaje de Camila (2 postales + galería sin spoilers), recompensas idempotentes, `SaveManager` v2 con migración M2, especificación de *Garage Challenge*, `362/362` pruebas, benchmarks activos, evidencias + video y APK debug `0.4.0-m3`. |
| **M4** | **Level Intelligence, Editor & Solver** | Planificado | Formato definitivo de niveles, editor/validador de producción y solucionador automatizado general para garantizar solucionabilidad, evitar niveles de "tap al azar" y calibrar dificultad estratégica antes de escalar a 100 niveles. |
| **M5** | **Visual Experience & Themed Destinations** | Planificado | Consolidación de meshes 3D (`ArrayMesh`), dirección artística pulida por destino, ambientaciones temáticas diferenciadas, partículas ambientales sutiles y acabados visuales móviles de gama comercial. |
| **M6** | **ASMR & Audio** | Planificado | Diseño sonoro táctil ASMR: caída y succión granular orgánica, efectos de vehículos, feedback no punitivo de bloqueo, ambientación sonora por destino y música original opcional. |
| **M7** | **Arcade Campaign — 100 niveles** | Planificado | Construcción y validación mediante el solver de M4 de los 100 niveles completos distribuidos en los 10 destinos temáticos (10 niveles por destino) y sus 20 postales narrativas de Camila. |
| **M8** | **Rewards, Memories & Progression** | Planificado | Expansión del diario de recuerdos, logros y estadísticas de campaña, recompensas cosméticas 100% gratuitas ganadas jugando (variantes de vehículos/decoración sin monetización ni ventajas jugables) y respaldo local robusto. |
| **M9** | **Garage Challenge** | Planificado | Modo secundario independiente de rompecabezas de vehículos deslizantes en eje propio: tablero con obstáculos, salida de vehículo especial, contador de movimientos, 3 medallas por eficiencia, pistas gratuitas y solver automático (ver `docs/GARAGE-CHALLENGE.md`). |
| **M10** | **Android Release** | Planificado | Optimización final en dispositivos Android reales de gama media y alta, empaquetado firmado (APK/AAB local), QA exhaustivo de campaña completa y checklist de publicación 100% offline sin publicidad ni micropagos. |

---

## Política de transición entre hitos

Al concluir cada hito, el desarrollo se detiene en su rama temática (`feat/mX-...`) con informe de auditoría completo (`docs/reports/MX.md`), tablero vivo actualizado (`docs/STATUS.md`), evidencias verificables y PR en borrador, a la espera de auditoría y autorización expresa antes de avanzar al siguiente hito.
