"""Original neighbourhood artwork. Run with Pillow, numpy, scipy and Noto.
The 24 plates have independent physical aspect ratios and equal atlas cells.
"""
from functools import lru_cache
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[1]
FONT_DIR = Path("/usr/share/fonts/google-noto")
FONT = ["Sans-CondensedBlack", "Sans-Condensed", "Serif-Bold", "Serif-Italic",
        "SansMono-Condensed", "Sans-ExtraCondensedBlack", "Sans-CondensedBold"]
RNG = np.random.default_rng(198812)
ATLAS = Image.new("RGB", (2048, 3072))
CREAM, PAPER, INK, BLUE = "#f4e3ba", "#f0e2bd", "#252728", "#163656"
RED, BRICK, SKY, CYAN = "#c5321d", "#8e291c", "#6db3bd", "#125861"
GOLD, BLACK, LIGHT = "#f7b139", "#131b24", "#f8f3d9"


@lru_cache(maxsize=256)
def font(variant, size):
    return ImageFont.truetype(str(FONT_DIR / ("Noto"+FONT[variant]+".ttf")), size)


class Plate:
    def __init__(self, number, width, height, color):
        self.number = number
        self.w, self.h = width, height
        self.im = Image.new("RGB", (width, height), color)
        self.d = ImageDraw.Draw(self.im)

    def label(self, pos, caption, px, color=INK, face=0, width=None, anchor="mm"):
        if width is None:
            width = self.w-44
        size = px
        while font(face, size).getlength(caption) > width and size > 6:
            size -= 1
        self.d.text(pos, caption, font=font(face, size), fill=color, anchor=anchor)

    def lines(self, y, copy, px, face=1, color=INK, gap=1.32):
        for line in copy:
            self.label((self.w//2, y), line, px, color, face)
            y += gap*px

    def rule(self, top, color, thickness=3, margin=18):
        self.d.rectangle((margin, top, self.w-margin, top+thickness), fill=color)

    def border(self, color, weight=4, inset=9):
        self.d.rectangle((inset,inset,self.w-inset,self.h-inset), outline=color, width=weight)

    def circle(self, x, y, r, color):
        self.d.ellipse((x-r, y-r, x+r, y+r), color)

    def star(self, x, y, r, color, sides=5, depth=.42):
        pts = []
        for j in range(2*sides):
            a = math.pi*j/sides
            radius = depth*r if j%2 else r
            pts.append((x+radius*math.sin(a),y-radius*math.cos(a)))
        self.d.polygon(pts, fill=color)

    def snow(self, count, y0=0, y1=476):
        for _ in range(count):
            x, y = RNG.integers([0,y0], [self.w,y1])
            r = float(RNG.choice([1,1,1,2,2,3,4]))
            self.circle(x, y, r, CREAM)

    def finish(self, distress=1.):
        # Offset print grain, creases, speckling and grime along exposed edges.
        data = np.array(self.im.resize((496,496), Image.Resampling.LANCZOS), dtype='f')
        h, w = data.shape[:2]
        y, x = np.indices((h,w))
        edges = np.minimum.reduce([x, y, w-x, h-y])
        dirt = nd.zoom(RNG.normal(size=(16,16)), 31, order=3)
        fibers = nd.zoom(RNG.normal(size=(124,62)), (4,8), order=1)
        wear = np.maximum(0., RNG.normal(size=(h,w))+.82*dirt-.072*edges-1.)
        fold = np.exp(-abs(x-250+.017*y)/2.5)+np.exp(-abs(y-227-.013*x)/2.4)
        scale = np.clip(1.-distress*(.028*dirt+.15*np.exp(-edges/29.)+.027*fibers+.19*wear), .43,1.08)
        flakes = RNG.uniform(size=(h,w)) < (.001+.026*np.exp(-edges/23.))*distress
        data *= scale[:,:,None]
        data += (RNG.normal(size=(h,w))*6.+distress*(fold*9.+flakes*77.))[:,:,None]
        padded = np.pad(np.clip(data,0,255).astype('u1'),((8,8),(8,8),(0,0)),mode='edge')
        ATLAS.paste(Image.fromarray(padded), (512*(self.number%4),512*(self.number//4)))


def administrative():
    for index, wording, color, size, face in [
        (0,"О Б Ъ Я В Л Е Н И Я",BRICK,(880,126),0),
        (1,"КВАРТИРЫ   49 – 96",BLUE,(690,164),6),
        (20,"КВАРТИРЫ   1 – 48",BLUE,(690,164),6),
        (23,"ШР – 158", "#383d39", (466,122),4)]:
        p = Plate(index,*size,color)
        p.border(CREAM,3)
        p.label((p.w//2, p.h*.463),wording,int(p.h*.68),LIGHT,face,p.w-79)
        for x in [22,p.w-22]:
            p.circle(x,p.h*.5,5,BLACK)
            p.circle(x,p.h*.5-2,3,"#938169")
        p.finish(.71)

    p = Plate(2, 448, 592, "#e5d7af")
    p.label((224,56),"УВАЖАЕМЫЕ ЖИЛЬЦЫ!",40,BRICK,6)
    p.rule(94,BRICK,4)
    p.lines(143,["В связи с ремонтом", "тепловых сетей", "20 декабря 1988 г.", "с 9 до 17 час.", "будет прекращена подача", "горячей воды."],29,4,gap=1.5)
    p.rule(429,INK,2)
    p.label((226,468),"Просим закрыть краны.",26,INK,3)
    p.label((328,537),"ЖЭК  № 12",24,BLUE,4,172)
    p.d.ellipse((47,453,163,569),outline="#44568b",width=4)
    p.d.ellipse((51,457,159,565),outline="#44568b",width=1)
    p.label((105,510),"Ж Э К",24,"#49537c",2)
    p.finish()
    p = Plate(3, 510, 366, "#f5e5bb")
    p.label((255,56),"О Б М Е Н",74,BLUE,2)
    p.rule(111,BLUE,2)
    p.lines(141,["Меняю две комнаты на квартиру.", "Желательно в Невском районе.", "Обращаться вечером, кв. 21."],24,3,BLUE)
    for x in range(12,510,54):
        p.d.line((x,251,x,366),fill="#8b806d",width=2)
        p.label((x+26,276),"кв.",20,BLUE,3)
        p.label((x+26,317),"21",26,BLUE,2)
    p.finish()
    p = Plate(4, 516, 460, "#e2bf56")
    p.border(INK,9)
    p.d.polygon([(76,314),(258,34),(440,314)],fill=INK)
    p.d.polygon([(112,296),(258,71),(404,296)],fill=GOLD)
    p.d.polygon([(272,93),(200,216),(277,194),(226,278),(306,169),(239,183)],fill=BLACK)
    p.label((258,366),"ОПАСНО  ДЛЯ  ЖИЗНИ",44,BLACK)
    p.label((258,413),"2 2 0   В",33,BLACK,6)
    p.finish(.75)
    p = Plate(5, 550, 418, LIGHT)
    p.border(CYAN,7)
    p.label((275,57),"ТЕЛЕФОН-АВТОМАТ",48,CYAN)
    p.rule(99,CYAN,5)
    p.lines(142,["Снимите трубку.", "Опустите монету 2 коп.", "Дождавшись сигнала,", "наберите номер."],32,6,CYAN)
    p.rule(317,CYAN,3)
    p.label((275,359),"Г О Р О Д С К А Я   С Е Т Ь",26,CYAN,4)
    p.finish(.59)
    p = Plate(6,512,512,"#77746b")
    for r,c in [(251,INK),(240,"#beb6a1"),(219,LIGHT),(126,INK),(115,"#78736d"),(98,LIGHT)]:
        p.circle(256,256,r,c)
    for j in range(10):
        theta = j*.53-.72
        x,y = 256+173*math.cos(theta),256-173*math.sin(theta)
        p.circle(x,y,36,INK)
        p.circle(x,y,31,LIGHT)
        p.label((x,y-3),str((j+1)%10),43,BLACK,6)
    p.label((256,209),"Л Г Т С",33,CYAN,6)
    p.d.line((177,247,335,247),fill=BLACK,width=3)
    p.label((256,273),"2  КОП.",39,BLACK,0)
    p.label((256,317),"1986",20,INK,4)
    p.finish(.52)
    p = Plate(7,480,650,PAPER)
    p.d.rectangle((0,0,480,112),fill=BLUE)
    p.label((116,50),"17",93,LIGHT)
    p.label((301,53),"ТРАМВАЙ",48,LIGHT,0,256)
    p.label((240,155),"УЛИЦА ДЫБЕНКО",38,BLUE)
    p.rule(190,BLUE,4)
    p.lines(225,["НАЧАЛО ДВИЖЕНИЯ     05.32", "ОКОНЧАНИЕ           00.19"],26,4)
    p.rule(295,INK,2)
    p.label((240,332),"ИНТЕРВАЛЫ ДВИЖЕНИЯ",30,BRICK)
    for j,word in enumerate(["05 – 07        12 мин.", "07 – 10         5 мин.", "10 – 16         9 мин.",
                             "16 – 19         5 мин.", "19 – 22        10 мин.", "22 – 00        15 мин."]):
        p.label((240,380+j*39),word,27,INK,4)
        p.rule(401+j*39,INK,1)
    p.finish()


def newspaper(number):
    p = Plate(number, 536, 714, "#dfd6b7" if number==8 else "#dbd8bb")
    ink = "#2f332a"
    p.label((268,26),"СУББОТА    •    17 ДЕКАБРЯ 1988    •    ЦЕНА 3 КОП.",17,ink,4)
    p.rule(44,ink,1)
    p.label((268,88),"ВЕЧЕР НА НЕВЕ" if number==8 else "НАШ РАЙОН",68,ink if number==8 else BRICK,2)
    p.rule(131,ink,6)
    p.rule(141,ink,2)
    p.label((268,173),"Зима вступает в свои права" if number==8 else "Праздник у самых дверей",36,ink,2)
    p.rule(204,ink,2)
    p.d.rectangle((19,220,344,396),fill="#969381")
    for x in range(20,318,38):
        y = int(RNG.integers(228,322))
        p.d.rectangle((x,y,x+36,380),fill=ink)
        for h in range(y+5,368,14):
            for m in range(3):
                if RNG.uniform()<.65:
                    p.d.rectangle((x+4+10*m,h,x+9+10*m,h+8),"#aaa785")
    for x in [57,118,266]:
        p.d.line((x,224,x+15,383),fill=ink,width=3)
    p.d.line((19,383,345,383),fill=ink,width=4)
    p.label((185,411),"Первые огни зимнего вечера.",14,ink,3)
    for x,y in [(19,432),(188,432),(357,220)]:
        for i in range(y,683,7):
            p.d.line((x,i,x+RNG.integers(112,158),i),fill=ink,width=2)
            for j in range(6):
                a=x+int(RNG.integers(3,146))
                p.d.line((a,i,a+3,i),fill=PAPER,width=2)
    p.rule(693,ink,3)
    p.finish()


def posters():
    p = Plate(9,512,708,"#0d3657")
    p.circle(153,190,126,CREAM)
    for x in range(-14,535,50):
        y=int(RNG.integers(222,357))
        p.d.rectangle((x,y,x+48,460),fill=CYAN)
        for row in range(y+7,411,24):
            for k in range(3):
                if RNG.uniform()>.63:
                    p.d.rectangle((x+4+16*k,row,x+10+16*k,row+12),GOLD)
    p.d.polygon([(0,385),(512,477),(512,708),(0,708)],fill=CREAM)
    for y in [12,25]:
        p.d.line((0,43+y,512,99+y),fill=INK,width=4)
    p.d.line([(210,266),(272,178),(219,95),(150,173),(210,266)],fill=BLACK,width=10)
    p.d.polygon([(60,285),(307,248),(535,376),(525,471),(305,553),(66,481)],fill=RED)
    p.d.polygon([(307,248),(535,376),(525,471),(305,553)],fill=BRICK)
    p.d.polygon([(60,285),(307,248),(307,385),(60,391)],fill=LIGHT)
    for j in range(2):
        x=76+j*114
        p.d.polygon([(x,302-15*j),(x+100,290-15*j),(x+100,371),(x,374)],fill=BLUE)
    for j in range(6):
        x=318+j*31
        p.d.polygon([(x,269+j*18),(x+23,283+j*18),(x+23,403+j*5),(x,397+j*5)],fill=GOLD)
    p.d.line((63,461,304,504),fill=INK,width=15)
    p.circle(176,426,27,GOLD)
    p.circle(176,426,16,LIGHT)
    p.d.rectangle((129,251,221,291),fill=BLACK)
    p.label((175,267),"17",34,LIGHT)
    p.snow(143)
    p.label((256,585),"ЗИМНИЙ",49,BRICK,6)
    p.label((256,642),"ЛЕНИНГРАД",84,BLUE,5)
    p.finish()

    p = Plate(10,512,708,"#af2922")
    p.d.ellipse((-148,433,712,1059),fill=CREAM)
    for x,y,w in [(100,343,132),(402,296,151),(245,77,280)]:
        for j in range(4):
            radius=w*(.28+.08*j)
            h=y+j*w*.279
            p.d.polygon([(x,h),(x-radius,h+w*.62),(x,h+w*.58),(x+radius,h+w*.62)], fill=CYAN)
            p.d.line([(x-radius,h+w*.62),(x,h+w*.58),(x+radius,h+w*.62)],fill=LIGHT,width=8)
        p.star(x,y,34 if w==280 else 16,GOLD)
    p.snow(155,0,520)
    p.label((256,531),"С НОВЫМ ГОДОМ!",50,BRICK)
    p.label((256,621),"1 9 8 9",103,RED,2)
    p.border(CREAM,3)
    p.finish()

    p = Plate(11,512,708,"#192828")
    p.d.polygon([(451,25),(0,310),(0,491),(469,83)],fill=GOLD)
    p.circle(299,262,165,BRICK)
    p.circle(305,250,163,CREAM)
    for i in range(6):
        a=i*math.tau/6
        p.circle(305+95*math.cos(a),250+95*math.sin(a),40,BLACK)
    p.circle(305,250,26,BRICK)
    p.d.line([(-50,420),(105,470),(320,424),(563,332)],fill=RED,width=96)
    for j in range(14):
        x=270+j*21
        for offset in [-32,32]:
            y=440+offset-(x-270)*.36
            p.d.rectangle((x,y,x+12,y+7),fill=LIGHT)
    p.label((256,572),"К И Н О",111,LIGHT)
    p.label((256,657),"СЕАНСЫ   17.00   •   19.30",33,GOLD,6)
    p.finish()

    p = Plate(12,512,708,BLUE)
    p.snow(171)
    p.circle(220,264,163,"#e6502b")
    p.d.ellipse((-117,150,596,378),outline=GOLD,width=18)
    p.d.ellipse((-94,159,576,356),outline=LIGHT,width=3)
    p.d.polygon([(184,489),(398,72),(420,13),(401,119),(275,492)],fill=LIGHT)
    p.star(421,62,54,GOLD,4,.26)
    p.d.rectangle((0,481,512,708),fill=RED)
    p.label((256,531),"ПЛАНЕТАРИЙ",59,LIGHT)
    p.rule(579,CREAM)
    p.label((256,628),"ЗВЁЗДНЫЙ ЗАЛ",43,LIGHT,1)
    p.label((256,677),"Л Е Н И Н Г Р А Д",20,CREAM,6)
    p.finish()

    p = Plate(13,512,708,"#bad5ca")
    for y in [83,117,166,328,404]:
        p.d.line((-15,y+211,520,y-22),fill=LIGHT,width=6)
    p.label((256,74),"К А Т О К",103,BLUE)
    p.d.polygon([(81,98),(196,98),(261,306),(109,322)],fill=RED)
    p.d.line((96,205,225,182),fill=CREAM,width=19)
    p.d.line((96,228,228,205),fill=CREAM,width=7)
    p.d.polygon([(75,295),(258,251),(307,339),(441,368),(478,422),(471,461),(96,485)],fill=BLUE)
    for x in range(5):
        h=303+x*20
        p.d.line((214+x*14,h+24,304+x*18,h-4),fill=LIGHT,width=8)
    for x in [128,188,353,403]:
        p.d.line((x,457,x+3,521-x*.06),fill=BLACK,width=11)
    p.d.line([(77,525),(453,499),(486,474)],fill=INK,width=12)
    p.d.rectangle((0,556,512,708),fill=BLUE)
    p.label((256,603),"МАССОВОЕ КАТАНИЕ",41,LIGHT,6)
    p.label((256,658),"С 10 ДО 22 ЧАСОВ",31,CREAM,1)
    p.finish()


def retail():
    for index in (14,16):
        p = Plate(index,512,708,RED if index==14 else CYAN)
        p.circle(264,304,193,GOLD)
        for i in range(-2,3):
            x=257+i*72
            h=103+abs(i)*40
            p.d.line((x,h,250+i*21,508),width=6,fill=BRICK)
            for k in range(9):
                y=h+k*27
                a=x-i*k*2.7
                for s in [-1,1]:
                    p.d.polygon([(a,y+28),(a+s*32,y-17),(a+s*9,y+33)],fill=LIGHT)
        p.d.rectangle((0,502,512,708),fill=LIGHT)
        p.label((256,571),"ХЛЕБ",105,BRICK)
        p.label((256,657),"БЕРЕГИТЕ КАЖДЫЙ ЛОМТИК" if index==14 else "ВСЕМУ ГОЛОВА",37,BLUE)
        p.finish()
    p=Plate(15,512,708,"#60aaaf")
    p.circle(265,286,187,CREAM)
    p.d.rounded_rectangle((154,179,340,524),radius=37,fill=BLUE)
    p.d.rounded_rectangle((165,177,349,518),radius=38,fill=LIGHT)
    p.d.rectangle((209,64,304,239),fill=LIGHT)
    p.d.rectangle((197,58,317,86),fill=BLUE)
    p.d.rectangle((165,294,349,410),fill=RED)
    p.label((256,346),"3,2 %",54,LIGHT)
    p.label((256,600),"МОЛОКО",99,BLUE)
    p.label((256,661),"КАЖДЫЙ ДЕНЬ",29,LIGHT,6)
    p.finish()
    for n,place,open_time,closed in [(17,"ГАСТРОНОМ","8 – 21","ПЕРЕРЫВ  14 – 15"),(21,"СОЮЗПЕЧАТЬ","7 – 20","ПЕРЕРЫВ  13 – 14")]:
        p=Plate(n,484,404,PAPER)
        p.border(RED,7)
        p.label((242,54),place,55,BRICK)
        p.rule(102,BRICK,4)
        p.label((242,140),"ЧАСЫ РАБОТЫ",30,INK,6)
        p.label((242,222),open_time,96,BLUE)
        p.rule(288,INK,2)
        p.label((242,339),closed,35,INK,1)
        p.finish(.71)
    p=Plate(18,512,708,BLUE)
    for x,y,r,c in [(88,148,136,RED),(345,269,199,GOLD),(425,94,105,LIGHT),(103,428,151,SKY)]:
        for i in range(24):
            a=i*math.tau/24
            rad=r*RNG.uniform(.65,1.22)
            for t in range(3,10):
                p.circle(x+math.cos(a)*rad*t*.1,y+math.sin(a)*rad*t*.1,5.5-t*.29,c)
        p.star(x,y,r*.89,CREAM,8,.162)
    p.d.polygon([(0,561),(512,472),(512,708),(0,708)],fill=CREAM)
    p.label((256,601),"1989",147,RED,0)
    p.finish()
    p=Plate(19,480,572,"#ead492")
    p.label((240,45),"ПРОПАЛ КОТ",60,INK,2)
    p.rule(98,INK,3)
    p.d.polygon([(98,120),(193,179),(281,179),(380,121),(360,298),(251,360),(127,302)],fill=INK)
    for s in [-1,1]:
        x=238+s*57
        p.circle(x,248,23,GOLD)
        p.d.ellipse((x-6,226,x+5,269),fill=INK)
        for j in range(3):
            p.d.line((242+s*29,296+j*5,238+s*209,281+j*32),width=3,fill=INK)
    p.d.polygon([(220,291),(254,291),(236,309)],fill=LIGHT)
    p.lines(403,["Чёрный, с белой лапкой.","Откликается на имя Филя.","Нашедших просим сообщить","в квартиру 84."],26,4)
    p.finish()


if __name__ == "__main__":
    administrative()
    newspaper(8)
    newspaper(22)
    posters()
    retail()
    ATLAS.save(ROOT/"game/art/district.jpg", quality=94, subsampling=0)
