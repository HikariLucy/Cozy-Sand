# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con los hitos aprobados **M0 + M1 + M2** (PRs `#1`, `#2` y `#3` integrados conservando el historial completo; Tag y GitHub Release de prueba `v0.3.0-m2`)  
**Hito en auditoría (pendiente de aprobación antes de integrar en `main`):** **M3** en rama `feat/m3-gameplay-refinement` ([PR #4 borrador](https://github.com/HikariLucy/Cozy-Sand/pull/4) con base en `main`)

---

## 1. Estado consolidado en `main`

| Campo | Valor |
| :--- | :--- |
| **Último hito aprobado e integrado en `main`** | **M2 — Vehicle Puzzle Engine & Playable Vertical Slice (`v0.3.0-m2`)** |
| **PRs integrados en `main`** | **PR #1** (`M0`, `d14c87a`) → **PR #2** (`M1`, `3f54dda`) → **PR #3** (`M2`, `19889ea`) |
| **PR pendiente de aprobación por auditoría** | **PR #4** (`M3 — feat/m3-gameplay-refinement`, borrador basado en `main`) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |
| **Suite headless en `main`** | **247/247 aserciones (`0` fallos)** + **5/5 niveles PASS** |
| **Validación Android física (`v0.3.0-m2`)** | **Aprobada en Xiaomi `24115RA8EG`** (Android 16, Adreno 810, `0` errores en `logcat`, 100% offline) |

---

## 2. Funcionalidades activas en `main` (`v0.3.0-m2`)

- **Motor granular M1:** Matriz compacta `PackedByteArray`, *dirty chunks* `16×16`, renderizado GPU Dual-R8 (`gl_compatibility`), caída gradual determinista y extracción selectiva por color sin túneles.
- **Vertical Slice jugable (*Cozy Sand Summer*):** Menú tropical con **Camila** (3 ilustraciones originales), 3 clases de vehículos 3D (*Auto pequeño*, *Minibús*, *Bus largo*) con 8 orientaciones, colisión barrida 2D SAT, estación de 5 espacios, chorros de arena, montículos 3D crecientes, victoria real, derrota estratégica por saturación, 5 niveles originales verificados, Ajustes, SFX procedurales y guardado 100% offline.

---

## 3. Próximo hito en cola

- **M3 (`PR #4`, rama `feat/m3-gameplay-refinement`):** Terminado y documentado en su rama con `362/362` pruebas y `0` colisiones en `12.544` ticks; se integrará en `main` únicamente tras su aprobación explícita en auditoría.
