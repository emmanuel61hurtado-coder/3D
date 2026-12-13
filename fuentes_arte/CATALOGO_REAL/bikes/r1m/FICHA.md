# Modelo #2 — Yamaha YZF-R1M (2025) · en el juego: «Vórtice 1000 M»

Superbike homologada para la calle con tetracilíndrico crossplane. Referencia de diseño: R1M de 2025. Las 3 vistas están en `renders/r1m_tres_vistas.png`.
Fuente única de verdad: [`specs/r1m.py`](../../specs/r1m.py). Este documento resume lo que contiene.

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | Tetracilíndrico en línea 4T, DOHC 16 válvulas, cigüeñal crossplane (270-180-90-180), bielas de titanio | ficha pública |
| Cilindrada | 998 cc | oficial |
| Diámetro × carrera | 79,0 × 50,9 mm | oficial Yamaha 2025 |
| Compresión | 13,0 : 1 | oficial Yamaha 2025 |
| Potencia | 200 CV (147,1 kW) a 13 500 rpm | ficha pública (UE) |
| Par | 113,3 N·m a 11 500 rpm | ficha pública (UE) |
| Alimentación | Inyección con inyectores dobles, acelerador electrónico YCC-T, admisión de longitud variable | ficha pública |
| Refrigeración | Líquida | ficha pública |
| Caja | 6 velocidades, embrague antirrebote asistido, quickshifter bidireccional | ficha pública |
| Relaciones | 2,600 · 2,176 · 1,842 · 1,579 · 1,381 · 1,250 | ficha de serie 2015+ |
| Primaria / secundaria | 1,634 (67/41) · 2,563 (41/16), cadena 530 | ficha de serie 2015+ |
| Desarrollo final total | 4,187 | calculado |
| Chasis | Doble viga Deltabox de aluminio; subchasis de magnesio; basculante de aluminio | ficha pública |
| Horquilla | Öhlins NPX 43 mm invertida, semiactiva ERS, 120 mm | ficha pública |
| Suspensión trasera | Öhlins TTX con bieletas, semiactiva, 120 mm | ficha pública |
| Freno delantero | 2 discos flotantes de 320 mm, pinzas monobloque radiales de 4 pistones, ABS en curva | ficha pública |
| Freno trasero | Disco de 220 mm | ficha pública |
| Neumáticos | 120/70 ZR17 · 200/55 ZR17, llantas de magnesio de 10 radios | ficha pública |
| Distancia entre ejes | 1405 mm | oficial Yamaha 2025 |
| Lanzamiento / avance | 24,0° / 102 mm | oficial Yamaha 2025 |
| Altura de asiento | 860 mm | ficha pública |
| Peso en orden de marcha | 205 kg | oficial Yamaha 2025 (452 lb) |
| Depósito | 17 L, de aluminio | ficha pública |

**Nota sobre las relaciones:** son las de serie desde 2015, y la 3.ª (35/19) da 1,842. No se encontró una tabla específica del modelo 2020+ que las cambie.

## 2. Física en el juego (`data/motorcycles/cr_r1m.tres`)

- **Curva de par.** El pico de 113,3 N·m a 11 500 rpm y la potencia de 200 CV a 13 500 rpm (104,0 N·m) son datos oficiales. La forma intermedia está reconstruida según la entrega del crossplane:
  - progresiva y llena, sin valles
  - empuje fuerte desde 8000 rpm
  - limitador a 14 400 rpm
- **Motor.** Sube de vueltas muy rápido (30 000 rpm/s) gracias a las bielas de titanio.
- **Masa.** 280 kg: 205 kg de la moto más 75 kg del piloto. Centro de gravedad a 0,56 m de altura (piloto agachado), reparto 50/50.
- **Transmisión.**
  - Quickshifter: 0,08 s por cambio
  - Control de salida: embrague a 6500 rpm
  - Capacidad del embrague: 270 N·m
- **Agarre y resistencias.**
  - Neumático hiperdeportivo con trasero de 200/55: μ 1,25. Es más alto que el 1,18 de la MT-09 por la huella más ancha.
  - Cd·A 0,30, por el carenado integral con el piloto agachado
- **Sonido.** Cuatro cilindros, cuatro tiempos, con el carácter irregular del crossplane.
- **Resultado del estimador del juego.** 12,27 s a 209 km/h en el cuarto de milla. Es más rápida que la MT-09 (12,50 s) y que la Hiper 1000 (12,33 s).
  - El estimador corre sin control de tracción, así que en las motos de 1000 cc el tiempo lo limita el agarre y no la potencia.
  - Con las ayudas del juego activadas, la diferencia de potencia se nota más.

## 3. Arquitectura 3D

Las 134 piezas suman 598 000 triángulos en el render y 146 000 en el GLB del juego.

| Sistema | Piezas |
|---|---|
| **Motor** | Tetracilíndrico inclinado 30° con cárter, bloque, culata y tapa de levas; 4 pipas de bobina; 4 cuerpos de aceleración hacia la caja de aire; tapas de alternador, embrague (con aro mecanizado) y piñón; bomba de agua; filtro de aceite; selector |
| **Refrigeración** | Radiador ancho con depósitos laterales, electroventilador, manguitos y abrazaderas |
| **Chasis** | Deltabox de vigas altas; anclajes de motor; placas del basculante; travesaños; subchasis; soporte de cúpula (araña) |
| **Suspensión** | Horquilla invertida con botellas doradas anodizadas; amortiguador dorado con muelle amarillo; basculante con bieletas |
| **Frenos y ruedas** | Discos flotantes de 320 mm y pinzas radiales; disco trasero de 220 mm; llantas de 10 radios en azul; neumáticos 120/70 y 200/55 |
| **Transmisión** | Piñón de 16 y corona de 41 dientes; cadena 530 eslabón a eslabón |
| **Escape** | 4 colectores con tinte térmico; precámara/catalizador bajo el motor; sondas lambda; silenciador corto lateral bajo el motor con tapa de titanio |
| **Carenado** (módulo `cr_sport`) | Cúpula afilada; parabrisas ahumado con junta y tornillos de titanio; toma de aire dinámica central con los faros LED dentro; luces de posición LED rasgadas siguiendo la superficie; carenados laterales de carbono con salida de aire y lamas; conductos del radiador; carenados inferiores y quilla de carbono; paneles interiores; alerones de doble plano; tornillería de titanio; guardabarros delantero y trasero de carbono |
| **Resto** | Depósito de aluminio cepillado; colín afilado; asiento del piloto con costura; asiento del pasajero; piloto LED; portamatrículas colgado del colín; semimanillares; tablero TFT tras el parabrisas; espejos en la cúpula con intermitente integrado; estriberas retrasadas; pedales; caballete |

Sin logotipos ni marcas registradas.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/r1m.glb`. Es modular, y la pintura principal (cúpula y colín) se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_r1m.tres`, registrada en `scripts/core/game_settings.gd`.
- Prueba: `res://tools/test_rxq_bikes.tscn`. Pasan las 12 motos.
