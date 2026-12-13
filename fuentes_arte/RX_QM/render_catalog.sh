#!/bin/bash
# Reconstruye y renderiza las 3 vistas + lámina de cada moto del catálogo.
cd /c/3d/blender_motos/RX_QM
B="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
PCT=${PCT:-85}
SPP=${SPP:-128}
start=$(date +%s)
for b in "$@"; do
  mkdir -p bikes/$b/renders
  "$B" -b --factory-startup -P build_bike.py -- $b "C:/3d/blender_motos/RX_QM/bikes/$b/$b.blend" 2>&1 | grep -E "^BIKE|Traceback"
  for c in CAM_34_Frontal CAM_Lateral CAM_34_Trasera; do
    "$B" -b bikes/$b/$b.blend -P render_rx_qm.py -- $c "C:/3d/blender_motos/RX_QM/bikes/$b/renders/$c.png" $PCT $SPP 2>&1 | grep -E "^RENDERED|rror "
  done
  python triptych.py "C:\\3d\\blender_motos\\RX_QM\\bikes\\$b\\renders" "$b"
  echo "DONE $b $(( $(date +%s)-start ))s"
done
