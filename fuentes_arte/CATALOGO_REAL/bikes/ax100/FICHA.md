# Modelo #6 — Suzuki AX100 (Latinoamérica, 2008-2022) · en el juego: «Faena 100»

Moto de trabajo de dos tiempos refrigerada por aire, la de mensajería y de pueblo de toda Latinoamérica. Las 3 vistas están en `renders/ax100_tres_vistas.png`.
Fuente única de verdad: [`specs/ax100.py`](../../specs/ax100.py). Este documento resume lo que contiene.

Fuentes:
- **Datos de Suzuki recogidos por suzukicycles.org** para los modelos K8, L1, L2, M1 y M2 (México y Argentina): potencia, par, peso, medidas.
- **Ficha general del modelo (Wikipedia):** diámetro × carrera, compresión, frenos, neumáticos, depósitos y velocidad máxima.

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | Monocilíndrico 2T refrigerado por aire, admisión por láminas en el cárter, engrase separado | datos Suzuki · ficha general |
| Cilindrada | 98 cc | datos Suzuki |
| Diámetro × carrera | 50 × 50 mm | ficha general |
| Compresión | 6,6 : 1 | ficha general |
| Potencia | 10 hp (7,35 kW) a 7500 rpm | datos Suzuki 2008-2022 |
| Par | 9,7 N·m a 6500 rpm | datos Suzuki 2008-2022 |
| Encendido / arranque | CDI · pedal | ficha general |
| Caja | 4 velocidades de toma constante | datos Suzuki |
| Relaciones | 3,182 · 1,875 · 1,300 · 0,913 | **reconstruidas**: Suzuki no las publica |
| Primaria / secundaria | 3,722 (**reconstruida**) · 14/42 (3,000), cadena 428 | secundaria: fichas publicadas |
| Desarrollo final total | 11,166 | calculado |
| Suspensión | Horquilla telescópica hidráulica · basculante con dos amortiguadores y muelle coaxial | ficha general |
| Frenos | Tambor de 110 mm delante y detrás | ficha general |
| Neumáticos | 2.75-18 4PR · 3.00-18 6PR | ficha general |
| Distancia entre ejes | 1215 mm | datos Suzuki |
| Despeje / asiento | 140 mm · 780 mm | datos Suzuki |
| Peso | 94 kg en seco | datos Suzuki 2008-2022 |
| Depósitos | 12 L de gasolina · 1,3 L de aceite | ficha general |
| Velocidad máxima | 85 km/h (declarada) | ficha general |
| Medidas | 1865 × 725 × 1050 mm | datos Suzuki |

**Cómo se reconstruyeron las relaciones.** Con la secundaria 14/42 y el radio de la rueda trasera 3.00-18 (0,298 m), una primaria de 3,722 y una cuarta de 0,913 dan los 85 km/h declarados a unas 7700 rpm, cerca de la potencia máxima. La primera es corta (3,182) para arrancar cargada. El lanzamiento (27°) y el avance (80 mm) tampoco se publican; son valores típicos de una moto de calle de esta talla.

## 2. Física en el juego (`data/motorcycles/cr_ax100.tres`)

- **Curva de par.** El pico de 9,7 N·m a 6500 rpm y los 7,35 kW a 7500 rpm (9,36 N·m) son datos oficiales. La forma intermedia está reconstruida para un 2T de trabajo: más plana que la de la DT, sin «golpe» fuerte de cámara.
- **Masa.** 179 kg: 94 kg en seco, 9 kg de gasolina, 1 kg de aceite 2T y 75 kg del piloto. Centro de gravedad a 0,55 m, con el 45 % del peso delante.
- **Transmisión.** Cuatro marchas; embrague en baño de aceite de 26 N·m que engrana a 4200 rpm; cambio de 0,25 s.
- **Agarre y resistencias.** Llantas estrechas de calle: μ 0,95; Cd·A 0,40; frenada con tambores de 110 mm: 6,4 m/s².
- **Sonido.** Un cilindro, dos tiempos.
- **Resultado del estimador del juego.** 21,7 s a 90 km/h en el cuarto de milla; llega al corte (8200 rpm) en cuarta, algo por encima de los 85 km/h declarados.

## 3. Arquitectura 3D (módulo `cr_classic`, sobre el generador RXQ)

| Sistema | Piezas |
|---|---|
| **Motor 2T** | Cárter de fundición; cilindro y culata aleteados; carburador con fuelle a la caja de aire bajo el asiento; bomba de engrase en la tapa derecha con cable al puño; pedal de arranque |
| **Escape** | Tubo con cámara bajo el motor y silenciador cromados, por la derecha |
| **Chasis** | Cuna simple de tubo de acero; basculante de acero negro; dos amortiguadores cromados |
| **Frenos y ruedas** | Tambores de 110 mm con aletas, platos con leva, palanca y tope de reacción; cable delantero; varilla trasera al pedal; rines cromados de rayos de 18" |
| **Carrocería** | Depósito rojo; guardabarros bajos pintados; tapas laterales negras con placa; asiento corrido; faro redondo cromado |

Sin logotipos ni marcas registradas.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/ax100.glb`. Es modular, y la pintura roja se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_ax100.tres`, registrada en `scripts/core/game_settings.gd`.
- Prueba: `res://tools/test_rxq_bikes.tscn`. Pasan las 16 motos.
