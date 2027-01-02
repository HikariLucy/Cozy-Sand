# M10.UI — Visual Renaissance · Diorama de miniaturas

**Dirección artística B elegida por Jesús · 2027-01-02**  
**Estado:** concepto visual e instrucciones de producción. Pendiente de implementación y prueba física.  
**Base de referencia:** `feat/m10-sand-adventure-reborn` (`1f06916`).

La estética de Cozy Sand evoluciona hacia miniaturas 2.5D hechas con materiales cálidos y escenarios costeros de madera, arena y vegetación. El tablero se percibe como una pieza de juego artesanal. Los 10 destinos compartirán el lenguaje visual y se distinguirán por sus paisajes y objetos decorativos. El estilo B de arte es independiente de las variantes A/B/C de física del piloto M10.

## Referencias visuales originales

| Concepto | Propósito |
|---|---|
| [Partida de Arena · diorama costero](art/visual-renaissance/arena-diorama.webp) | Composición vertical, jerarquía, materialidad, vehículos y entorno. |
| [Familia inicial de vehículos](art/visual-renaissance/vehicle-family.webp) | Coherencia formal, tres tamaños, material esmaltado y escala relativa. |

Generados con ImageGen de ChatGPT para este proyecto. Son imágenes de referencia y no constituyen tableros solucionables, modelos GLB ni sprites de producción. Los indicadores, distribución exacta, direcciones, números y proporciones del concepto son ilustrativos. El tablero definitivo deriva exclusivamente de los recursos de nivel y estado lógico de Cozy Sand.

## 1. Identidad visual

- Miniaturas de resina esmaltada y madera natural. Cantos suaves, sombras de contacto discretas, luz cálida difusa, texturas delicadas y detalles seleccionados.
- Fondo principal marfil o arena, madera miel, colores marinos y vegetación suave. Rosa cereza como acento de Camila. Colores de vehículos suficientemente saturados para distinguirlos en movimiento.
- Evitar patrones pixelados, contornos negros gruesos, ruido de textura, exceso de adornos, degradados agresivos, aspecto de elementos dibujados con primitivas y saturación uniforme. La decoración vive en los bordes y nunca intercepta la señal jugable.
- Una misma cámara ortográfica para las miniaturas de ambos modos. Mantener perspectiva coherente entre ruedas, carros, carretera, sombra y estación. El arte del personaje y las postales se conserva y armoniza mediante marcos y paleta.

| Token | Color inicial | Uso |
|---|---|---|
| Marfil cálido | `#F8EDE0` | Superficies y paneles |
| Arena suave | `#E8D5B6` | Base de puzzle |
| Madera miel | `#C69764` | Marcos, botones |
| Madera oscura | `#664735` | Texto y bordes |
| Azul mar | `#408EA6` | Acción secundaria |
| Rosa cereza | `#CF6478` | Acentos y personaje |
| Verde salvia | `#78956B` | Confirmación y paisaje |
| Ámbar | `#DAA34C` | Atención y pistas |

Los tokens son puntos de partida. Calibrar los colores de arena y vehículos usando el mapa cromático real (`SandColorPalette`) y conservar identidad de cada color, incluso si el material tiene sombras. Probar pares cercanos (rojo/rosa, amarillo/naranja, azul/cian y verdes), flecha contrastante y confirmación sin depender únicamente del color.

## 2. Composición responsive para Android

Diseñar con dimensiones lógicas y safe areas. Referencia 360×800 y Xiaomi 1220×2712 (20:9). Ajustar también a 16:9 sin recortar ni reducir el tamaño de los controles. Distribución inicial de altura útil ajustable:

- Cabecera compacta (6–8 %): nivel y progreso, pausa; reinicio accesible abajo. Evitar duplicar números.
- Ilustración granular (26–32 %): marco fino, máxima anchura, sin textura que confunda el límite de arena. La arena sigue siendo dinámica y deriva de la física real.
- Estación (8–12 %): integrada con el marco y la pista, indicar cinco plazas y porcentaje de cada vehículo, incluido estado de espera. Con estación fija, representar las cinco posiciones fijas. Con dinámica, representar reservas y vehículos en circulación. Reutilizar información real de PuzzleSession.
- Tablero de Arena (40–49 %): zona plana de madera/arena de bajo contraste. Encuadrar según huella del tablero y tamaño de los vehículos. Mantener salidas, espacio de toque y rutas. Usar margen suficiente para giros; evitar bordes decorativos que simulen obstáculos.
- Controles inferiores (6–9 %): reintentar, pista opcional, ajustes/pausa según flujo existente. Objetivo de 48 dp táctiles con separación, comprobado en densidad física de pantalla. Mantener acceso a mapa, configuración y salir.
- Garaje: ocupar el máximo ancho útil con cuadrícula centrada y adaptable a 6×6 y 7×7; cabecera breve con movimientos/objetivo/medalla y botones inferiores Deshacer, Rehacer, Pista, Reiniciar. Disminuir huecos sin función. Priorizar la salida del vehículo objetivo y distinguir obstáculos reales de decoración.

No insertar una captura completa como fondo de partida. Cada elemento interactivo conserva su propio nodo, hitbox, señal, estado y lectura. Texto e iconos permanecen legibles, con contraste y fuente Fredoka existente o equivalente con licencia compatible, escalado y accesibilidad.

## 3. Recursos y canal de producción desde móvil

