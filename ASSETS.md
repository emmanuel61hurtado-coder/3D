# ASSETS
Todos los recursos externos tienen licencia CC0 (dominio público, uso comercial permitido, sin atribución obligatoria). Origen: Poly Haven (polyhaven.com).

| Recurso | Tipo | Ruta | Licencia |
|---|---|---|---|
| asphalt_track (2k) | Textura PBR | assets/textures/asphalt_track | CC0 |
| concrete_pavement (1k) | Textura PBR | assets/textures/concrete_pavement | CC0 |
| sparse_grass (1k) | Textura PBR | assets/textures/sparse_grass | CC0 |
| corrugated_iron (1k) | Textura PBR | assets/textures/corrugated_iron | CC0 |
| brick_wall_02 (1k) | Textura PBR | assets/textures/brick_wall_02 | CC0 |
| metal_plate (1k) | Textura PBR | assets/textures/metal_plate | CC0 |
| kloofendal_48d_partly_cloudy_puresky | HDRI 2k | assets/hdri | CC0 |
| industrial_sunset_puresky | HDRI 2k | assets/hdri | CC0 |
| kloppenheim_02_puresky | HDRI 2k | assets/hdri | CC0 |
| kloofendal_overcast_puresky | HDRI 2k | assets/hdri | CC0 |
| old_tyre, barrel_03, flood_lights | Modelos glTF 1k | assets/models | CC0 |

Descartados por coste (60k–950k triángulos por instancia, inviables en masa o en Android): concrete_road_barrier, shrub_01, pine_tree_01, island_tree_02. La barrera se genera en código con perfil New Jersey real y textura de hormigón escaneada.

## Provisionales con sustitución planificada
- **Motocicletas y piloto**: geometría procedural (`scripts/vehicles/motorcycle_view.gd`). Sustituir por modelos .glb de artista; los nodos-ancla (cámaras, ruedas, carenados) se mantienen.
- **Público**: siluetas instanciadas de baja poligonización. Sustituir por impostores/billboards con texturas de personas.
- **Sonido de motor**: sintetizado.

## Motocicletas (Mint, CC0 1.0 — uso comercial sin atribución obligatoria)
| Modelo | Uso | Ruta | Fuente |
|---|---|---|---|
| Naked Street Motorcycle | Street 125 | assets/motorcycles/source/naked_street.glb | https://mint.gg/free-3d-models/naked-street-motorcycle |
| Red Sport Bike Motorcycle | Sport 300 | assets/motorcycles/source/red_sport_bike.glb | https://mint.gg/free-3d-models/red-sport-bike-motorcycle |
| Blue Sport Bike Motorcycle | Rival Sport 300 | assets/motorcycles/source/blue_sport_bike.glb | https://mint.gg/free-3d-models/blue-sport-bike-motorcycle |

Son mallas únicas (~19k triángulos) generadas con IA: `ModelRig` separa en tiempo de carga neumático+llanta de cada rueda y orienta el modelo. Limitaciones: texturas algo difusas en primer plano; sin piloto.

Pendiente: **Sport Motorcycle (tevy.dev, CC0, 3 LOD y piezas separadas)** — usa compresión EXT_meshopt_compression que Godot no importa; requiere convertirlo con gltf-transform (`npx @gltf-transform/cli dequantize` + descompresión) antes de integrarlo.
