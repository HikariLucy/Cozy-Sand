# M10 — Sand Adventure Reborn

**Especificación de diseño e implementación · 2027-01-01 · Base M9 `1968d36`**

Camila disfruta Arena y pide decisiones más difíciles. En cada tramo debería poder anticipar una caída, arriesgar una plaza para desbloquear otra salida y entender por qué su secuencia funcionó. La pregunta de la prueba es si elige otra partida por iniciativa propia y sabe qué intentar tras perder.

## Alcance y compatibilidad

- Godot 4.8, GDScript tipado, Android vertical, táctil, pixel art y miniatura 3D. Mantener cinco plazas, física granular, vehículos direccionales, perfil y aspecto de Camila. Arte, audio, mapas y recorridos originales. Juego offline, gratuito, sin anuncios, vidas limitadas ni compras.
- Arena conserva sus 100 identificadores, destinos, postales, desbloqueos, XP, logros, cosméticos y partidas anteriores. Garaje conserva sus 100 tableros, solver, medallas, pistas, deshacer y reanudación. La posible edición independiente se evalúa fuera de M10.
- Mantener la estación fija de M9 como control y predeterminada durante el piloto. Aislar los 12 casos en recursos y perfiles de prueba, seleccionables en una compilación de evaluación por una ruta de juego sencilla. Excluir herramientas internas del menú público. El piloto debe poder eliminarse sin afectar guardados ni conceder recompensas de campaña.
- Conservar el formato anterior al leer niveles sin versión de reglas. Asociar cada solución y repetición a versión, semilla, densidad y reglas. Respetar sesiones antiguas con su versión hasta terminar. Migraciones aditivas, idempotentes y probadas con copias. Evitar recompensas dobles al repetir, deshacer o restaurar.

## M10.0 · Medir la experiencia actual

1. Registrar SHA, motor, plataforma, configuración, densidad y semilla. Ejecutar la suite, auditoría de tráfico y Garaje según [informe](reports/M10.md). Reproducir las soluciones de los 100 niveles de Arena en la sesión real y contrastar con el catálogo M7. Conservar los datos históricos y generar resultados nuevos por separado.
2. Extender `scripts/progression/stats_recorder.gd` y el observador existente. Mantener acumuladores en RAM, reloj de simulación para reglas y tiempo activo sin pausas para experiencia. Guardar localmente al terminar o abandonar, con exportación de prueba y sin red, datos personales ni escrituras por grano.
3. Registrar modo, nivel, variante, intento, primer toque válido, duración, salidas, toques bloqueados por causa, ocupación máxima, segundos a 4/5 y 5/5, tiempo hasta recuperar plaza, intervalos sin extracción, esperas por color, cadenas, pistas, reinicios, resultado y repetición voluntaria. Distinguir cierre, pausa, derrota y victoria. Separar espera obligatoria sin acciones de tiempo pensando con movimientos disponibles.
4. Medir por separado reserva, llegada, primer grano, último grano y plaza reutilizable. Contar ocupación desde reserva hasta liberación física. Una recuperación comienza al entrar en 5/5 y termina al volver a tener plaza. Medir su mediana y p95, reportar casos censurados al abandonar. Registrar distribuciones por nivel, mundo y perfil.
5. Probar pausa/reanudación, salida, reintento, tráfico simultáneo, rechazos, cierre de intento único, perfiles antiguos y coste de instrumentación. La misma repetición con medición activada y desactivada debe dar idéntico resultado jugable. Publicar línea base antes de cambiar el balance.

## M10.1–2 · Paseo de las Mareas y extracción localizada

Extraer la estrategia de recolección en la lógica pura de `PuzzleSession` y `SandSimulation`. Compartir reglas con el solver. La vista representa el estado de simulación. Mantener la ruta fija y añadir un recorrido original continuo de ida con retorno visible. Reservar una plaza al aceptar un toque, mantenerla durante cada vuelta y liberarla una vez despejada la salida física. Rechazar el sexto vehículo, impedir adelantamientos que solapen vehículos y conservar el orden determinista.

