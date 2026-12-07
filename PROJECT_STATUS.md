# PROJECT_STATUS
Prompt rector: MASTER PROMPT premium (sustituye al prompt anterior). Arquitectura y plan: docs/ARCHITECTURE.md

- **Fase actual:** 7 — Taller y piezas (fase 3 terminada)
- **Hecho:** simulación determinista, carrera 402 m con semáforo/reacción/salida en falso/parciales, IA 3 perfiles, cámaras 1ª/3ª, audio sintetizado, HUD, resultados, garaje con estética, 2 motos, guardado v2.
- **Provisional (documentado):** modelos 3D procedurales; audio sintetizado.
- **Pruebas:** `godot --headless --path . -s res://tests/test_simulation.gd` y `test_race.gd`
- **Errores conocidos:** aviso de fuga solo en headless (driver de audio dummy).
- **Fase 3 hecha:** entorno (densidad del aire húmedo, temperatura de pista, superficie), pérdidas internas y freno motor, respuesta del acelerador, embrague manual con patinaje, penalización real de patinaje y wheelie, modos Profesional/Intermedio/Simplificado (TC y anti-wheelie configurables en Intermedio), 201 m / 402 m / distancia personalizada, mando (gamepad), velocidad máxima calculada por la simulación.
- **Siguiente:** taller y piezas (compra, instalación, comparación antes/después).
