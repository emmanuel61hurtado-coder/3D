# PROJECT_STATUS
Prompt rector: MASTER PROMPT premium (sustituye al prompt anterior). Arquitectura y plan: docs/ARCHITECTURE.md

- **Fase actual:** 8 — Banco dinamométrico (fase 7 terminada; vertical slice completo)
- **Hecho:** simulación determinista, carrera 402 m con semáforo/reacción/salida en falso/parciales, IA 3 perfiles, cámaras 1ª/3ª, audio sintetizado, HUD, resultados, garaje con estética, 2 motos, guardado v2.
- **Provisional (documentado):** modelos 3D procedurales; audio sintetizado.
- **Pruebas:** `godot --headless --path . -s res://tests/test_simulation.gd` y `test_race.gd`
- **Errores conocidos:** aviso de fuga solo en headless (driver de audio dummy).
- **Fase 3 hecha:** entorno (densidad del aire húmedo, temperatura de pista, superficie), pérdidas internas y freno motor, respuesta del acelerador, embrague manual con patinaje, penalización real de patinaje y wheelie, modos Profesional/Intermedio/Simplificado (TC y anti-wheelie configurables en Intermedio), 201 m / 402 m / distancia personalizada, mando (gamepad), velocidad máxima calculada por la simulación.
- **Fase 7 hecha:** 17 piezas en 9 categorías (data/parts), UpgradeManager sobre copia, inventario con compra/venta (50 %)/instalación/desinstalación, comparación antes/después con la simulación (tiempo, velocidad final, máxima, peso), premios de carrera (victoria 100 %, participación 20 %, descalificado 0), guardado v3 atómico con copia de seguridad.
- **Nota de equilibrio:** neumáticos/embrague/suspensión no mejoran la Street 125 porque no está limitada por tracción (resultado físico correcto); sí afectan a motos más potentes.
- **Siguiente:** banco dinamométrico (curvas de potencia/par desde EngineSimulator, comparación de configuraciones) → tienda/concesionario → telemetría.
