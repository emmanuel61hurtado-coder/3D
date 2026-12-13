# Modelo #3 — Ducati Panigale V4 (2025, 6.ª generación) · en el juego: «Saetta V4 1100»

Superbike con V4 a 90° portante. Referencia de diseño: Panigale V4 de 2025, la primera con basculante bilateral. Las 3 vistas están en `renders/panigale_v4_tres_vistas.png`.
Fuente única de verdad: [`specs/panigale_v4.py`](../../specs/panigale_v4.py). Este documento resume lo que contiene.

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | V4 a 90° 4T girado 42° hacia atrás, desmodrómico, 16 válvulas, cigüeñal contrarrotante, encendido «Twin Pulse» | ficha pública |
| Cilindrada | 1103 cc | oficial Ducati 2025 |
| Diámetro × carrera | 81,0 × 53,5 mm | oficial Ducati 2025 |
| Compresión | 14,0 : 1 | oficial Ducati 2025 |
| Potencia | 216 CV a 13 500 rpm | oficial Ducati 2025 |
| Par | 121 N·m a 11 000 rpm | oficial Ducati 2025 (aprox.) |
| Caja | 6 velocidades, embrague antirrebote en baño de aceite, Ducati Quick Shift | ficha pública |
| Relaciones | 36/15 (2,400) · 34/17 (2,000) · 33/19 (1,737) · 32/21 (1,524) · 30/22 (1,364) · 27/22 (1,227) | ficha oficial Ducati |
| Primaria / secundaria | 1,80 · 17/42 (2,471), cadena 520 | ficha oficial Ducati |
| Desarrollo final total | 4,447 | calculado |
| Chasis | «Front Frame» de aluminio atornillado a las culatas, con el motor como elemento portante; basculante bilateral hueco de aluminio (nuevo en 2025) | ficha pública |
| Horquilla | Showa BPF 43 mm totalmente regulable | ficha pública |
| Suspensión trasera | Sachs totalmente regulable con bieletas | ficha pública |
| Freno delantero | 2 discos de 330 mm, pinzas monobloque Brembo Hypure de 4 pistones (estrenadas en este modelo) | ficha pública |
| Freno trasero | Disco de 245 mm, pinza de 2 pistones | ficha pública |
| Neumáticos | 120/70 ZR17 · 200/60 ZR17 | ficha pública (sin confirmar en la fuente consultada) |
| Distancia entre ejes | 1477 mm | oficial Ducati (las pruebas publican 1485 mm) |
| Lanzamiento / avance | 24° / 98 mm | oficial Ducati 2025 |
| Peso | 191 kg en orden de marcha sin combustible | oficial Ducati 2025 |
| Depósito | 17 L | ficha pública |

## 2. Física en el juego (`data/motorcycles/cr_panigale_v4.tres`)

- **Curva de par.** El pico de 121 N·m a 11 000 rpm y la potencia de 216 CV a 13 500 rpm (112,4 N·m) son datos oficiales. La forma intermedia está reconstruida según el «Twin Pulse»:
  - mucho par desde abajo
  - meseta ancha entre 9000 y 12 500 rpm
  - limitador a 14 500 rpm
- **Masa.** 279 kg: 191 kg de la moto, 13 kg de gasolina y 75 kg del piloto. Centro de gravedad a 0,57 m de altura, con el 51 % del peso delante (el V4 girado concentra el peso adelante).
- **Transmisión.**
  - Quickshifter: 0,08 s por cambio
  - Control de salida: embrague a 7000 rpm
  - Capacidad del embrague: 280 N·m
- **Agarre y resistencias.**
  - Neumático de circuito con trasero de 200/60: μ 1,25
  - Cd·A 0,30
  - Frenada: 10,8 m/s²
- **Temperatura.** Se calienta más deprisa que las japonesas: 1,1 °C/s.
- **Sonido.** Cuatro cilindros, cuatro tiempos.
- **Resultado del estimador del juego.** 12,49 s a 205 km/h en el cuarto de milla.
  - El estimador corre sin control de tracción y el tiempo lo limita el agarre trasero.
  - Con más peso delante, la Panigale sale un poco peor que la R1M (12,27 s), aunque tiene más par.
  - Con las ayudas del juego activadas, el par extra se aprovecha.

## 3. Arquitectura 3D (módulo `cr_v4`)

Las 138 piezas suman 615 000 triángulos en el render y 150 000 en el GLB del juego.

| Sistema | Piezas |
|---|---|
| **Motor V4** | Cárter con costillas y línea de junta; dos bancadas (delantera a 42° y trasera a 132°), cada una con bloque de 2 cilindros con aletas de camisa, culata, tapa de levas con tornillos y tapa lateral de la distribución desmodrómica; 4 pipas de bobina; 4 cuerpos de aceleración dentro de la V hacia la caja de aire; tapas de alternador, embrague y piñón; bomba de agua; filtro de aceite; selector |
| **Chasis** | «Front Frame»: vigas de la pipa sobre la caja de aire hasta la culata trasera, con anclajes atornillados a ambas culatas; alojamiento del pivote del basculante fundido en el cárter; subchasis anclado a la culata trasera |
| **Suspensión** | Horquilla invertida negra; amortiguador con muelle rojo; basculante bilateral de aluminio fundido con bieletas |
| **Frenos y ruedas** | Discos de 330 mm con pinzas radiales; disco trasero de 245 mm; llantas negras de 10 radios (5 desdoblados); neumáticos 120/70 y 200/60 |
| **Escape** | Colectores delanteros bajo el motor; colectores traseros bajando por el lado derecho por delante del pivote, con protector térmico de carbono; precámara/catalizador; sondas lambda; silenciador bajo el motor con salida doble |
| **Carenado** | Nariz larga y afilada; dos tomas de aire con el faro LED dentro; cejas LED; parabrisas ahumado; carenados laterales rojos con salida de aire; conductos del radiador; carenados inferiores y quilla en gris oscuro; alerones; espejos en la cúpula con intermitente integrado |

Sin logotipos ni marcas registradas.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/panigale_v4.glb`. Es modular, y la pintura roja se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_panigale_v4.tres`, registrada en `scripts/core/game_settings.gd`.
- Prueba: `res://tools/test_rxq_bikes.tscn`. Pasan las 13 motos.
