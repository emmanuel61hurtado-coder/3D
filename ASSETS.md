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
| asphalt_02, aerial_sand, cracked_concrete, red_brick_03, rusty_metal_02 (1k) | Texturas PBR (escenarios) | assets/textures | CC0 |
| kloofendal_48d_partly_cloudy_puresky | HDRI 2k | assets/hdri | CC0 |
| industrial_sunset_puresky | HDRI 2k | assets/hdri | CC0 |
| kloppenheim_02_puresky | HDRI 2k | assets/hdri | CC0 |
| kloofendal_overcast_puresky | HDRI 2k | assets/hdri | CC0 |
| old_tyre, barrel_03, flood_lights | Modelos glTF 1k | assets/models | CC0 |

Descartados por coste (60k–950k triángulos por instancia, inviables en masa o en Android): concrete_road_barrier, shrub_01, pine_tree_01, island_tree_02. La barrera se genera en código con perfil New Jersey real y textura de hormigón escaneada.

## Provisionales con sustitución planificada
- **Motocicletas y piloto**: geometría procedural (`scripts/vehicles/motorcycle_view.gd`). Sustituir por modelos .glb de artista; los nodos-ancla (cámaras, ruedas, carenados) se mantienen.
- **Público, autos, camionetas, furgonetas, avionetas, vallas, sillas**: mallas procedurales de `scripts/environments/mesh_kit.gd` (público animado por shader). Sustituir por modelos .glb CC0 de artista manteniendo las mismas transformaciones de MultiMesh.

## Paquetes del usuario (carpeta del proyecto)
- `Godot_Munecos_Modelos3D_Pista_Pack.zip` (arte del usuario): recortes RGBA de público y personal, usados como impostores en `assets/crowd/` (franjas de público tras valla/guardarraíl; juez con bandera, mecánicos y fotógrafo recortados individualmente). Shader propio `shaders/crowd_card.gdshader`; el script/escena del pack no se usa (sustituido por `VenueBuilder._card_strip/_staff`).
- `escenarios_drag_motos_claude_pack.zip` (arte propio del usuario): especificación de los 4 escenarios y 5 imágenes usadas como portadas del menú en `assets/ui/covers/` (escenas completas con motos y público: no aptas como fondo 3D).
- `50_motos_drag_3d_pack.zip`: 50 OBJ/STL de ~290 triángulos sin texturas ni ruedas separadas, idénticos dentro de cada grupo de 10. No integrados: su calidad es inferior a los modelos Mint actuales.
- **Sonido de motor**: sintetizado.

## Motocicletas (Mint, CC0 1.0 — uso comercial sin atribución obligatoria)
| Modelo | Uso | Ruta | Fuente |
|---|---|---|---|
| Naked Street Motorcycle | Street 125 | assets/motorcycles/source/naked_street.glb | https://mint.gg/free-3d-models/naked-street-motorcycle |
| Red Sport Bike Motorcycle | Sport 300 | assets/motorcycles/source/red_sport_bike.glb | https://mint.gg/free-3d-models/red-sport-bike-motorcycle |
| Blue Sport Bike Motorcycle | Rival Sport 300 | assets/motorcycles/source/blue_sport_bike.glb | https://mint.gg/free-3d-models/blue-sport-bike-motorcycle |

Son mallas únicas (~19k triángulos) generadas con IA: `ModelRig` separa en tiempo de carga neumático+llanta de cada rueda y orienta el modelo. Limitaciones: texturas algo difusas en primer plano; sin piloto.

Pendiente: **Sport Motorcycle (tevy.dev, CC0, 3 LOD y piezas separadas)** — usa compresión EXT_meshopt_compression que Godot no importa; requiere convertirlo con gltf-transform (`npx @gltf-transform/cli dequantize` + descompresión) antes de integrarlo.

## Menú principal
- `assets/ui/menu_background.png`: fondo del pack del usuario `DRAG_RACING_3D_Menu_Godot4.zip` (imagen generada aportada por el usuario).
- Garaje: texturas `concrete_pavement`, `corrugated_iron`, `metal_plate` y modelos `old_tyre`, `barrel_03` de Poly Haven (CC0), ya listados arriba.

## Motocicletas Tripo (generadas con Tripo Studio HD v3.1, ~20k caras, PBR)
Originales en `assets/motorcycles/source/tripo/*_meshopt.glb` (EXT_meshopt_compression); `tripo/convertir.ps1` los descomprime a `assets/motorcycles/source/<id>.glb`, que es lo que usan las fichas.
Street 125, Supersport 600, Hiper 1000 RR, Halcón 1300, Crucero 1200 y Pique 115 2T (nueva, pique colombiano).

## Drag 2T Pro (realista) — `assets/motorcycles/modular/d2r_drag_real.glb`
Base: "Enduro Motorcycle" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0.
Modificado (convertido a drag: plásticos/luces eliminados, llantas 17" con neumáticos de calle, chasis azul, horquilla dorada, montajes modulares).

## Motos realistas vinish.dev — `assets/motorcycles/vinish/*.glb`
Modelos de https://vinish.dev/free-3d-models/motorcycles, licencia CC BY 4.0 (crédito obligatorio):
"Scooter", "Vintage Motorcycle", "Enduro Motorcycle", "Cafe Racer", "Street Motorcycle", "Sport Motorcycle",
"Cruiser Motorcycle", "Touring Motorcycle" y "Chopper" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0.
Modificados: orientados a +Y, sin caballete, decimados (~45 % cuerpo / 70 % ruedas), ruedas en montajes giratorios,
pintura principal renombrada Paint_Main_* para el taller. Nombres en el juego ficticios (Brisa, Clásica, Cumbre,
Corsario, Furia, Vértice, Bravo, Andes, Diablo).
