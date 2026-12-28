# Cozy Sand — Roadmap Oficial

Este documento refleja la secuencia oficial de hitos del proyecto. **Ningún hito se inicia antes de auditar y cerrar el anterior.**

---

| Hito | Nombre | Estado | Resumen del alcance |
| :--- | :--- | :--- | :--- |
| **M0** | **Foundation & Technical Playground** | **Aprobado (PR #1 pendiente de merge por propietario)** | Diagnóstico del entorno, documentación completa, arquitectura Godot 4, Granular Physics Playground, Vehicle 3D Technical Playground, pruebas headless (`60/60`), benchmark de partículas, evidencia visual/video, preparación Android y política de sincronización continua. |
| **M1** | **Granular Physics Engine** | **Aprobado (PR #2 pendiente de merge por propietario)** | Motor granular de producción: dirty chunks 16×16, renderizado GPU Dual-R8 (`gl_compatibility`), física gradual + 3 ilustraciones, extracción selectiva por color, laboratorio de 5 recolectores, benchmarks M0 vs M1 (`+64%` a `+83%`), `151/151` pruebas, primera APK debug probada en Xiaomi Android 16 a 60 FPS. |
| **M2** | **Vehicle Puzzle Engine & Playable Vertical Slice** | **Completado — En auditoría (`100%`, PR #3)** | Dirección artística *Cozy Sand Summer*, Camila (3 ilustraciones), menú principal tropical, 3 clases de vehículos 3D con carga de arena, 8 orientaciones, colisión barrida 2D SAT, integración vertical de estación de 5 espacios, 5 niveles originales verificados, victoria/derrota real, Ajustes, SFX procedurales, guardado offline, `247/247` pruebas, benchmarks activos, 15 capturas + 3 capturas Android + 2 videos y APK debug `0.3.0-m2` validada físicamente en Xiaomi `24115RA8EG` (Android 16, Adreno 810). |
| **M3** | **Core Gameplay & Collection Station** | Planificado | Integración total: estación de 5 espacios, flujo arena-vehículo por color y capacidad, condiciones de victoria y derrota (deadlock), bucle completo de partida. |
| **M4** | **Level Intelligence & Solver** | Planificado | Formato definitivo de niveles, herramienta de creación/validación, solver automatizado para garantizar solucionabilidad y dificultad estratégica real (sin "tap al azar"). |
| **M5** | **Cozy Visual Experience** | Planificado | Dirección artística final: modelos 3D estilizados pulidos, shaders suaves, marcos cozy, partículas secundarias, animaciones y UI pastel pulida. |
| **M6** | **ASMR & Audio Experience** | Planificado | Diseño sonoro táctil: caída y succión de arena, clics suaves de vehículos, feedback de bloqueo no punitivo, música ambiental opcional y controles de volumen. |
| **M7** | **Level Campaign** | Planificado | Campaña curada de niveles progresivos, curva de aprendizaje sin fricción, ilustraciones temáticas variadas y pruebas de equilibrio. |
| **M8** | **Player Progression** | Planificado | Guardado local 100% offline, galería de ilustraciones completadas, estadísticas discretas, configuración de accesibilidad y respaldo seguro de datos locales. |
| **M9** | **Android Release** | Planificado | Optimización final en dispositivos Android reales de gama media, empaquetado firmado (APK/AAB local), QA exhaustivo y checklist de publicación sin monetización intrusiva. |

---

## Criterio de transición M0 → M1

Al concluir M0, el trabajo se detiene en la rama `feat/m0-foundation` con informe de auditoría completo (`docs/reports/M0.md`), tablero vivo de estado (`docs/STATUS.md`) y PR en borrador (`#1`), a la espera de revisión antes de iniciar M1.
