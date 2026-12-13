# Modelo #4 — BMW R 1200 S (2006-2008) · en el juego: «Bóreas 1200 S»

Deportiva bóxer: bicilíndrico opuesto aire/aceite, delantera Telelever, trasera Paralever y transmisión por cardán. Las 3 vistas están en `renders/r1200s_tres_vistas.png`.
Fuente única de verdad: [`specs/r1200s.py`](../../specs/r1200s.py). Este documento resume lo que contiene.

Fuente principal: el manual del propietario oficial de BMW Motorrad (R 1200 S, edición US), capítulo «Technical data».

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | Bóxer bicilíndrico 4T longitudinal, aire/aceite, un árbol de levas en cabeza por cilindro, 8 válvulas | manual BMW |
| Cilindrada | 1170 cc | manual BMW |
| Diámetro × carrera | 101 × 73 mm | manual BMW |
| Compresión | 12,5 : 1 | manual BMW |
| Potencia | 122 hp (90 kW) a 8250 rpm | manual BMW |
| Par | 112 N·m a 6800 rpm | manual BMW |
| Ralentí | 1150 ± 50 rpm | manual BMW |
| Embrague | Monodisco en seco | manual BMW |
| Caja | 6 velocidades helicoidales con amortiguador torsional | manual BMW |
| Relaciones | 41:18 (2,277) · 38:24 (1,583) · 34:27 (1,259) · 31:30 (1,033) · 28:31 (0,903) · 29:36 (0,805) | manual BMW |
| Primaria / secundaria | 1,824 (31:17) · cardán con grupo cónico 2,62 : 1 | manual BMW |
| Desarrollo final total | 4,779 | calculado |
| Chasis | Celosía tubular de acero (secciones delantera y central) con el motor portante; sección trasera de aluminio | manual BMW |
| Delantera | Telelever: brazo longitudinal anclado al motor y a la horquilla, amortiguador central; 110 mm | manual BMW |
| Trasera | Paralever: brazo oscilante con amortiguador central y tirante de reacción; 120 mm | manual BMW |
| Freno delantero | 2 discos flotantes de 320 mm, pinzas fijas de 4 pistones | manual BMW (pinzas) · fichas publicadas (diámetro) |
| Freno trasero | Disco de 265 mm montado en el grupo cónico, pinza flotante de 2 pistones | manual BMW (pinza) · fichas publicadas (diámetro) |
| Neumáticos | 120/70-17 en 3,50" · 180/55-17 en 5,50" (opción 190/50 en 6,00") | manual BMW |
| Distancia entre ejes | 1487 mm | fichas publicadas |
| Dirección / avance | 66° (24° de lanzamiento) / 87 mm | fichas publicadas |
| Peso | 213 kg DIN en orden de marcha con el 90 % de gasolina | manual BMW |
| Depósito | 17 L (4 L de reserva) | manual BMW |
| Prestaciones | 0-100 km/h en 3,15 s · más de 200 km/h | manual BMW |
| Medidas | 2151 mm de largo · asiento a 830 mm | manual BMW |

## 2. Física en el juego (`data/motorcycles/cr_r1200s.tres`)

- **Curva de par.** El pico de 112 N·m a 6800 rpm y los 90 kW a 8250 rpm (104,2 N·m) son datos oficiales. La forma intermedia está reconstruida para un bicilíndrico grande:
  - mucho par desde abajo (70 N·m a 2000 rpm)
  - meseta entre 5500 y 7500 rpm
  - corte a 8800 rpm
- **Carácter de bóxer.** Cigüeñal y volante pesados: el motor sube y baja de vueltas despacio (17 000 y 10 500 rpm/s, frente a 31 000 de la Panigale) y tiene más inercia (flywheel_boost 0,20).
- **Masa.** 289 kg: 213 kg DIN, 1 kg hasta llenar el depósito y 75 kg del piloto. Centro de gravedad a 0,54 m (los cilindros van a la altura del cigüeñal), reparto 50/50.
- **Transmisión.**
  - Cardán: el grupo cónico es fijo, así que el taller no ofrece piñón ni corona, solo las marchas.
  - Rendimiento 0,88 (el cardán pierde más que una cadena).
  - Cambio mecánico sin asistente: 0,20 s.
  - Embrague monodisco en seco: 210 N·m, engrana a 4200 rpm.
- **Temperatura.** Aire/aceite: se calienta más deprisa y enfría peor que una refrigerada por líquido (1,4 °C/s y 0,7 °C/s).
- **Agarre y resistencias.**
  - Neumático deportivo de carretera con trasero de 180/55: μ 1,15
  - Cd·A 0,37 (semicarenado; cilindros y piernas al aire)
  - Frenada: 9,8 m/s²
- **Sonido.** Dos cilindros, cuatro tiempos.

## 3. Arquitectura 3D (módulo `cr_boxer`)

| Sistema | Piezas |
|---|---|
| **Motor bóxer** | Cárter partido verticalmente con la caja de cambios atornillada detrás; dos cilindros horizontales desplazados (el izquierdo adelantado) con 10 aletas cada uno; culatas aleteadas; tapas de balancines hexagonales con nervio, tornillos y protectores; pipas de bujía; cuerpos de aceleración hacia la caja de aire; tapa delantera; filtro de aceite; selector |
| **Refrigeración** | Radiador de aceite lateral con latiguillos trenzados al cárter |
| **Chasis** | Celosía tubular de acero con soldaduras en los nudos; alojamiento de la rótula superior del Telelever; sección central con el pivote del Paralever; sección trasera de aluminio |
| **Telelever** | Barras y botellas, puentes superior e inferior, brazo longitudinal anclado al motor con rótula, amortiguador central |
| **Paralever y cardán** | Brazo monobrazo derecho con el árbol dentro; fuelle de la junta cardán; grupo cónico con aletas y tornillería; tirante de reacción encima del brazo; amortiguador trasero central |
| **Frenos y ruedas** | Discos flotantes de 320 mm con pinzas; disco de 265 mm en el lado del grupo cónico; llantas de 10 radios (5 dobles); 120/70 y 180/55 |
| **Escape** | Colectores bajando por delante de cada culata; precámara/catalizador bajo el motor; tubo de unión por la derecha; silenciador alto sobre el Paralever apuntando al colín |
| **Carenado** | Semicarenado corto con dos faros, parabrisas ahumado, flancos naranjas que terminan sobre los cilindros, paneles interiores y espejos en la cúpula |

Sin logotipos ni marcas registradas.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/r1200s.glb`. Es modular, y la pintura naranja se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_r1200s.tres`, registrada en `scripts/core/game_settings.gd`.
- Taller: con transmisión por cardán el reglaje oculta piñón y corona y muestra «Cardán · grupo cónico fijo».
- Prueba: `res://tools/test_rxq_bikes.tscn`.
