# Modelo #1 — Yamaha MT-09 (2024, 3.ª generación) · en el juego: «Tridente 890»

Hyper Naked con tricilíndrico CP3. Referencia de diseño: MT-09 de 2024. Las 3 vistas están en `renders/mt09_tres_vistas.png`.
Fuente única de verdad: [`specs/mt09.py`](../../specs/mt09.py). Este documento resume lo que contiene.

## 1. Ficha técnica

| Apartado | Valor | Origen |
|---|---|---|
| Motor | Tricilíndrico en línea 4T (CP3), DOHC 12 válvulas, cigüeñal crossplane a 120° | ficha pública |
| Cilindrada | 890 cc | oficial |
| Diámetro × carrera | 78,0 × 62,1 mm | oficial Yamaha 2024 |
| Compresión | 11,5 : 1 | oficial Yamaha 2024 |
| Potencia | 119 CV (87,5 kW) a 10 000 rpm | ficha pública |
| Par | 93 N·m a 7000 rpm | ficha pública |
| Alimentación | Inyección electrónica, acelerador electrónico YCC-T | ficha pública |
| Refrigeración | Líquida (radiador frontal curvo con electroventilador) | ficha pública |
| Caja | 6 velocidades, embrague antirrebote asistido, quickshifter | ficha pública |
| Relaciones | 2,571 · 1,947 · 1,619 · 1,381 · 1,190 · 1,037 | 1.ª y 2.ª alargadas en 2021 (ver nota) |
| Primaria / secundaria | 1,681 (79/47) · 2,813 (45/16), cadena 525 | manual de servicio |
| Desarrollo final total | 4,728 | calculado |
| Chasis | Doble viga Deltabox de aluminio fundido; subchasis de aluminio | ficha pública |
| Horquilla | KYB invertida 41 mm, 130 mm de recorrido, ajustable | ficha pública |
| Suspensión trasera | Monoamortiguador KYB con bieletas, 122 mm | ficha pública |
| Freno delantero | 2 discos flotantes de 298 mm, pinzas radiales de 4 pistones, ABS en curva | ficha pública |
| Freno trasero | Disco de 245 mm, pinza flotante de 1 pistón | ficha pública |
| Neumáticos | 120/70 ZR17 · 180/55 ZR17, llantas de aluminio de 10 radios | ficha pública |
| Distancia entre ejes | 1430 mm | oficial Yamaha 2024 |
| Lanzamiento / avance | 24,7° / 108 mm | oficial Yamaha 2024 |
| Altura de asiento | 825 mm | ficha pública |
| Peso en orden de marcha | 193 kg | oficial Yamaha 2024 |
| Depósito | 14 L | ficha pública |

**Nota sobre las relaciones:** la 3.ª a la 6.ª y la secundaria coinciden con el manual. La 1.ª (2,571) y la 2.ª (1,947) corresponden al cambio de 2021, cuando Yamaha alargó esas dos marchas; la generación anterior usaba 2,667 y 2,000. Conviene contrastarlas con un manual de 2024.

## 2. Física en el juego (`data/motorcycles/cr_mt09.tres`)

- **Curva de par.** El pico de 93 N·m a 7000 rpm y la potencia de 119 CV a 10 000 rpm (83,6 N·m) son datos oficiales. Los puntos intermedios están reconstruidos según la entrega lineal del CP3:
  - par alto desde 3000 rpm
  - meseta entre 6000 y 9000 rpm
  - caída por encima de 10 000 rpm, con el limitador a 11 000 rpm
- **Masa.** 268 kg: 193 kg de la moto más 75 kg del piloto. Centro de gravedad a 0,62 m de altura, con un 47 % del peso delante.
- **Transmisión.**
  - Quickshifter: 0,11 s por cambio
  - Embrague: engrana a 4200 rpm, capacidad de 200 N·m
  - Rendimiento de la transmisión: 0,91
- **Agarre y resistencias.**
  - Neumático deportivo de calle: μ 1,18 (con la convención del juego de temperatura de pista a 45 °C)
  - Cd·A 0,41, propio de una naked con el piloto erguido
  - Wheelie: tiende a levantar la rueda delantera (factor 0,45)
