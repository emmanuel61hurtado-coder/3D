#!/bin/bash
# Construye y renderiza la lamina de 3 vistas de una moto del catalogo real: bash render_sheet.sh <id> [pct] [spp]
cd /c/3d/blender_motos/CATALOGO_REAL
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
R=/c/3d/blender_motos/RX_QM/render_rx_qm.py
id=$1; PCT=${2:-100}; SPP=${3:-160}
mkdir -p bikes/$id/renders
"$B" -b --factory-startup -P build.py -- $id "C:/3d/blender_motos/CATALOGO_REAL/bikes/$id/$id.blend" 2>&1 | grep -E "^BIKE|Traceback"
for c in CAM_34_Frontal CAM_Lateral CAM_34_Trasera; do
  "$B" -b bikes/$id/$id.blend -P $R -- $c "C:/3d/blender_motos/CATALOGO_REAL/bikes/$id/renders/$c.png" $PCT $SPP 2>&1 | grep -E "^RENDERED|rror "
done
python /c/3d/blender_motos/RX_QM/triptych.py "C:\\3d\\blender_motos\\CATALOGO_REAL\\bikes\\$id\\renders" "$id"
echo "DONE $id"
