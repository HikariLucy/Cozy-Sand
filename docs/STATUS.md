# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2027-01-01  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix + M4 (`eb87509`)**  
**Cadena de Draft PRs apilados (sin merge automático):**
- PR #6 (`feat/m5-visual-travel-experience` → `main`): M5 + M6 + M7 + M7.1 (`v0.8.1-m7`)
- PR #7 (`feat/m8-rewards-memories-progression` → PR #6): M8 (`v0.9.0-m8`)
- **PR #8 (`feat/m9-garage-challenge` → PR #7):** **M9 — Garage Challenge & The Cozy Garage Collection (`v0.10.0-m9`, ACTIVO)**

---

## 1. Estado actual en `feat/m9-garage-challenge` (`v0.10.0-m9`)

| Campo | Valor |
| :--- | :--- |
| **Hito actual** | **M9 — Garage Challenge & The Cozy Garage Collection** (**100 % completado** en rama apilada de Draft PR #8; pendiente de auditoría y prueba física Android antes de integrar en cadena) |
| **Versión Android / Tag** | **`0.10.0-m9` (`versionCode=19`)** — Pre-release `v0.10.0-m9` (APK `51,85 MiB` + `SHA256SUMS.txt` + Video demo 75 s + Catálogo 100 niveles) |
| **SHA256 APK (`cozy-sand-m9-garage-challenge-v0.10.0-debug.apk`)** | `f2292b6054846a0e01effd75111bbf7e29ed484940d979fc6363a5138027c2e6` |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`, GDScript tipado estático) |
| **Total de niveles jugables** | **`200` niveles** (`100` Aventura de Arena + **`100` El Garaje de Camila** en los 10 destinos temáticos) |
| **Auditoría 100 niveles Garaje (`tools/audit_garage_levels.gd`)** | **`100 / 100` PASS (`0` fallos)** · Coincidencia BFS vs A* **`100 / 100`** · Firmas únicas **`100 / 100`** · Óptimos `2–30` (`G100=30`) · Pistas estado intermedio **`38,87 ms`** prom. |
| **Suite headless (`tests/run_tests.gd`)** | **`2.032 / 2.032` aserciones PASS (`0` fallos)** en **18 suites** (incluye `TestM9GarageChallenge`) |
| **Auditoría tráfico Arcade (30 Hz)** | **`100 / 100` niveles WIN — `50.852` ticks — `0` colisiones (`PASS`)** |
| **Progresión y Cosméticos M8 + M9** | **65 niveles XP** (`1–50` intactos + extensión `51–65`), **64 logros** (`44` M8 + `20` Garaje), **67 cosméticos 100 % gratuitos** (`55` M8 + `11` Autos de Camila + título *«La gran viajera»*) en **6 colecciones** |
| **Rendimiento controlado Garaje (Vega 10 `720×1280` solo)** | `6×6` Pixel Art **`292,9 FPS`** (`3,41 ms`) · `7×7` Pixel Art **`246,4 FPS`** (`4,06 ms`) · `7×7` Miniatura 3D **`172,2 FPS`** (`5,81 ms`) · Cambio 10 destinos **`45,91 ms`** · Memoria **`74,5 MB`** (fuga `8×`: `+0,03 MB`) |
| **Validación física Android (`0.10.0-m9`)** | **VALIDACIÓN FÍSICA ANDROID PENDIENTE** (`adb devices -l` sin dispositivo conectado; APK `versionCode=19` firmada con mismo certificado que M8 para actualización directa) |

---

## 2. Releases Android Publicadas (sin GitHub Actions)

- `v0.3.0-m2` (`versionCode=3`) → `v0.5.0-m4` (`versionCode=6`) → `v0.6.5-m5` (`versionCode=12`) → `v0.7.2-m5` (`versionCode=15`)
- `v0.8.0-m7` (`versionCode=16`) → `v0.8.1-m7` (`versionCode=17`) → `v0.9.0-m8` (`versionCode=18`)
- **`v0.10.0-m9`** (`versionCode=19` — **M9 Garage Challenge: 100 nuevos desafíos deslizantes = 200 niveles totales, solver exacto BFS+A*, pistas 3 etapas, 11 autos de Camila, 20 logros, Nv. 65**)

---

## 3. Bloqueos y próximos pasos

- **Bloqueos técnicos:** Ninguno.
- **Pendiente de validación humana:** Prueba física en Android de la APK `v0.10.0-m9` por Jesús y Camila + auditoría para autorizar la integración ordenada de PR #6 → PR #7 → PR #8 en `main`.
- **M10 — [Sand Adventure Reborn](M10-SAND-ADVENTURE-REBORN.md)** · Diseño documentado, implementación 0 %. Siguiente trabajo: M10.0, medir la versión M9 y preparar métricas locales. [Informe y comprobaciones](reports/M10.md).
- **Decisión pendiente tras el piloto** · Probar 12 niveles en Android con Camila antes de aplicar la variante elegida a los 100 niveles de Arena.
- **M11 — Android Release** · QA físico integral de los 200 niveles, firma de publicación offline y checklist final.

## Dirección artística M10.UI (2027-01-02)

Jesús seleccionó el estilo B — Diorama de miniaturas. [Guía visual](M10-UI-VISUAL-RENAISSANCE.md) y dos referencias artísticas originales disponibles. Implementación visual pendiente. El PR #10 contiene código de M10.0–M10.5 a fecha de corte `1f06916`; las evidencias y la APK M10.6 siguen pendientes de verificación. La rama documental de diseño no certifica nuevos resultados de pruebas ni altera código de juego.
