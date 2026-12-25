"""Sixteen original printed designs for food packets, tins and bottle bands."""
import math
from PIL import Image, ImageDraw, ImageFont

BASE = "/usr/share/fonts/google-noto/Noto"
CREAM, RED, BLUE, GREEN = "#ffebbe", "#b92c19", "#194269", "#175947"
ORANGE, GOLD, PAPER, INK = "#d45728", "#f2ae3d", "#fff4d9", "#331c12"
PACKS = [
    (RED, "МУКА", "ПШЕНИЧНАЯ", "1 кг", GOLD),
    ("#328184", "РИС", "ШЛИФОВАННЫЙ", "900 г", "#d56b1d"),
    (GREEN, "ЧАЙ", "ГРУЗИНСКИЙ", "100 г", GOLD),
    ("#4d231e", "КОФЕ", "НАТУРАЛЬНЫЙ", "100 г", ORANGE),
    (BLUE, "СОЛЬ", "ПОВАРЕННАЯ", "1 кг", "#60969e"),
    ("#84391a", "ГРЕЧА", "ЯДРИЦА", "800 г", "#819039"),
    ("#57251b", "КАКАО", "ВЫСШИЙ СОРТ", "100 г", RED),
    ("#315786", "САХАР", "РАФИНАД", "500 г", RED),
    (GREEN, "ГОРОШЕК", "ЗЕЛЁНЫЙ", "400 г", "#84a934"),
    ("#274055", "ШПРОТЫ", "В МАСЛЕ", "160 г", GOLD),
    (RED, "ТОМАТ", "ПАСТА", "250 г", GREEN),
    ("#317da2", "МОЛОКО", "ПАСТЕРИЗОВАННОЕ", "3,2 %", RED),
    (GREEN, "КЕФИР", "МОЛОЧНЫЙ ЗАВОД", "2,5 %", "#72a765"),
    ("#af472a", "МАНКА", "КРУПА", "800 г", GOLD),
    (RED, "СОК", "ЯБЛОЧНЫЙ", "0,5 л", "#588e3b"),
    ("#93452c", "ПЕЧЕНЬЕ", "СЛИВОЧНОЕ", "200 г", "#508796"),
]


def package(i):
    bg, name, subtitle, weight, accent = PACKS[i]
    wrap = 8 <= i <= 12 or i == 14
    w, h = (710, 510) if wrap else (400, 556)
    img = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(img)
    x, y = (143, 254) if wrap else (200, 201)

    def label(xy, caption, px, color, width, face="Sans-CondensedBlack"):
        while px>8:
            f=ImageFont.truetype(BASE+face+".ttf",px)
            if f.getlength(caption)<width:
                break
            px-=2
        d.text(xy,caption,fill=color,font=f,anchor="mm")

    def dot(u,v,r,color):
        d.ellipse((u-r,v-r,u+r,v+r),fill=color)

    def poly(pts,color):
        d.polygon([(x+a,y+b) for a,b in pts],fill=color)

    d.rectangle((9,9,w-9,h-9),outline=CREAM,width=5)
    d.rectangle((18,18,w-18,h-18),outline=accent,width=3)
    if wrap:
        d.rectangle((255,122,692,388),fill=CREAM)
        label((476,70),subtitle,49,PAPER,389)
        label((476,239),name,124,bg,402)
        label((478,435),weight,59,CREAM,377,"Serif-Bold")
    else:
        d.rectangle((18,322,382,451),fill=PAPER)
        label((200,48),subtitle,34,CREAM,325)
        label((200,379),name,104,bg,327)
        label((200,482),weight,42,CREAM,322,"Serif-Bold")
        label((200,520),"Л Е Н И Н Г Р А Д",17,CREAM,335)
    dot(x,y,112,accent)
    dot(x,y,104,CREAM)
    if i in (0,1,5,13):
        for tilt in (-.39,0.,.39):
            def pos(dx,dy):
                return (x+dx*math.cos(tilt)-dy*math.sin(tilt),y+dx*math.sin(tilt)+dy*math.cos(tilt))
            d.line((pos(0,88),pos(0,-95)),fill=bg,width=5)
            for k in range(7):
                dy=-57+k*16
                for s in [-1,1]:
                    d.polygon([pos(0,dy+11),pos(18*s,dy-23),pos(21*s,dy-3),pos(7*s,dy+12)],fill=accent if i!=1 else bg)
    elif i in (2,3,6):
        d.ellipse((x+33,y-16,x+84,y+31),outline=bg,width=11)
        poly([(-66,-20),(64,-20),(39,50),(-40,50)],bg)
        d.ellipse((x-65,y-32,x+64,y-7),fill=accent)
        d.ellipse((x-72,y+51,x+72,y+65),fill=bg)
        for t in range(-1,2):
            d.line([(x+t*26+9*math.sin(a*.12),y-37-a) for a in range(48)],fill=bg,width=5)
    elif i in (4,7):
        for u,v in [(-34,28),(22,18),(-10,-28)]:
            a,r=x+u,y+v
            d.polygon([(a-34,r),(a,r-18),(a+34,r),(a+34,r+32),(a,r+49),(a-34,r+32)],fill=accent,outline=bg,width=2)
            d.polygon([(a-34,r),(a,r-18),(a+34,r),(a,r+17)],fill=PAPER,outline=bg,width=3)
            d.polygon([(a,r+17),(a+34,r),(a+34,r+32),(a,r+49)],fill=bg)
    elif i == 8:
        d.ellipse((x-89,y-35,x+91,y+41),fill=GREEN)
        for n in range(-2,3):
            dot(x+32*n,y+2,15,accent)
            dot(x+32*n-4,y-2,4,CREAM)
    elif i == 9:
        for dy in [-31,20]:
            poly([(-91,dy-21),(-91,dy+21),(-52,dy+3),(-5,dy+23),(69,dy+15),(89,dy-3),(48,dy-21),(-6,dy-20),(-52,dy-4)],bg)
            dot(x+54,y+dy-5,6,CREAM)
    elif i in (10,14):
        dot(x,y+8,69,"#dc3220")
        dot(x-29,y-17,13,"#ee8153")
        poly([(-4,-29),(-46,-72),(-3,-66),(6,-90),(17,-56),(62,-66),(40,-36)],accent)
    elif i in (11,12):
        poly([(-32,-76),(32,-76),(34,-30),(66,4),(60,69),(-63,69),(-66,5),(-35,-29)],bg)
        poly([(-28,-70),(26,-70),(28,-32),(60,6),(55,62),(-57,62),(-60,8),(-29,-28)],PAPER)
        d.rectangle((x-38,y-81,x+38,y-65),fill=accent)
        d.rectangle((x-57,y+3,x+56,y+35),fill=accent)
    else:
        dot(x,y,77,GOLD)
        for a in range(12):
            dot(x+63*math.cos(a*math.pi/6),y+63*math.sin(a*math.pi/6),6,bg)
        label((x,y),"1988",34,bg,103,"Serif-Bold")
    return img.resize((512,256),Image.Resampling.LANCZOS)
