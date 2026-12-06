# PROJECT_STATUS
- Fase actual: F6 Garaje (terminada)
- Terminado: simulación determinista, carrera completa 402,3 m (semáforo, reacción, salida en falso, 60 ft, 201 m, ET, velocidad final), rival IA 3 perfiles, moto 3D procedural con piloto/manos/tablero, cámara 1ª/3ª persona con transición, motor sintetizado según RPM, HUD, pausa, resultados, récord guardado (user://save.json v1), menú con opciones reales.
- Archivos clave: scripts/physics/*, scripts/racing/*, scripts/ai/*, scripts/motorcycle/motorcycle_view.gd, scripts/ui/*, data/*
- Pruebas: godot --headless --path . -s res://tests/test_simulation.gd | test_race.gd
- Errores pendientes: ninguno. Aviso de fuga solo en headless (driver de audio dummy), no en ejecución normal. Modelo procedural detallado; sustituible por .glb cuando haya Blender.
- Garaje: scenes/garage (cámara orbital, 2 motos: Street 125 / Sport 300, pintura, llantas, carenado, escape; se ve en carrera). Guardado v2 con migración desde v1.
- Próxima tarea: F7 Progresión (mejoras por pieza, economía, tienda).
- Decisiones: física 60 Hz; dificultad sencilla = moto retenida hasta acelerar, avanzada = mantener S y soltar en verde; sonido sintetizado propio (sin assets externos); textos vía data/i18n/strings.csv.