| Hipótesis inicial | Auto | Minibús | Bus largo |
|---|---:|---:|---:|
| Radio local sobre el ancho interior | 6–9 % | 9–13 % | 13–17 % |
| Capacidad relativa | Baja | Media | Alta |

- Probar pasadas de 3,5–5 s. Escalar radio, caudal y capacidad según densidad. Respetar el presupuesto de granos por color y el remanente de cada vehículo. Barrer todo el trayecto entre ticks para evitar saltos. Recoger solo granos expuestos en la base dentro de la zona activa, sin atravesar otras capas.
- Para solapamientos resolver cada grano una sola vez. Probar prioridad por menor capacidad restante dentro de cada color y desempate estable por orden de llegada e ID. Verificar con tres recolectores de colores intercalados. Conservar masa por color en cada tick y al terminar.
- Una vuelta sin carga puede ser recuperable. Con cinco plazas y arena en movimiento, impedir derrotas prematuras. Detectar un bloqueo mediante ausencia de movimientos legales, tránsito resuelto y prueba de inaccesibilidad durante un ciclo completo estabilizado o estado determinista repetido que incluya fase, arena, cargas y cola. Un temporizador solo activa diagnóstico. Distinguir atasco técnico de derrota.
- Ensayar aceleración opcional ×1,75 durante espera obligatoria. Ejecutar más pasos fijos, conservar decisiones y procesar todos los eventos. Volver a velocidad normal al abrirse una plaza. El jugador debe poder ganar planificando el orden sin precisión de milisegundos.
- Casos mínimos de regresión: 5/5 recuperable, base sellada, último grano al borde, entrada y liberación simultáneas, dos cargas del mismo color, retorno sin carga, pausa a media vuelta y repetición a 30/60/120 FPS con entradas por tick idénticas.

## M10.3 · Respuesta al toque, arena y sonido

| Momento | Respuesta y comprobación |
|---|---|
| Toque válido | Compresión breve, salida elástica, estela y sonido sincronizados. Comparar M9 (280–450 ms) con objetivo 220–380 ms, velocidades 48–90 y aceleración 480 en trayectos despejados. Mantener subpasos y distancias de seguridad. |
| Toque rechazado | Si hay obstáculo, señalar la pieza que bloquea. Con estación llena, pulsar el contador y mostrar qué plaza progresa. Tratar por separado la plaza en liberación. |
| Recolección | Depresión visible en la arena, chorro desde los granos realmente extraídos, avalancha, indicador de carga y asentamiento al llegar. Conservar el porcentaje durante la espera con icono de reloj. |
| Presión | A 4/5 destacar la última plaza. A 5/5 diferenciar recolección activa, espera recuperable y bloqueo demostrado. Añadir forma o icono además del color. |
| Cadena | Un evento por vehículo completo. Escalar destello, estela, estrellas, onda y celebración de Camila de 1 a 5. Mantener visibles vehículos, arena y toques. |
| Derrota | Explicar el color accesible o el bloqueo identificado por la simulación. Reintento en un toque, pista opcional y mapa. Si falta evidencia, usar un mensaje general. |

Centralizar en `GameFeelConfig` la ventana de combo. M9 usa 3.200 ms en `game_level.gd` y 2.600 ms en `stats_recorder.gd`. Probar primero 3.200 ms y un único cálculo por evento para vista, estadísticas y logros. Cubrir primer evento, umbral ±1 ms, eventos simultáneos y pausa. Mantener logros ya obtenidos.

Mezclar flujo de arena según caudal real, vehículos por tamaño y señales originales de cadena con variación leve y límite de voces. Reducir el ambiente durante grandes caídas. Probar pulsos de 10–15 ms al seleccionar, 25–35 ms al chocar, 20–25 ms al completar y dos pulsos breves en cadena triple. Limitar repeticiones y respetar ajustes de sonido, música y vibración. Comparar sobre el teléfono con y sin efectos.

## M10.4 · Dificultad que distinga estrategias

Revisar `scripts/solver/difficulty_analyzer.gd`, `puzzle_solver.gd`, `scripts/tools/level_generator.gd` y `tools/generate_m7_campaign_block.gd`. Guardar por separado solución verificada, victoria por política, tiempo de búsqueda y casos inconclusos. Una solución almacenada únicamente acredita resolubilidad tras reproducirla. Mantener la puntuación histórica versionada para comparar.

