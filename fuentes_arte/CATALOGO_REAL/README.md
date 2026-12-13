# Catálogo Real — 13 motocicletas de producción

Proyecto aislado del catálogo anterior (RX_QM). Se trabaja una moto cada vez, en el orden de la lista.

| # | Modelo de referencia | Estado |
|---|---|---|
| 1 | Yamaha MT-09 (2024) | ✅ entregada: [ficha](bikes/mt09/FICHA.md) |
| 2 | Yamaha YZF-R1M (2025) | ✅ entregada: [ficha](bikes/r1m/FICHA.md) |
| 3 | Ducati Panigale V4 (2025) | ✅ entregada: [ficha](bikes/panigale_v4/FICHA.md) |
| 4 | BMW R 1200 S (2006) | ✅ entregada: [ficha](bikes/r1200s/FICHA.md) |
| 5 | Yamaha DT125 (exportación) | ✅ entregada: [ficha](bikes/dt125/FICHA.md) |
| 6 | Suzuki AX100 (Latinoamérica) | ✅ entregada: [ficha](bikes/ax100/FICHA.md) |
| 7 | Bajaj Pulsar NS 200 | pendiente |
| 8 | Yamaha BWS 125 | pendiente |
| 9 | Yamaha MT-03 | pendiente |
| 10 | Kawasaki Ninja 400 | pendiente |
| 11 | Yamaha XT 660R | pendiente |
| 12 | BMW S 1000 RR | pendiente |
| 13 | Suzuki Hayabusa | pendiente |

## Arquitectura (datos, ensamblaje y materiales están separados)

- **`specs/<id>.py` — datos.** Cada moto tiene un único diccionario `SPEC`:
  - `tech`: la ficha técnica real.
  - `physics`: la física del juego, sin parámetros compartidos entre motos.
  - `cfg`: la geometría 3D en metros.
  - `pal`: la paleta de colores.
- **`core/cr_modern.py` — ensamblaje visual.** Contiene `ModernBike`, una biblioteca de piezas de moto moderna:
  - motor en línea refrigerado por líquido
  - radiador
  - chasis de doble viga fundido
  - basculante con bieletas
  - llantas multirradio
  - discos flotantes y pinzas radiales
  - escape bajo el motor
  - paneles
  - faro LED y TFT
  - mandos

  Hereda de `RX_QM/rxq_bike.Bike` la horquilla, el manillar, neumáticos y llantas, la cadena y el depósito. Ninguna medida está escrita en el código: toda la forma sale de la ficha.
- **`core/cr_sport.py` — carenado integral.** Módulo de superdeportiva (`SportBike`): cúpula, parabrisas, toma de aire con faros LED, carenados laterales e inferiores, quilla y alerones. Se elige con `kind="sport"` en la ficha.
- **`core/cr_v4.py` — motor V4 portante.** `VBike`: V4 a 90° con dos bancadas, «Front Frame» atornillado a las culatas, basculante que pivota en el cárter y escape con la bancada trasera bajando por el lado derecho. Se elige con `kind="v4"`.
- **`core/cr_boxer.py` — bóxer con Telelever, Paralever y cardán.** `BoxerBike`: bicilíndrico opuesto aire/aceite con cilindros desplazados, celosía de acero, Telelever (brazo anclado al motor y amortiguador central), Paralever monobrazo con grupo cónico y tirante de reacción, sin cadena. La relación del cardán va en `physics.secondary_ratio`. Se elige con `kind="boxer"`.
- **`core/cr_classic.py` — clásica 2T de aire.** `ClassicBike` (sobre el generador RXQ): frenos de tambor con plato, leva, palanca, cable o varilla y tope de reacción; caja de aire bajo el asiento; cámara de expansión pintada; carenado de faro, tapas laterales portanúmero, pedal de arranque y bomba Autolube. Se elige con `kind="classic"`.
- **`core/cr_geom.py` — geometría.** Funciones para barridos de sección superelíptica, lofts y paneles de carrocería.
- **`core/cr_mats.py` — materiales.** PBR de moto moderna (fundición, mecanizado, fibra de carbono, LED, radiador…) sobre los de `rxq_mats`.
- **`core/cr_export.py` — exportación.** Genera el GLB para Godot: las piezas de cada rueda cuelgan de su montaje y los materiales se aplanan para glTF.
- **Scripts de trabajo:**
  - `build.py`: construye el `.blend` de presentación o el GLB.
  - `make_tres.py`: genera el `.tres` del juego.
  - `render_sheet.sh`: renderiza la lámina de 3 vistas.
  - `tools/render_detail.py`: hace planos de detalle con cámara libre.

Las motos de tipo distinto (bóxer con cardán, V4 con monobrazo, monocilíndricos 2T aleteados, scooter CVT) se resuelven con módulos nuevos que se añaden a `core/`. No se reutilizan piezas de otra clase de moto.
