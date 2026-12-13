# RX Quarter-Mile (proyecto aislado)

Moto de pique de cuarto de milla sobre plataforma RX 2T, modelada desde cero y por procedimientos en Blender 5.3.
Se presenta en un taller mecánico con render de Cycles en la CPU. No se usa Eevee porque el driver AMD actual lo cierra.

## Archivos
| Archivo | Qué hace |
|---|---|
| `build_rx_qm.py` | Reconstruye todo desde cero y guarda `RX_QM_v001.blend` |
| `rxq_lib.py` | Geometría: barridos con transporte paralelo, tornos, prismas biselados, tubos doblados, resortes |
| `rxq_model.py` | La moto, con 93 piezas en las colecciones `RXQ_*` y montajes `RXQ_MOUNT_*` |
| `rxq_mats.py` | Materiales físicos: pintura con escarcha y barniz, aluminio fundido con aristas pulidas, degradado térmico, cuero, caucho |
| `rxq_studio.py` | Taller (concreto desgastado, utilería, neumáticos y bidones CC0 de Poly Haven), luces y cámaras |
| `render_rx_qm.py` | Render de una cámara |
| `triptych.py` | Lámina con las 3 vistas y sus rótulos |

Reconstruir y renderizar:
```
blender -b --factory-startup -P build_rx_qm.py -- RX_QM_v001.blend
blender -b RX_QM_v001.blend -P render_rx_qm.py -- CAM_Lateral renders/CAM_Lateral.png 100 160
python triptych.py
```

## Especificación
- Batalla de 1,36 m con basculante de pique alargado y cercha para el monoamortiguador. Lanzamiento de 26°.
- Chasis tubular de 29 mm con doble cuna, en azul metálico candy.
- Horquilla invertida con tubos anodizados en oro, barras DLC y tijas CNC.
- Monoamortiguador con resorte rojo, depósito separado y platillos anodizados.
- Motor 2T con el cilindro inclinado 15°:
  - 10 aletas en el cilindro y 6 en la culata, con las aristas pulidas.
  - Cárter de aluminio fundido.
  - Tapas pulidas con tornillería Allen.
- Admisión: carburador de corredera de 28 mm y filtro cónico rojo plisado.
- Pipeta de expansión hecha en conos soldados con cordón TIG, con degradado térmico paja → bronce → púrpura → azul.
- Silenciador de titanio cepillado con remaches y placa.
- Ruedas:
  - Llantas de 17" de aluminio anodizado en negro.
  - 36 radios negros con cruce x3 y niples pulidos.
  - Neumáticos 2.50-17 y 90/80-17 con el dibujo en la geometría.
- Frenos de disco wave con agujeros mecanizados y pinzas rojas.
- Transmisión: cadena 428 dorada eslabón por eslabón, piñón de 14T y catalina de 42T aligerada.
- Tanque de línea RX con franjas blanco/oro y rotulación «RX 115» en relieve.
- Sillín drag de cuero con capitoné, vivo y costuras reales.

## Marca
La rotulación es «RX 115». El logotipo Yamaha es una marca registrada y no se incluye en un recurso para un juego comercial sin licencia. El texto es un objeto editable (`RXQ_BDY_TankLetter_*`).


## Catálogo paramétrico (8 motos)

Todas las motos salen del mismo generador procedural (`rxq_bike.py`, clase `Bike`), con una ficha por modelo en
`rxq_catalog.py` (geometría, mecánica y paleta). Nombres ficticios, sin marcas registradas.

| id | Nombre en el juego | Tipo | ET ¼ milla (estimador del juego) |
|---|---|---|---|
| rx_qm | RX Cuarto de Milla | Drag 2T 115 | 15.0 s |
| pique_4t_150 | Látigo 150 Pique 4T | Drag 4T, basculante largo, slick | 18.9 s |
| cafe_250 | Corsario 250 | Café racer 4T, colín, semimanillares | 15.8 s |
| scrambler_400 | Cumbre 400 Scrambler | Scrambler, escape alto, tacos, fuelles | 16.1 s |
| bobber_1200 | Diablo 1200 Bobber | V-twin, manillar ape, asiento solo con muelles | 15.4 s |
| enduro_250 | Raptor 250 Enduro 2T | Enduro 2T, rin 21", placa porta-número | 14.1 s |
| naked_600 | Nervio 600 Naked | Naked, rines de aleación, chasis rojo | 11.9 s |
| street_125 | Brisa 125 Urbana | Urbana de trabajo 4T | 21.3 s |

### Comandos
- Construir el .blend de presentación (taller + cámaras):
  `blender -b --factory-startup -P build_bike.py -- <id> bikes/<id>/<id>.blend`
- Renders finales + lámina de 3 vistas: `bash render_catalog.sh <id> [<id>...]` (PCT/SPP por variable de entorno)
- Exportar al juego (LOD liviano ~110-125k tris, materiales aplanados para glTF):
  `blender -b --factory-startup -P build_bike.py -- <id> C:/3d/3D/assets/motorcycles/rxq/<id>.glb`
- Fichas del juego: `python make_tres.py` → `C:/3d/3D/data/motorcycles/rxq_<id>.tres` (física basada en una ficha
  existente de la misma clase + ajuste de par/masa en `TUNE`).
- Prueba en Godot: escena `res://tools/test_rxq_bikes.tscn` (construye las 8 con MotorcycleView y guarda captura),
  `res://tools/et_rxq.gd` (tiempos de cuarto de milla).

### Añadir una moto nueva
1. Copiar una entrada de `rxq_catalog.py` y cambiar `cfg` (ver `DEFAULT` en `rxq_bike.py`) y `pal`.
2. Añadir su fila a `SPEC` en `make_tres.py` y su ruta a `MOTO_PATHS` en `scripts/core/game_settings.gd`.
3. Construir, exportar GLB, `python make_tres.py`, abrir Godot para importar.
