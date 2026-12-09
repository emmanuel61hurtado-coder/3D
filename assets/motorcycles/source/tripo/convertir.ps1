# Descomprime (EXT_meshopt_compression) y decuantiza (KHR_mesh_quantization) los .glb de Tripo para que Godot los importe.
# Uso: powershell -ExecutionPolicy Bypass -File convertir.ps1
$src = $PSScriptRoot
$dst = Split-Path $src -Parent
Get-ChildItem $src -Filter *_meshopt.glb | ForEach-Object {
    $out = Join-Path $dst ($_.Name -replace '_meshopt', '')
    Write-Host "Convirtiendo $($_.Name) -> $out"
    npx -y @gltf-transform/cli@4 copy $_.FullName $out
    npx -y @gltf-transform/cli@4 dequantize $out $out   # Godot no admite KHR_mesh_quantization
}
