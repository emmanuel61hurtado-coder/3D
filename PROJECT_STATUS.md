# PROJECT_STATUS
- Fase actual: F2 Simulación (terminada)
- Terminado: estructura res://, .gitignore, Input Map PC, Forward+/Mobile, MotoData + street_125.tres
- Archivos clave: project.godot, scripts/motorcycle/moto_data.gd, data/motorcycles/street_125.tres
- Errores pendientes: ninguno
- Próxima tarea: F3 Carrera
- Decisiones: táctil = botones en pantalla que disparan las mismas acciones (se crean en F10); curva de par en Nm (eje y), rpm normalizado (eje x). Street 125 objetivo ≈ 19-20 s / ~110 km/h.
- Pruebas: godot --headless --path . -s res://tests/test_simulation.gd (Street 125 ET 20.9 s)