| Política | Información y decisión |
|---|---|
| Aleatoria | Elige entre salidas legales con semilla registrada. |
| Principiante | Prefiere colores abundantes en el dibujo visible. |
| Intermedia | Prioriza colores de la base y capacidad que puede completar ahora. |
| Avanzada | Evalúa desbloqueos, reserva una plaza y anticipa 2–3 acciones. |
| Experta | Busca secuencias futuras con presupuesto de nodos y tiempo explícitos. |

Usar semillas comunes, desempates y ritmos reproducibles. Empezar con 30 ensayos por política estocástica y candidato piloto, ampliar a 100 para finalistas con resultados ambiguos. Reportar muestras e incertidumbre. Para políticas deterministas variar únicamente condiciones definidas y agrupar las repeticiones idénticas. El solver exacto de Garaje permanece independiente.

- Medir la proporción de jugadas legales que conservan una ruta ganadora, profundidad de preparación, sacrificios de plaza, opciones tentadoras que fallan, rescates 5/5, tiempo pasivo y cadenas. Una búsqueda agotada es inconclusa. Evaluar varias rutas y validar las secuencias finalistas en `PuzzleSession` con las reglas reales.
- La clave de búsqueda dinámica debe incluir fase de circulación, capacidades, posiciones, arena y estado futuro relevante. Guardar acciones y ticks de espera. Probar variación del momento de toque y descartar soluciones frágiles. Exigir al menos dos rutas ganadoras de orden diferente en los retos abiertos del piloto.
- Calibrar con jugadores reales. Seleccionar por diferencia entre perfiles intermedio y avanzado, coste de error comprensible y recuperación. El agotamiento de reintentos del generador produce un rechazo documentado o revisión manual. Evitar relajar silenciosamente los límites.

## M10.5–6 · Doce niveles de evaluación y prueba Android

Construir cuatro familias originales con tres variantes cada una. A usa estación fija y diseño estratégico. B mantiene tablero, colores, capacidades, semilla y presentación de A y cambia a recorrido dinámico. C parte de B y aumenta la profundidad de los bloqueos. Comparar A/B para aislar el recorrido y B/C para estimar el efecto de la planificación. Documentar cualquier diferencia imprescindible.

| Familia | A / B / C | Decisión que debe poder explicar el jugador |
|---|---|---|
| Jardín de lluvia | A1 / B1 / C1 | Gastar una plaza en un color enterrado para liberar dos salidas útiles. |
| Faro de caramelo | A2 / B2 / C2 | Elegir auto o bus del mismo color según la arena que puede llenar uno ahora. |
| Biblioteca de mareas | A3 / B3 / C3 | Preparar una cascada de tres colores y recuperar varias plazas al caer la base. |
| Huerto de estrellas | A4 / B4 / C4 | Reservar la quinta plaza o usarla para una salida diagonal con dos rutas ganadoras. |

Entregar APK de prueba local según [Android](ANDROID-BUILD.md), hash, instrucciones, capturas y trazas reproducibles. Usar perfil aislado. Alternar el orden de variantes entre personas y familias, evitar repetir inmediatamente el mismo dibujo y ocultar la hipótesis. Permitir descansos. Registrar por separado resultados de Camila y de otras personas.

Preguntar después de jugar «¿Qué cambiarías en el próximo intento?», «¿En qué momento sentiste que lo resolviste?» y «¿Cuál repetirías?». Anotar elección libre, tensión, claridad y satisfacción de 1 a 5, esperas y errores de control. Contrastar con M9. Una preferencia individual guía esta edición personal. Registrar tamaño de muestra y dudas.

**Decisión antes de M10.7.** Presentar A/B/C con resultados reales. Priorizar la variante que Camila quiera repetir, pueda explicar y controle con precisión. Si B no aporta satisfacción, conservar la estación fija y trasladar los mejores tableros. Si hay esperas o pérdidas incomprensibles, corregir y repetir el piloto. Esperar la elección de Jesús con la prueba de Camila antes de sustituir la campaña.

