# PROJECT_STATUS
Prompt rector: MASTER PROMPT premium (sustituye al prompt anterior). Arquitectura y plan: docs/ARCHITECTURE.md

- **Fase actual:** 3 — Física y controles (ampliación)
- **Hecho:** simulación determinista, carrera 402 m con semáforo/reacción/salida en falso/parciales, IA 3 perfiles, cámaras 1ª/3ª, audio sintetizado, HUD, resultados, garaje con estética, 2 motos, guardado v2.
- **Provisional (documentado):** modelos 3D procedurales; audio sintetizado.
- **Pruebas:** `godot --headless --path . -s res://tests/test_simulation.gd` y `test_race.gd`
- **Errores conocidos:** aviso de fuga solo en headless (driver de audio dummy).
- **Siguiente:** entorno físico, embrague manual, modos Profesional/Intermedio/Simplificado → taller y piezas.
