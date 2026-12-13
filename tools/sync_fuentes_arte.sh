#!/bin/bash
# Copia al repo las fuentes del generador de motos (C:\3d\blender_motos): scripts, fichas y vistas previas.
# No copia binarios pesados (.blend, renders a resolución completa, GLB intermedios).
# Uso: bash tools/sync_fuentes_arte.sh   (después: git add fuentes_arte && git commit)
set -e
SRC=/c/3d/blender_motos
DST=/c/3d/3D/fuentes_arte
for d in RX_QM CATALOGO_REAL; do
  (cd "$SRC/$d" && find . -type f \( -name "*.py" -o -name "*.md" -o -name "*.sh" -o -name "*_tres_vistas_preview.jpg" \) \
     -not -path "*/__pycache__/*" -not -path "./previews/*") | while read -r f; do
    mkdir -p "$DST/$d/$(dirname "$f")"
    cp "$SRC/$d/$f" "$DST/$d/$f"
  done
done
echo "fuentes_arte sincronizado"