- **Sonido.** Tres cilindros, cuatro tiempos.
- **Resultado del estimador del juego.** 12,50 s a 199 km/h en el cuarto de milla. Queda entre la Supersport 600 (11,8 s) y la Hiper 1000 (12,3 s), en el mismo orden que en la realidad.

## 3. Arquitectura 3D (piezas reales, nada genérico)

Las 121 piezas suman 405 000 triángulos en el render (LOD alto) y 137 000 en el GLB del juego.

| Sistema | Piezas |
|---|---|
| **Motor CP3** | Cárter extruido con costillas de fundición y línea de junta mecanizada; bloque de 3 cilindros inclinado 16° con camisa de agua; culata; tapa de levas con tornillería; 3 pipas de bobina; 3 cuerpos de aceleración hacia la caja de aire; tapa de alternador (izq.); tapa de embrague con aro mecanizado (der.); tapa de piñón; bomba de agua; filtro de aceite estriado; eje del selector |
| **Refrigeración** | Panal del radiador con aletas (bump), depósitos laterales, electroventilador, manguitos superior e inferior con abrazaderas |
| **Chasis** | Pipa de dirección fundida; dos vigas de sección cajón variable; anclajes de motor a la culata; placas del basculante con buje del eje; travesaños (anclaje superior del amortiguador incluido); subchasis de tubo; tornillería |
| **Suspensión** | Horquilla invertida de 41 mm con tijas; basculante de aluminio fundido con travesaño y soporte de bieletas; bieletas tipo «rocker» con tirantes; amortiguador con muelle, cuerpo y asientos |
| **Ruedas y frenos** | Llantas de 10 radios con perfil de pestaña; neumáticos 120/70 y 180/55 con dibujo de calle; discos flotantes de 298 mm con 72 taladros, araña y 10 remaches flotantes por disco; pinzas radiales de 4 pistones con puente, pernos y orejetas a la botella; disco trasero de 245 mm con pinza flotante y brazo de reacción |
| **Transmisión** | Piñón de 16 y corona de 45 dientes aligerada; cadena 525 de eslabón a eslabón (placas y rodillos); patín y guardacadena |
| **Escape 3-1** | 3 colectores de acero con tinte térmico (cordones TIG en el central); precámara/catalizador bajo el motor; sondas lambda; silenciador corto lateral con tapa de titanio cepillado y doble salida |
| **Carrocería** | Depósito de 14 L; tomas de aire laterales en color; rejillas de admisión; cubre-radiadores; guardabarros delantero corto con soportes; colín afilado; asiento del piloto con costura perimetral; asiento del pasajero escalonado; guardabarros trasero en el basculante con portamatrículas |
| **Luces y mandos** | Faro LED compacto con proyector, bisel y DRL en V; ceja; tablero TFT; intermitentes; piloto LED; manillar cónico con puños, palancas y bomba de freno; espejos; estriberas con placa y talonera; estriberas de pasajero; pedales de cambio y freno con bomba; caballete lateral |

**Materiales PBR:**
- aluminio fundido pintado con microporosidad
- aluminio mecanizado y cepillado
- pintura metalizada con barniz
- plástico texturizado
- caucho
- acero inoxidable con degradado térmico
- titanio cepillado
- cuero con costura
- LED emisivos
- vidrio

Sin logotipos ni marcas registradas en el modelo.

## 4. Integración en el juego

- Modelo: `assets/motorcycles/catalogo_real/mt09.glb`. Es modular: las piezas de cada rueda cuelgan de su montaje (`MT09_MOUNT_*`) y giran con ella, y la pintura principal (`Paint_Main`) se puede cambiar de color en el garaje.
- Ficha: `data/motorcycles/cr_mt09.tres`, registrada en `scripts/core/game_settings.gd`.
- Prueba: `res://tools/test_rxq_bikes.tscn`. Con esta moto, las 11 pasan.

## 5. Cómo regenerarla

Construir el `.blend` de presentación:
```
blender -b --factory-startup -P build.py -- mt09 bikes/mt09/mt09.blend
```
Construir el GLB del juego:
```
blender -b --factory-startup -P build.py -- mt09 C:/3d/3D/assets/motorcycles/catalogo_real/mt09.glb
```
Generar la ficha `.tres`:
```
python make_tres.py mt09
```
Renderizar las 3 vistas y la lámina:
```
bash render_sheet.sh mt09
```
