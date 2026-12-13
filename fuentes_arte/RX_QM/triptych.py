# Une las tres vistas en una lámina de presentación con rótulos (PIL).
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import sys
D = sys.argv[1] if len(sys.argv) > 1 else r"C:\3d\blender_motos\RX_QM\renders"
NAME = sys.argv[2] if len(sys.argv) > 2 else "RX_QM"
views = [("CAM_34_Frontal", "VISTA 3/4 FRONTAL"), ("CAM_Lateral", "VISTA LATERAL"), ("CAM_34_Trasera", "VISTA 3/4 TRASERA")]
ims = [Image.open(f"{D}\\{v}.png").convert("RGB") for v, _ in views]
w, h = ims[0].size
gap = 10
sheet = Image.new("RGB", (w * 3 + gap * 2, h), (12, 12, 12))
font = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", int(h * 0.034))
for i, (im, (_, label)) in enumerate(zip(ims, views)):
    x = i * (w + gap)
    # degradado inferior para el rótulo
    grad = Image.new("L", (w, int(h * 0.16)))
    for yy in range(grad.height):
        grad.paste(int(170 * (yy / grad.height) ** 1.6), (0, yy, w, yy + 1))
    dark = Image.new("RGB", grad.size, (0, 0, 0))
    im.paste(dark, (0, h - grad.height), grad)
    d = ImageDraw.Draw(im)
    tw = d.textlength(label, font=font)
    ty = int(h * 0.915)
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text(((w - tw) / 2 + 2, ty + 3), label, font=font, fill=(0, 0, 0, 200))
    im.paste(sh.filter(ImageFilter.GaussianBlur(3)), (0, 0), sh.filter(ImageFilter.GaussianBlur(3)))
    d.text(((w - tw) / 2, ty), label, font=font, fill=(245, 245, 245))
    sheet.paste(im, (x, 0))
sheet.save(f"{D}\\{NAME}_tres_vistas.png")
sheet.resize((sheet.width // 2, sheet.height // 2), Image.LANCZOS).save(f"{D}\\{NAME}_tres_vistas_preview.jpg", quality=92)
print("OK", sheet.size)
