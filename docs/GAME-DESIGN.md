# Cozy Sand — Documento de Diseño de Juego (GDD)

> **Estado del documento:** Especificación completa del concepto de producto.  
> **Implementado en M0:** Ninguna regla de campaña ni bucle completo todavía; solo prototipos técnicos aislados de arena y vehículos (ver `docs/ROADMAP.md`).  
> **Planificado:** M1 a M9.

---

## 1. Visión del producto

**Cozy Sand** es un videojuego móvil vertical de rompecabezas estratégico y satisfacción táctil/ASMR inspirado en las mecánicas de *Sandy Bus: ASMR Masterpiece*, diseñado para jugadoras habituales del género que buscan una experiencia más cuidada, visualmente armoniosa, sin publicidad, sin micropagos y sin vidas artificiales.

- **Género:** Puzzle espacial / gestión de cola + recolección granular.
- **Plataforma principal:** Android (orientación vertical, control 100% táctil, juego offline).
- **Sesiones:** Partidas de 2 a 6 minutos por nivel, con reinicio instantáneo sin penalización.

---

## 2. Arquitectura visual vertical de la pantalla

La pantalla (`720 × 1280` lógico, sin desplazamiento vertical) se divide en tres zonas funcionales:

1. **Zona Superior — Marco de Arena (Planificado completo en M1/M3; Experimental en M0):**
   - Indicador del nivel y progreso de recolección.
   - Marco ilustrado que contiene una figura hecha de miles de partículas de arena de colores con textura orgánica y caída progresiva controlada.
2. **Zona Intermedia — Carretera y Estación de Recolección (Planificado en M3):**
   - Carril de tránsito entre el estacionamiento y la estación.
   - **Estación con 5 espacios de espera** visibles.
   - Vehículos esperando y absorbiendo arena de su color hasta completar su capacidad.
   - Indicador visual claro de llenado/capacidad por vehículo.
3. **Zona Inferior — Estacionamiento (Experimental 3D en M0; Motor de puzzle en M2):**
   - Estacionamiento congestionado con configuraciones irregulares de autos pequeños, minibuses y buses largos.
   - Cada vehículo tiene un color de recolección asignado y una flecha direccional fija de salida.
   - Bloqueos físicos reales entre vehículos: un vehículo solo puede salir si su corredor rectilíneo está libre de otros vehículos u obstáculos.
   - Controles secundarios discretos (reiniciar nivel, sonido, pausa) respetando *safe areas* y ergonomía de pulgar.

---

## 3. Bucle principal de juego (Planificado en M2–M3)

1. La jugadora observa qué colores de arena son accesibles en la parte inferior de la ilustración y qué vehículos están desbloqueados en el estacionamiento.
2. Toca un vehículo en el estacionamiento:
   - **Si su trayectoria está bloqueada:** el vehículo realiza un breve rebote táctil/sonoro (feedback claro del bloqueo, sin penalizar injustamente ni confundir).
   - **Si su trayectoria está libre:** el vehículo abandona el estacionamiento, circula por la carretera y ocupa uno de los **5 espacios de la estación**.
3. Mientras hay arena accesible del color de un vehículo estacionado en la estación:
   - La arena fluye progresivamente hacia el vehículo con velocidad placentera y visible (nunca instantánea).
   - Al alcanzar su capacidad máxima, el vehículo parte satisfecho y libera su espacio en la estación.
4. **Condición de victoria:** toda la arena de la ilustración es recolectada (o el umbral de limpieza del nivel se completa sin residuos huérfanos).
5. **Condición de derrota:** los **5 espacios** de la estación quedan ocupados por vehículos que no pueden recolectar más arena accesible en ese instante (bloqueo de capacidad / deadlock estratégico). La jugadora puede reiniciar de inmediato sin perder vidas ni ver anuncios.

---

## 4. Clases de vehículos

| Tipo | Dimensiones relativas | Capacidad de arena (referencia inicial) | Rol estratégico |
| :--- | :--- | :--- | :--- |
| **Auto pequeño** | 1 × 2 unidades | Baja (1×) | Despeje ágil, ajuste fino de colores pequeños |
| **Minibús** | 1 × 3 unidades | Media (2×) | Recolección sostenida, bloqueador intermedio |
| **Bus largo** | 1 × 4 unidades | Alta (3×) | Bloqueador estructural clave; requiere liberar espacio antes de sacarlo |

> Las dimensiones 3D provisionales y el comportamiento básico de bloqueo se validan en el laboratorio técnico **M0.4**.

---

## 5. Correcciones frente al prototipo web descartado

| Problema del prototipo web | Solución de diseño en Cozy Sand (Godot 4) |
| :--- | :--- |
| Arena demasiado rápida | Timestep fijo independiente del framerate, flujo regulable por abertura y caudal controlado (`M0.3`, `M1`). |
| Vehículos excesivamente simples | Modelos 3D estilizados en cámara ortográfica con proporciones diferenciadas (`Auto`, `Minibús`, `Bus`) y flechas de alta legibilidad (`M0.4`, `M5`). |
| Sin sensación real de estacionamiento | Disposición con carriles, bordillos, sombras suaves y geometría compacta con bloqueos tangibles (`M2`, `M5`). |
| Puzzles poco estratégicos / pulsar al azar | Bloqueos cruzados dependientes de color + profundidad de la ilustración + validación con solver determinista (`M2`, `M4`). |
| UI sin pulir | Sistema de nodos `Control` responsive, safe areas, paleta pastel coherente y tipografía clara (`M0`, `M5`). |
