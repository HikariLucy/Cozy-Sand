# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-30  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Hito anterior en auditoría (Draft PR #6):** **M7.1 — Campaign Polish & Android Excellence** (`feat/m5-visual-travel-experience`, Pre-release `v0.8.1-m7`, `versionCode=17`)  
**Hito activo (PR apilado, sin merge automático):** **M8 — Rewards, Memories & Progression** (`feat/m8-rewards-memories-progression`, Draft PR #7 sobre PR #6, Pre-release **`v0.9.0-m8`**)

---

## 1. Estado actual en `feat/m8-rewards-memories-progression` (`v0.9.0-m8`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M8 — Rewards, Memories & Progression** (**100 % completado** en rama apilada de Draft PR #7; pendiente de auditoría y validación física Android antes de integrar PR #6 y PR #7) |
| **Versión Android / Tag** | **`0.9.0-m8` (`versionCode=18`)** — Pre-release `v0.9.0-m8` (APK `51,66 MiB` + `SHA256SUMS.txt` + Video demo 60 s) |
| **SHA256 APK (`cozy-sand-m8-rewards-progression-v0.9.0-debug.apk`)** | `738578bf25d9c20cae1986cc2fc4016724b82b4e1803e9c37c2dac0228dc8a5b` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Suite headless (`tests/run_tests.gd`)** | **`1.893 / 1.893` aserciones PASS (`0` fallos)** en **17 suites** (incluye `TestM8RewardsProgression` con 230 aserciones) |
| **Auditoría continua de colisiones (30 Hz)** | **`100 / 100` niveles WIN — `50.852` ticks — `0` colisiones (`PASS`)** |
| **Sistema de Progresión y XP (FASES A–B)** | 8 módulos desacoplados en `scripts/progression/`; perfil de Camila con **50 niveles (`47.480 XP`)** y 18 niveles de hito; simulación reproducible (`tools/simulate_m8_progression.gd`): 100 niveles → `41.980 XP` (Nv. 47, `42/44` logros, `49/50` cosméticos); `+32` replays (`~48 min`) → Nv. 50 y `100 %` colección (`0` inalcanzables) |
| **Logros y Cosméticos 100 % Gratuitos (FASES C–D)** | **44 logros originales** en 5 categorías (incluye `4` secretos discretos y normalización de arena `1×1 / 2×2 / 3×3`); **55 cosméticos originales** (`5` por defecto + `50` desbloqueables: `12` marcos, `12` vehículos 2D+3D, `8` estelas, `8` celebraciones, `15` títulos) en **5 colecciones temáticas** — cero anuncios, cero IAP, cero lootboxes, cero ventajas jugables |
| **UI, Vestidor y Recuerdos (FASES E–H)** | **Vestidor Interactivo** a pantalla completa con diorama en vivo y vista previa sin efectos colaterales; **Álbum de 5 pestañas** (*Mi viaje*, *Postales*, *Logros*, *Colecciones*, *Estadísticas*) preservando las 20 postales originales; toast discreto agrupado; ceremonia retroactiva *"Los recuerdos de tu viaje"* |
| **Guardado `SaveManager` v3 (FASE I)** | Migración automática e idempotente **v1/v2 → v3** (otorga solo hitos demostrables sin fabricar estadísticas), escritura atómica `.tmp → rename`, recuperación triple `.json → .tmp → .bak`, respaldo local offline y bloque `garage_challenge` preservado para M9 |
| **Rendimiento controlado (Vega 10 `720×1280` solo, sin extrapolar a Android)** | Pixel Art Estándar **`95,2 FPS`** (`10,51 ms`, p95 `15,87 ms`) · Alta `2×2` **`83,8 FPS`** (`11,93 ms`) · Ultra `3×3` **`73,9 FPS`** (`13,52 ms`) · Cambio frío 10 destinos **`318,2 ms`** · Scroll Mapa 100 **`57,9 FPS`** (p95 `44,45 ms`) · Memoria **`71,8 MB`** · Sim pura CPU `1,97 / 9,35 / 23,28 ms` (cero regresión vs M7.1) |
| **Validación física Android (`0.9.0-m8`)** | **Pendiente** (`adb devices -l` no detectó teléfono conectado; APK `versionCode=18` firmada v2+v3 e instalable sobre `v0.8.1-m7` conservando progreso y migrando a v3 automáticamente) |

---

## 2. Estado de ramas, PRs y Releases

- **`main`:** `eb87509c13da37ff5c16e2c9d9f20e31ac69ad0f` (PRs `#1`, `#2`, `#3`, `#4` y `#5` integrados preservando historial completo).
- **`feat/m5-visual-travel-experience`:** Draft PR #6 (`--base main`, M5 + M6 + M7 + M7.1, `MERGEABLE`, sin merge automático).
- **`feat/m8-rewards-memories-progression`:** Draft PR #7 (`--base feat/m5-visual-travel-experience`, M8 apilado sobre PR #6, sin merge automático).
- **GitHub Releases Android (pre-releases descargables, sin GitHub Actions):**
  - `v0.3.0-m2` (`versionCode=3`) → `v0.5.0-m4` (`versionCode=6`) → `v0.6.5-m5` (`versionCode=12`) → `v0.7.2-m5` (`versionCode=15`)
  - `v0.8.0-m7` (`versionCode=16` — Complete Arcade Campaign: 100 niveles, 10 destinos, 20 postales, 10 distintivos)
  - `v0.8.1-m7` (`versionCode=17` — M7.1 Campaign Polish & Android Excellence)
  - **`v0.9.0-m8`** (`versionCode=18` — **M8 Rewards, Memories & Progression: 50 niveles de XP, 44 logros, 55 cosméticos 100 % gratuitos 2D+3D, Vestidor interactivo, Álbum de 5 pestañas, `SaveManager` v3 con migración retroactiva, 1.893/1.893 pruebas**)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos técnicos:** Ninguno.
- **Pendiente de validación humana:** Prueba física en Android de la APK `v0.9.0-m8` (actualizando sobre una partida existente para comprobar en vivo la ceremonia *"Los recuerdos de tu viaje"* y el Vestidor táctil) + auditoría para autorizar la integración ordenada de PR #6 y PR #7 en `main`.
- **Próximo hito planificado:** **M9 — Garage Challenge** (especificación en `docs/GARAGE-CHALLENGE.md` y hooks en `docs/M8-M9-ARCHITECTURE.md`, sin iniciar hasta aprobación).
