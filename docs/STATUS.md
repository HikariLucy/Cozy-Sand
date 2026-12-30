# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-30  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito activo (sin merge automático a `main`):** **M7.1 — Campaign Polish & Android Excellence** (`feat/m5-visual-travel-experience`, Draft PR #6, Pre-release **`v0.8.1-m7`**)

---

## 1. Estado actual en `feat/m5-visual-travel-experience` (`v0.8.1-m7`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M7.1 — Campaign Polish & Android Excellence** (**100 % completado** en rama de PR #6; pendiente de auditoría y prueba física Android antes de integrar en `main`) |
| **Versión Android / Tag** | **`0.8.1-m7` (`versionCode=17`)** — Pre-release `v0.8.1-m7` (APK `51,55 MB` + `SHA256SUMS.txt` + Video demo 18 s) |
| **SHA256 APK (`cozy-sand-m71-polish-v0.8.1-debug.apk`)** | `4a419398edcd8491f52720f3c75a7c2bcfa79e34b01e2a36fb44bdf5256fc19a` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **`1.663 / 1.663` aserciones PASS (`0` fallos)** en **16 suites** (incluye `TestM71PolishAndStability` con 101 aserciones) |
| **Auditoría continua de colisiones (30 Hz)** | **`100 / 100` niveles WIN — `50.852` ticks — `0` colisiones (`PASS`)** |
| **Balance de 100 niveles (FASE D)** | Auditoría Monte Carlo de 30 ensayos sobre L16 (`93,3 %`, 2 derrotas reales), L27 (`66,7 %`, 10 derrotas, prof. 6) y L39 (`70,0 %`, 9 derrotas, 4/5 bahías): conservados como respiros cozy; 26 subtítulos con conteos obsoletos corregidos |
| **Optimización de rendimiento (FASE F — Vega 10 `720×1280` solo)** | Pixel Art Estándar **`97,3 FPS`** (`10,28 ms`, p95 `15,81 ms`, **+57 %**) · Alta `2×2` **`56,1–59,0 FPS`** (`16,94–17,81 ms`, **+47–54 %**) · Ultra `3×3` **`68,2 FPS`** (`14,65 ms`, p95 **-55 %**) · 3D Alta **`41,3–51,7 FPS`** (**+53–91 %**) · Mapa 100 scroll **`56,2 FPS`** (p95 **-40 %**) · Memoria **`69,5 MB`** (**-5 MB**) |
| **Arte, Game Feel 2.0 & UX Móvil (FASES B, C, E)** | Superficies Pixel Art Premium artesanales y vistas 16-bit elevadas en Destinos 6–10; micro-rebote al recibir arena y destello 100 % en vehículos; chorros zero-alloc `Packed*Array`; audio ASMR sin saturación (`8000 Hz` con guarda Android); botón **"Ir a mi nivel actual"** en Mapa de Viaje; sugerencia adaptativa de densidad (siempre editable); diálogo de derrota más cálido |
| **Protección de guardado y preparación M8/M9 (FASES G, H)** | Escritura atómica real (`.tmp` → `rename`), recuperación triple (`.json` → `.tmp` → `.bak`), **Respaldo Local Exportar/Importar 100 % offline** en Ajustes y arquitectura desacoplada documentada en `docs/M8-M9-ARCHITECTURE.md` |
| **Validación física Android (`0.8.1-m7`)** | **Pendiente** (`adb devices -l` no detectó teléfono conectado; APK `versionCode=17` instalable sobre `v0.8.0-m7` conservando partidas, ajustes y postales) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `eb87509c13da37ff5c16e2c9d9f20e31ac69ad0f` (PRs `#1`, `#2`, `#3`, `#4` y `#5` integrados preservando historial completo).
- **`feat/m5-visual-travel-experience`:** Draft PR #6 (`--base main`, `MERGEABLE` / `CLEAN`, sin merge automático).
- **GitHub Releases Android (pre-releases descargables, sin GitHub Actions):**
  - `v0.3.0-m2` (`versionCode=3`) → `v0.5.0-m4` (`versionCode=6`) → `v0.6.5-m5` (`versionCode=12`) → `v0.7.2-m5` (`versionCode=15`)
  - `v0.8.0-m7` (`versionCode=16` — Complete Arcade Campaign: 100 niveles, 10 destinos, 20 postales, 10 distintivos)
  - **`v0.8.1-m7`** (`versionCode=17` — **M7.1 Campaign Polish & Android Excellence: +47–57 % FPS GPU, Pixel Art 10 destinos elevado, Game Feel 2.0, guardado atómico + respaldo offline, 1.663/1.663 pruebas**)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos técnicos:** Ninguno.
- **Pendiente de validación humana:** Prueba física en Android de la APK `v0.8.1-m7` por Jesús y Camila + auditoría para autorizar la integración de PR #6 en `main`.
- **Próximos hitos planificados:** **M8 — Rewards, Memories & Progression** y **M9 — Garage Challenge** (hooks documentados en `docs/M8-M9-ARCHITECTURE.md`, sin iniciar hasta aprobación).