El usuario trabaja con Antigravity Remote desde Android. La sesión no dispone de los MCP artísticos sugeridos. Usar recursos generados en ChatGPT o generación nativa de imágenes de Antigravity si está disponible, transferidos por GitHub. No exigir PC local, suscripciones, PixelLab, claves o servicios remunerados. Registrar fuente, licencia, formato, resolución y versión en un manifiesto. Conservar archivos maestros fuera de las exportaciones Android cuando proceda.

**Primer lote (Prueba vertical):**
- Tres modelos arquetipo (auto pequeño, minibús y bus largo), con anchura y longitud proporcionadas a `VehicleSpec`; los colores de los materiales se derivan de la paleta.
- Para cada vehículo, conservar un origen/pivote y huella de colisión homogéneos. Preferir GLB con materiales editables si ya existe un recurso que cumpla la guía y la licencia. Si solo hay imágenes, generar sprites de alta calidad para las 8 orientaciones de Arena, en PNG transparente y perspectiva fija; Garaje usa las orientaciones de sus reglas. No girar una ilustración en perspectiva para fingir las ocho vistas.
- Generar fondo costero ornamental sin UI ni tablero interactivo, marco de arena, material de suelo, separadores y objetos de esquina; diseñar el mapa de los otros nueve destinos solo después de confirmar el estilo.
- Generar recursos UI independientes (botón madera esmaltada, superficies, iconos). Evitar texto o porcentajes incrustados en imágenes. Crear flechas direccionales como overlays independientes, alineadas con la dirección lógica. Las flechas del concept art no son fuente de datos.
- Para recoloración mediante material/máscara separada, conservar cristales, neumáticos, emblemas y sombras. Una sola variante de geometría para cada clase lógica. Los tres tamaños de ejemplo por ocho colores son 24 variantes de inicio, no sustituyen cosméticos existentes.
- Conservar arte de Camila, logros, vestidor, postales, colecciones. Diseñar aspecto nuevo para las recompensas antiguas con la misma identidad y reglas.

Validar consistencia de perspectiva, iluminación, alfa, recorte, pivote, huella, dirección, color y legibilidad de cada archivo importado. Las hojas generadas son guías hasta que existan recursos individuales comprobados; no dividir automáticamente una composición con elementos solapados ni usar capturas como assets finales.

## 4. Integración gradual

1. Crear escena de comparación y tema UI compartido. Añadir presentación Diorama como perfil experimental y enlazarla a los estados de la sesión existente. Reusar señales, controles y lógica de `game_level.gd`, `garage_board_view.gd`, `game_feel_config.gd` y módulos de UI. Elegir sprites prerenderizados de cámara fija o GLB según pruebas de legibilidad, rendimiento y calidad. Mantener rasterización nítida sin pixel art.
2. Implementar una partida de Arena y una de Garaje existentes con el nuevo perfil, sin tocar sus datos de nivel, solver, densidad, velocidad, colisión ni dificultad. Mantener M10 A/B/C de física comparable con la misma presentación. Añadir guardado/lectura de la preferencia visual compatible con configuraciones antiguas; usar Diorama como perfil principal tras aprobación visual y conservar fallback durante migración. Retirar el pixel art como experiencia principal después de validar paridad. No borrar recursos ni historial durante el piloto.
3. Dar prioridad visual al toque, movimiento y carga: sombra suave bajo el vehículo, flechas de alto contraste, material que representa el color real, chorro breve desde arena, contador y animación sincronizados, combos legibles y derrota explicada. Usar eventos existentes, separar efectos de física y no alterar la trayectoria de colisión.
4. Comparar M10 base y Diorama con capturas reales de ambos modos, en dispositivos 360×800 y 1220×2712. Usuario y Camila seleccionan la dirección final antes de extender los fondos, todos los vehículos/cosméticos y menús. Comprobar la campaña de 200 niveles antes de retirar el perfil antiguo.

## 5. Criterios de aceptación y rendimiento

| Área | Evidencia |
|---|---|
| Estética | Capturas reales de Arena y Garaje, coherencia con la guía, evaluación de Camila sobre belleza y comodidad. |
| Lectura del puzzle | Colores distinguibles, flechas correctas en 8 direcciones, identificación de salida, plazas y carga, pista/derrota entendibles. |
| Táctil | Ensayo de toques de borde, piezas juntas, arrastre, diagonales, gestos y 48 dp de controles. |
| Física y progresión | Misma repetición y resultado en perfil viejo y nuevo. Sin cambio de geometría lógica ni modificación de guardados, premios o XP en piloto. |
| Android | Comparar FPS p50/p95, memoria, carga y latencia reales, a densidad 2× de referencia. Objetivo 60 FPS en Xiaomi y respuesta visual <80 ms, registrar limitaciones y corregir si hay regresión. |
| Tamaño | Texturas empaquetadas en atlas razonables, importar alpha/filtrado apropiados, reutilizar modelos y materiales, excluir referencias de diseño del APK. Registrar tamaño de APK y memoria respecto a M10 base. |
| Evidencia | Capturas y video de ejecución, SHA, versión, dispositivo, ajustes, comandos y resultado. Las imágenes generadas no se presentan como captura de juego. |

El cierre de M10.0–M10.6 y sus evidencias pendientes sigue siendo parte del roadmap. Esta guía prepara el piloto visual y no acredita el cierre del hito ni una nueva APK.
