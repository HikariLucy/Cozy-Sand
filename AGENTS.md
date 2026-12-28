# AGENTS.md — Reglas Permanentes para Agentes de Desarrollo

Este documento define las normas obligatorias para cualquier agente o colaborador técnico que trabaje en **Cozy Sand**.

---

## 1. Identidad del proyecto y alcance

- **Cozy Sand** es un videojuego móvil Android de rompecabezas de estacionamiento + estación de 5 espacios + recolección de arena granular de colores, inspirado en *Sandy Bus: ASMR Masterpiece*.
- **No** convertir el proyecto en un sandbox de dibujo libre ni en un simulador de partículas genérico.
- Respetar estrictamente el **hito activo** del roadmap (`docs/ROADMAP.md`). **No avanzar** al siguiente hito sin aprobación explícita tras auditoría.

## 2. Principios no negociables del producto

- Cero publicidad, cero micropagos, cero vidas limitadas artificialmente.
- Funcionamiento 100% offline con guardado local.
- Orientación vertical (resolución lógica base `720 × 1280`), controles táctiles, adaptación a múltiples relaciones de aspecto y *safe areas*.
- Puzzles estratégicos reales: nunca permitir niveles que se resuelvan tocando vehículos al azar.
- Todo contenido (código, arte, audio, niveles) debe ser original o tener licencias compatibles y documentadas.

## 3. Reglas tecnológicas

- **Motor único:** Godot 4.x estable (actualmente `4.8-stable`). No usar Unity, React, Vite, TypeScript ni webviews/navegadores como motor del juego.
- **Lenguaje:** GDScript con **tipado estático** en todas las variables, parámetros y tipos de retorno (`var x: int`, `func foo(a: float) -> bool:`).
- **Renderizador:** `gl_compatibility` (Compatibility) mientras se priorice compatibilidad Android de gama media.
- **Simulación granular:** Autómata celular 2D sobre estructuras compactas (`PackedByteArray` / `PackedInt32Array`). **Prohibido** crear un nodo `RigidBody2D` o `Sprite2D` por cada grano de arena.
- **Separación estricta de capas:**
  - La lógica pura (`scripts/sand/sand_simulation.gd`, `scripts/vehicles/vehicle_blocker.gd`, futuras reglas de puzzle y solver) **no** debe depender del árbol visual ni de nodos de renderizado, para permitir ejecución determinista y pruebas headless.
  - Los niveles deben vivir como recursos/datos desacoplados del código del motor.
- **Sin dependencias externas injustificadas:** No añadir plugins, addons de terceros ni librerías sin justificación documentada.

## 4. Calidad, rendimiento y honestidad técnica

- **No inventar evidencias, benchmarks, capturas ni resultados de pruebas.** Todo dato reportado debe provenir de ejecuciones reales y reproducibles.
- **No extrapolar rendimiento de escritorio a Android.** Siempre etiquetar explícitamente el hardware y sistema operativo de cada medición.
- Mantener la semilla determinista (`RandomNumberGenerator` con semilla explícita) en toda simulación comprobable por tests.
- Toda funcionalidad crítica nueva debe incluir pruebas automatizadas ejecutables con `godot --headless`.

## 5. Reglas de Git y flujo de trabajo

- **Nunca** ejecutar `git add .` ni `git add -A`. Añadir archivos de forma explícita (`git add <ruta1> <ruta2>`).
- Trabajar siempre en ramas temáticas por hito o funcionalidad (`feat/m0-foundation`, `feat/m1-...`, etc.).
- **Prohibido** hacer `force push`, eliminar ramas o hacer `merge` automático a `main`.
- **Prohibido** activar GitHub Actions (`.github/workflows/`) o usar Codex Cloud sin autorización explícita.
- **Prohibido** subir secretos, contraseñas, certificados, keystores (`*.keystore`, `*.jks`), `export_credentials.cfg`, cachés `.godot/` o binarios compilados (`*.apk`, `*.aab`).
- Commits descriptivos, atómicos y coherentes (formato Conventional Commits: `docs:`, `feat:`, `test:`, `chore:`, `fix:`).

## 6. Reglas de entorno

- **No** instalar herramientas globales ni modificar configuraciones globales del sistema (`PATH`, `git config --global`, registros) sin autorización expresa del propietario.
- Documentar siempre las versiones exactas de herramientas y cualquier bloqueo del entorno en `docs/reports/<HITO>.md`.
