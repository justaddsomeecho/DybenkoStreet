"""Typeset the paper props for case 47. All sizes below are in atlas texels."""
from pathlib import Path
from functools import lru_cache
import subprocess
import random
import sys
from PIL import Image, ImageDraw, ImageFont

out = Path(sys.argv[1])
random.seed(47)
atlas = Image.new("RGB",(2048,4096),'#dad3b9')
ink = '#24231f'
rubber = '#9b2b1d'
blue = '#263d61'
paper = '#e6d9b4'

@lru_cache(maxsize=None)
def font(name,size):
    fonts={'type':'Liberation Mono',
           'bold':'Liberation Mono:style=Bold',
           'heavy':'Noto Sans Condensed Black',
           'italic':'Liberation Serif:style=Bold Italic'}
    path=subprocess.check_output(['fc-match','-f','%{file}',fonts[name]], text=True)
    return ImageFont.truetype(path,size)

def card(i,bg,ratio):
    global sheet,d,slot
    slot=i
    sheet=Image.new("RGB",(1024,round(1024/ratio)),bg)
    d=ImageDraw.Draw(sheet)

def finish():
    atlas.paste(sheet.resize((1024,1024),Image.Resampling.LANCZOS),(slot%2*1024,slot//2*1024))

def txt(x,y,text,size,face='type',c=ink,anchor='mm'):
    d.text((x,y),text,fill=c,font=font(face,size),anchor=anchor)
def line(x,y,x1,y1,w=3,c=ink):
    d.line((x,y,x1,y1),fill=c,width=w)
def stamp(x,y,text,size,angle):
    face=font('heavy',size)
    w=int(face.getlength(text))+72
    h=int(size*1.72)
    s=Image.new('RGBA',(w,h))
    pen=ImageDraw.Draw(s)
    pen.text((w/2,h/2),text,fill=rubber,font=face,anchor='mm')
    pen.rectangle((1,1,w-2,h-2),outline=rubber,width=8)
    pen.rectangle((13,13,w-14,h-14),outline=rubber,width=2)
    for _ in range(w*h//14):
        px,py=random.randrange(w),random.randrange(h)
        pen.line((px,py,px+random.randrange(1,6),py),fill=(0,0,0,0))
    s=s.rotate(angle,expand=True,resample=Image.Resampling.BICUBIC)
    sheet.paste(s,(x-s.width//2,y-s.height//2),s)
def cross(x,y,w):
    line(x-w,y,x+w,y,round(w*.68),rubber)
    line(x,y-w,x,y+w,round(w*.68),rubber)

card(0,'#ceaf76',.73)
for x in [46,53,75]:line(x,0,x,1404,3,'#93754c')
txt(537,103,'ГУВД ЛЕНОБЛГОРИСПОЛКОМОВ',40,'bold')
txt(537,163,'НЕВСКИЙ РУВД',53,'heavy')
line(149,211,921,211,5)
txt(539,251,'СЛЕДСТВЕННЫЙ ОТДЕЛ',39,'type')
stamp(745,368,'СРОЧНО',56,9)
txt(527,554,'ДЕЛО № 47',136,'heavy')
line(148,651,915,651,5)
txt(535,711,'ул. Дыбенко',72,'bold',blue)
line(148,767,915,767,3)
txt(530,839,'Об обнаружении трупа',41,'type')
txt(531,899,'в подъезде жилого дома',41,'type')
for y in [1037,1159,1278]: line(159,y,917,y,2,'#766145')
txt(162,1009,'Начато',34,'type',ink,'lm')
txt(641,991,'17 декабря 1988 г.',47,'italic',blue)
txt(162,1126,'Окончено',34,'type',ink,'lm')
txt(162,1249,'На',34,'type',ink,'lm')
txt(820,1249,'листах',34)
finish()

card(1,paper,1.52)
d.rectangle((20,20,1003,653),outline=ink,width=8)
d.rectangle((35,35,988,638),outline=ink,width=2)
cross(159,175,89)
txt(604,116,'ГОРЗДРАВОТДЕЛ',59,'bold')
txt(605,206,'ЛЕНИНГРАД',48)
line(71,296,952,296,5)
txt(512,389,'М О Р Г',97,'heavy')
txt(512,540,'САНИТАР   № 016',76,'bold',blue)
finish()
for n in [1,2]:
    card(n+1,'#e3ad38',.94)
    d.rectangle((36,34,987,1052),outline=ink,width=19)
    txt(512,130,'ЛЕНИНГРАД  •  РУВД',65,'bold')
    line(98,208,928,208,12)
    txt(512,567,str(n),795,'heavy')
    for j in range(24):
        x=92+j*35
        d.rectangle((x,939,x+34,991),fill=ink if j%2==0 else paper)
    finish()

card(4,'#282929',.58)
d.rounded_rectangle((45,46,980,602),radius=60,fill='#131617',outline='#837c69',width=6)
txt(520,176,'ЭЛЕКТРОНИКА',102,'heavy',paper)
txt(512,297,'М К – 6 0',60,'bold','#cba878')
line(122,380,888,380,7,'#bba46f')
for a in range(12):
    d.rounded_rectangle((78+a*76,454,103+a*76,562),radius=9,fill='#07080a')
d.rounded_rectangle((86,696,938,1301),radius=48,fill='#535450',outline='#161919',width=14)
d.rounded_rectangle((136,748,888,1247),radius=24,fill='#d5ccaa',outline='#101010',width=5)
txt(512,819,'17 / XII  —  88',68,'italic',blue)
d.rectangle((136,880,888,929),fill='#b04923')
for x in [318,706]:
    for radius,c in [(129,'#1c1917'),(50,'#968c78'),(36,'#292822')]:
        d.ellipse((x-radius,1070-radius,x+radius,1070+radius),fill=c)
for x,t in [(180,'ЗАП'),(392,'ХОД'),(605,'СТОП'),(815,'ПАУЗА')]:
    txt(x,1452,t,48,'bold',paper)
finish()

card(5,'#ece0bd',1.31)
txt(510,87,'ПРОТОКОЛ  ОСМОТРА',65,'bold')
line(55,151,966,151)
txt(60,221,'17.XII.88   02 ч. 15 м.',53,'type',ink,'lm')
for j,t in enumerate(['Ул. Дыбенко, подъезд.','Изъято из левого','нагрудного кармана.']):
    txt(61,334+j*92,t,53,'type',blue,'lm')
    line(55,366+j*92,969,366+j*92,2,'#968d78')
stamp(720,635,'ВЕЩДОК  1',64,-7)
finish()

card(6,'#dbd4ba',8.)
for i in range(101):
    x=12+i*10
    line(x,3,x,58 if i%10==0 else 42 if i%5==0 else 30,3)
    if i%10==0 and i<100: txt(x+22,92,str(i//10),44,'bold')
finish()
# The final tile is a monochrome mask for the RAF's painted markings.
card(7,'black',1.)
def transfer(y,h,label,face='heavy',inverse=False):
    f=font(face,136)
    a,b,c,e=f.getbbox(label)
    mask=Image.new("L",(c-a,e-b))
    ImageDraw.Draw(mask).text((-a,-b),label,font=f,fill=255)
    d.rectangle((0,y,1023,y+h-1),fill="white" if inverse else "black")
    box=(36,y+h//6,988,y+h-h//6)
    sheet.paste("black" if inverse else "white",box,
                mask.resize((952,box[3]-box[1]),Image.Resampling.LANCZOS))
transfer(0,104,'СКОРАЯ  МЕДИЦИНСКАЯ  ПОМОЩЬ')
transfer(108,328,'03')
transfer(440,184,'56 11 МНД','bold',True)
transfer(628,128,'БСМП 14','bold')
transfer(760,256,'Латвия','italic',True)
finish()
(out/'cards.rgb').write_bytes(atlas.tobytes())
atlas.save(out/'cards.png')