## M10.7 · Campaña de 100 niveles

Bandas experimentales tras recalibrar la escala. El tamaño se limita por legibilidad táctil y rendimiento. La profundidad cuenta jugadas previas a una consecuencia, no segundos esperando.

| Mundo | Puntos | Vehículos orientativos | Preparación |
|---|---:|---:|---:|
| 1 | 25–40 | 10–18 | 1 |
| 2 | 35–48 | 14–22 | 1–2 |
| 3 | 42–55 | 16–24 | 2 |
| 4 | 48–60 | 18–26 | 2–3 |
| 5 | 52–65 | 20–28 | 3 |
| 6 | 58–70 | 22–30 | 3–4 |
| 7 | 62–75 | 24–32 | 3–5 |
| 8 | 67–80 | 26–34 | 4–5 |
| 9 | 72–85 | 28–38 | 4–6 |
| 10 | 78–95 | 30–44 | 5–7 |

Cada decena introduce, enseña y aplica una situación en 1–3. El 4 ofrece descanso, el 5 una postal, 6–7 combinan reglas, 8 favorece una gran caída, 9 exige planificación y 10 cierra el mundo. Revisar especialmente 12, 26, 39, 67, 99 y 100. Comparar cada bloque antes de publicar el siguiente.

Objetivos de victoria humana al primer intento para ajustar con datos: tutorial 90–100 %, inicio 75–90 %, tramo medio 50–70 %, avanzado 30–55 % y experto 15–35 %. Separar primeras partidas de repeticiones. Nunca forzar derrotas ni modificar las reglas durante el intento.

## M10.8 · Personalidad, ayudas y recuerdos

Camila saluda, observa la última plaza, reacciona a una avalancha, aplaude cadenas y celebra el cierre de mundo. Ofrecer animaciones breves, omitibles y compatibles con el vestuario. Diseñar recuerdos originales de biblioteca, aula, playa o viaje familiar conservando las postales anteriores. Mantener las pistas opcionales y escalonadas desde identificar el bloqueo hasta sugerir una salida verificada.

Evaluar aparte deshacer una liberación mediante instantánea acotada de la simulación y restauración determinista, incluyendo eventos y progreso sin duplicación. Medir memoria antes de activarlo. Evaluar vehículos sorpresa solo si la revelación es predecible y permite resolver con información visible. Ambos experimentos quedan fuera de la comparación A/B/C inicial.

## M10.9 · Cierre

- Reproducir 100/100 niveles de Arena con densidades 1×, 2× y 3×, solución legal, conservación exacta por color, cero colisiones, reservas huérfanas y bloqueos técnicos. Auditar 100/100 de Garaje, guardados previos, XP, medallas, colección y reanudación. Comprobar Pixel Art y Miniatura 3D.
- En Android medir cuadro p50/p95, memoria, latencia táctil, reinicio y esperas. Objetivos iniciales en Xiaomi 24115RA8EG a densidad 2×: 60 FPS, respuesta visual menor a 80 ms, reintento menor a 1 s y espera obligatoria sin progreso perceptible menor a 4 s. Registrar condiciones, método y excepciones. La espera objetivo nunca determina una derrota.
- Documentar herramientas, comandos, resultados, fallos y evidencia real en [informe M10](reports/M10.md). Mantener separadas pruebas de escritorio, simulaciones y observaciones físicas. Actualizar estado, roadmap y README. La integración y la publicación firmada siguen el flujo de AGENTS.md y M11.

## Enlace con M10.UI — Visual Renaissance

Jesús aprobó el estilo B de dirección artística para mejorar la experiencia móvil: [Diorama de miniaturas](M10-UI-VISUAL-RENAISSANCE.md). Se desarrollará como perfil experimental, con la misma presentación en las variantes de mecánica A/B/C cuando se realice una comparación controlada. Se plantea convertirlo en presentación principal tras prueba física, conservando inicialmente compatibilidad de guardados, recursos y lógica. El concepto no modifica las metas de M10.0–M10.6 ni sustituye las evidencias pendientes.
