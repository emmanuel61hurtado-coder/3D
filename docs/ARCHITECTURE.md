# Arquitectura técnica — Drag Racing de motos (Godot 4.7.2)

## Principios
- **Simulación separada de la presentación.** `scripts/physics`, `engine`, `transmission` son `RefCounted` puros: sin nodos, sin UI, deterministas con paso fijo. Escenas, cámaras, audio y HUD solo leen el estado o escuchan señales.
- **Datos en Resources (.tres).** Motos, piezas, rivales, carreras y entornos son datos; añadir contenido no toca los sistemas centrales.
- **La moto efectiva = base + piezas + tuning + entorno**, construida siempre sobre una copia (`duplicate(true)`); el recurso base nunca se modifica.
- **Un único modelo mecánico** para carrera, IA, garaje (estimación antes/después), banco dinamométrico y telemetría.
- **Autoloads solo para estado global real**: `GameSettings`, `SaveManager`.

## Módulos
| Carpeta | Responsabilidad |
|---|---|
| scripts/vehicles | `MotoData` (parámetros), `MotorcycleView` (representación 3D) |
| scripts/engine | `EngineSimulator`: curva de par, inercia, limitador, temperatura |
| scripts/transmission | `TransmissionSystem`: caja secuencial y tiempo de cambio |
| scripts/physics | `MotoSimulation` (dinámica longitudinal, agarre, transferencia de peso, wheelie), `QuarterMileEstimator` |
| scripts/racing | `RaceManager` (máquina de estados), `CountdownManager`, `Racer` (cronometraje interpolado), pilotos |
| scripts/ai | `OpponentAI` + `AIProfile`: decide entradas sobre la misma simulación |
| scripts/garage | Selección, estética (`MotoLook`, `CustomizationCatalog`) |
| scripts/camera | Primera/tercera persona con mezcla continua, cámara orbital |
| scripts/environments | Construcción procedural de pistas |
| scripts/audio | Motor sintetizado por RPM/cilindros (recurso propio) |
| scripts/tuning | Piezas, aplicación de modificadores, inventario e instalación |
| scripts/economy | Premios |
| scripts/save_system | JSON versionado en user:// con migración |
| scripts/ui | Pantallas; conectan con sistemas reales, sin botones decorativos |

## Riesgos técnicos
1. **Sin Blender ni assets 3D**: modelos procedurales provisionales. Sustitución prevista: `.glb` con LOD que respete los nodos-ancla de `MotorcycleView` (cámaras, ruedas, carenados).
2. **Validación física**: no hay datos de banco reales; los valores se calibran contra órdenes de magnitud públicos (ET/velocidad por categoría). No se afirma exactitud.
3. **Android sin probar**: no hay SDK/dispositivo configurado. Se mantiene el renderizador Mobile y presupuestos bajos desde ahora.
4. **Audio sintetizado**: suficiente y propio, pero menos realista que grabaciones; se sustituirá si hay grabaciones con licencia.
5. **Alcance**: muy amplio; se prioriza un vertical slice sólido antes de ampliar contenido.

## Plan por fases (estado)
1. Arquitectura y configuración — **hecho** (estructura reorganizada)
2. Primera motocicleta — **hecho** (modelo provisional)
3. Física y controles — **hecho**: entorno, embrague manual, 3 modos, TC/anti-wheelie
4. Primera carrera — **hecho** (201 m, 402 m, personalizada)
5. IA rival — **hecho** (3 perfiles)
6. Garaje — **hecho** (básico)
7. Taller y piezas — **hecho** (`scripts/tuning`: PartData, UpgradeManager, Workshop)
8. Banco dinamométrico · 9. Tienda y economía · 10. Progresión · 11. Catálogo · 12. Escenarios · 13. Audio · 14. Interfaz · 15. Optimización · 16. QA
