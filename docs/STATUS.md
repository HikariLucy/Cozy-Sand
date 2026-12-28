# Cozy Sand — Estado del Proyecto (`STATUS.md`)

**Última actualización:** 2026-12-28  
**Repositorio oficial:** https://github.com/HikariLucy/Cozy-Sand  
**Rama principal (`main`):** Consolidada con **M0 + M1 + M2 + M3 + M3 Hotfix (`v0.4.1-m3`)** (PRs `#1`, `#2`, `#3` y `#4` integrados conservando el historial completo)  

---

## 1. Estado consolidado en `main` (`v0.4.1-m3`)

| Campo | Valor |
| :--- | :--- |
| **Último hito consolidado en `main`** | **M3 + M3 Hotfix Tráfico (`0.4.1-m3`, `versionCode=5`)** |
| **PRs integrados en `main`** | **PR #1** (`M0`) → **PR #2** (`M1`) → **PR #3** (`M2`) → **PR #4** (`M3 + Hotfix`) |
| **Motor verificado** | Godot `4.8.stable.official.6b1d9928d` (`gl_compatibility`) |
| **Suite headless (`tests/run_tests.gd`)** | **378/378 aserciones (`0` fallos)** |
| **Auditoría intensiva (`tools/stress_test_traffic.gd`)** | **`1.120` simulaciones (`317.021` ticks): `0` colisiones, `0` bloqueos técnicos, `0` reservas huérfanas, `0` errores** |
| **Niveles jugables verificados** | **10 niveles** (*Playa de las Cerezas*, `1–10`, todos con victoria a `0` granos + trampa de derrota) |
| **Postales de Camila** | **2 postales originales** (Nivel 5 y Nivel 10) |
| **GitHub Release Android** | **`v0.4.1-m3` (Pre-release)** — APK + `SHA256SUMS.txt` descargables (validación física en Xiaomi pendiente tras hotfix) |

---

## 2. Próximo paso inmediato

- Crear rama `feat/m4-level-intelligence` desde `main` actualizado e implementar **M4 — Level Intelligence, Editor & Solver** (formato versionado, validador, solver real, analizador de dificultad, editor visual interno, generador asistido, niveles `11–20` *Bosque de las Luciérnagas*, postales #3 y #4, y pre-release `v0.5.0-m4`).
