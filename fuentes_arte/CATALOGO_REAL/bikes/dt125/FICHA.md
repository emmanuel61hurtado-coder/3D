# Modelo #5 — Yamaha DT125 (exportación / Latinoamérica) · en el juego: «Trocha 125»

Doble propósito de dos tiempos refrigerada por aire, la DT de siempre de los mercados de exportación. Las 3 vistas están en `renders/dt125_tres_vistas.png`.
Fuente única de verdad: [`specs/dt125.py`](../../specs/dt125.py). Este documento resume lo que contiene.

Fuentes:
- **Página oficial de Yamaha Motor para mercados de exportación (DT125/175):** motor, prestaciones, medidas, peso, ruedas y frenos.
- **Ficha de servicio de la DT125 de aire con monoamortiguador (1977-80, la misma familia de motor 56 × 50):** relaciones de cambio, primaria, secundaria, carburador, geometría y recorridos. Yamaha no publica esos datos para el modelo actual.

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | Monocilíndrico 2T refrigerado por aire, admisión por láminas, engrase separado (Autolube) | oficial Yamaha |
| Cilindrada | 123 cc | oficial Yamaha |
| Diámetro × carrera | 56,0 × 50,0 mm | oficial Yamaha |
| Compresión | 7,2 : 1 | oficial Yamaha |
| Potencia | 11,0 kW (15,0 PS) a 7000 rpm | oficial Yamaha |
| Par | 15,2 N·m a 6500 rpm | oficial Yamaha |
| Alimentación | Carburador (Mikuni VM24SS) | oficial Yamaha (modelo del carburador: ficha 1977-80) |
| Encendido / arranque | CDI · pedal | oficial Yamaha |
| Caja | 6 velocidades de toma constante | oficial Yamaha |
| Relaciones | 3,50 · 2,21 · 1,56 · 1,19 · 0,96 · 0,80 | ficha 1977-80 |
| Primaria / secundaria | 3,227 (71/22) · 15/49 (3,267), cadena 428 | ficha 1977-80 |
| Desarrollo final total | 10,542 | calculado |
| Suspensión | Horquilla telescópica (170 mm) · basculante con monoamortiguador (100 mm) | oficial Yamaha (recorridos: ficha 1977-80) |
| Frenos | Tambor delantero y trasero | oficial Yamaha |
| Neumáticos | 2.75-21 45P · 4.10-18 59P | oficial Yamaha |
| Distancia entre ejes | 1340 mm | oficial Yamaha |
| Lanzamiento / avance | 30° / 127 mm | ficha 1977-80 |
| Despeje / asiento | 260 mm · 830 mm | oficial Yamaha |
| Peso | 107 kg con aceite y depósito lleno | oficial Yamaha |
| Depósitos | 9,5 L de gasolina · 0,9 L de aceite 2T | oficial Yamaha |
| Medidas | 2110 × 865 × 1165 mm | oficial Yamaha |

## 2. Física en el juego (`data/motorcycles/cr_dt125.tres`)

- **Curva de par de dos tiempos.** El pico de 15,2 N·m a 6500 rpm y los 11 kW a 7000 rpm (15,0 N·m) son datos oficiales. La forma intermedia está reconstruida para un 2T con cámara de expansión:
  - poco par abajo (7 N·m a 2500 rpm)
  - el «golpe» de la cámara entre 5000 y 7500 rpm
  - caída rápida a partir de 8000 rpm
- **Carácter 2T.** Cigüeñal ligero: sube y cae de vueltas rápido (24 000 y 15 000 rpm/s), con poco freno motor (0,07 N·m por cada 1000 rpm).
- **Masa.** 182 kg: 107 kg de la moto y 75 kg del piloto. Centro de gravedad alto (0,63 m) por la altura de trocha; el 47 % del peso va delante.
- **Transmisión.**
  - Seis marchas muy abiertas (3,50 en primera) para salir con poco par.
  - Embrague en baño de aceite: 40 N·m, engrana a 5200 rpm.
  - Cambio mecánico: 0,22 s.
- **Agarre y resistencias.**
  - Llanta mixta de trocha sobre asfalto: μ 0,98
  - Cd·A 0,42 (piloto erguido, sin carenado)
  - Frenada con tambores: 6,8 m/s²
- **Temperatura.** Aire: calienta rápido (1,5 °C/s) y pierde un 15 % de par si se recalienta.
- **Sonido.** Un cilindro, dos tiempos.
- **Resultado del estimador del juego.** 19,0 s a 106 km/h en el cuarto de milla.

## 3. Arquitectura 3D (módulo `cr_classic`, sobre el generador RXQ)

| Sistema | Piezas |
|---|---|
| **Motor 2T** | Cárter de fundición; cilindro y culata aleteados; carburador con fuelle a la caja de aire bajo el asiento; bomba Autolube en la tapa derecha con cable al puño y tubo de aceite; pedal de arranque plegado |
| **Escape** | Cámara de expansión pintada de negro mate con cordones de soldadura, saliendo por delante del motor y subiendo por la derecha; silenciador bajo el asiento |
| **Chasis** | Cuna simple de tubo de acero, basculante de acero, monoamortiguador bajo el depósito |
| **Suspensión** | Horquilla telescópica con fuelles de goma |
| **Frenos y ruedas** | Tambores con aletas de refrigeración; platos de freno de fundición con leva, palanca y tope de reacción; cable delantero; varilla trasera con muelle al pedal y tirante de reacción al basculante; rines de rayos 21" y 18" con tacos |
| **Carrocería** | Depósito azul; guardabarros altos blancos; carenado de faro portanúmero; tapas laterales blancas con placa de número; asiento largo de trocha |

Sin logotipos ni marcas registradas.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/dt125.glb`. Es modular, y la pintura azul se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_dt125.tres`, registrada en `scripts/core/game_settings.gd`.
- Prueba: `res://tools/test_rxq_bikes.tscn`. Pasan las 15 motos.
