"""Generate the Cyrillic enamel signs, shelf cards and package print. Run at repo root."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
from food_labels import package

atlas = Image.new("RGB", (2048, 2304))
ivory, red, teal = "#fff1c7", "#a5261c", "#145250"
def text(x, y, label, size, color, width=460):
    while True:
        font = ImageFont.truetype("/usr/share/fonts/google-noto/NotoSans-CondensedBlack.ttf", size)
        if font.getlength(label) <= width:
            break
        size -= 2
    draw.text((x, y), label, font=font, anchor="mm", fill=color)

departments = ["КОЛБАСЫ", "МОЛОКО", "ХЛЕБ", "С О К И", "КАССА", "БАКАЛЕЯ",
               "КОНСЕРВЫ", "ЧАЙ • КОФЕ", "НЕ ТРОГАТЬ!", "ВЫХОД", "ГАСТРОНОМ № 17", "ВХОД",
               "ЯЙЦО", "СЫРЫ", "САХАР", "КРУПЫ"]
for i in range(32):
    bg, ink = (red, ivory) if i in (0, 4, 10, 12) else (teal, ivory)
    if i in (2, 3, 8, 13): bg, ink = ivory, red
    panel = Image.new("RGB", (512, 256), bg)
    draw = ImageDraw.Draw(panel)
    draw.rectangle((10, 10, 501, 245), outline=ink, width=5)
    if i < 16:
        text(256, 123, departments[i], 125, ink)
        for x in [24, 488]:
            for y in [24, 232]:
                draw.ellipse((x-4,y-4,x+4,y+4), "#735338")
    else:
        panel = package(i-16)
    atlas.paste(panel,(i%4*512,i//4*256))
# A second half-row of compact price slips for the shelf edges.
for i, price in enumerate(["18","32","46","85","96","1–20","2–10","3–40"]):
    panel = Image.new("RGB",(256,128),ivory)
    draw = ImageDraw.Draw(panel)
    draw.rectangle((4,4,251,123),outline=red,width=4)
    text(128,58,price,91,"#2d2925",206)
    atlas.paste(panel,(i*256,2048))
atlas.save(Path("game/art/grocery.png"))
