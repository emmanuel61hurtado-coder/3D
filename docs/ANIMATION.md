# Animación procedural

## Motor y arquitectura
Godot 4.7 (el proyecto ya está hecho en él). Toda la animación es procedural con resortes y no toca la física:

`MotoSimulation` → `MotoTelemetry` (solo lectura) → `MotoAnimator` (moto) + `RiderRig` (piloto) + `CameraManager` → `CrowdMood` (uniform global `crowd_excitement`).

`Spring` es un resorte-amortiguador semi-implícito con subpasos de 240 Hz, así que es estable a cualquier FPS.

## Matriz de animaciones
| Animación | Vista | Disparador | Resorte (k, ζ) |
|---|---|---|---|
| Giro de ruedas, patinaje | 1ª/3ª | rear/front_omega | — |
| Wheelie y rebote al aterrizar | 3ª | lift | 55, 0.32 |
| Squat y cabeceo por cambio | 1ª/3ª | accel, shift | 120, 0.5 |
| Horquilla (rake 25°) | 3ª | frenada, lift | 170, 0.42 |
| Suspensión trasera | 3ª | accel | 140, 0.5 |
| Vibración 2T/4T | 1ª/3ª | RPM × cilindros | — |
| Luz de freno, faro, humo, petardeo | 3ª | brake, noche, patinaje, cambio | — |
| Agachado aerodinámico | 3ª | velocidad, salida | 9, 1.1 |
| Inercia del torso | 3ª | accel, cambio | 42, 0.55 |
| Cabeza estabilizada | 1ª/3ª | cabeceo del chasis | — |
| IK de manos y pies, gas, freno, embrague, pie de cambio | 3ª | inputs | 220, 0.5 (pie) |
| Tensión en la línea / celebración | 3ª | parado con gas / victoria | 30, 0.9 |
| Cámara: lag, sacudida, retroceso al cambiar, FOV | 1ª/3ª | telemetría | 35, 0.7 / 18, 0.85 |
| Público, juez, fotógrafos (flash) | 3ª | estado de carrera | uniform global |

## Lista para 60 FPS
- Sin huesos ni AnimationTree: transforms directos, menos de 30 nodos por piloto.
- El público solo usa el shader (MultiMesh), con coste de CPU nulo.
- Las partículas se escalan con `particle_ratio` del perfil y no proyectan sombras.
- Las luces de freno y petardeo tienen alcance corto y empiezan apagadas.

## Integrar un piloto .glb
Sustituye las mallas de `RiderRig` por un Skeleton3D. Aplica las posiciones de `_pose()` (pecho, codos, rodillas) con `SkeletonIK3D` o `set_bone_pose_rotation`. La telemetría y los resortes se mantienen sin cambios.
