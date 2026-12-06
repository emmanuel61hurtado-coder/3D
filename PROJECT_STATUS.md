# PROJECT_STATUS
- Fase actual: F4 Rival IA (terminada; F3 lógica de carrera hecha, falta escena)
- Terminado: estructura res://, .gitignore, Input Map PC, Forward+/Mobile, MotoData + street_125.tres
- Archivos clave: project.godot, scripts/motorcycle/moto_data.gd, data/motorcycles/street_125.tres
- Errores pendientes: ninguno
- Próxima tarea: escena de carrera, moto 3D, cámaras, HUD, sonido (F3 visual + F5)
- Decisiones: táctil = botones en pantalla que disparan las mismas acciones (se crean en F10); curva de par en Nm (eje y), rpm normalizado (eje x). Street 125 objetivo ≈ 19-20 s / ~110 km/h.
- Pruebas: godot --headless --path . -s res://tests/test_simulation.gd (Street 125 ET 20.9 s)
- Pruebas carrera/IA: res://tests/test_race.gd. Perfiles IA: rookie, competitive, champion (data/opponents)
