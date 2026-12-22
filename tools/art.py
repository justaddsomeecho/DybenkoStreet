from PIL import Image,ImageDraw,ImageFilter,ImageFont,ImageChops,ImageEnhance
import random as R, math,subprocess
R.seed(88)
dst='game/art/'
grain=Image.frombytes('RGBA',(1024,1024),subprocess.check_output(['/tmp/dybenko_noise']))
grain.save(dst+'noise.png')
def font(s):
 return ImageFont.truetype('/usr/share/fonts/google-noto/NotoSans-CondensedBlack.ttf',s)
def stamp(im,box,txt,fg):
 x,y,w,h=box
 ft=font(130)
 a,b,c,d=ft.getbbox(txt)
 mask=Image.new('L',(c-a,d-b))
 ImageDraw.Draw(mask).text((-a,-b),txt,font=ft,fill=255)
 im.paste(fg,(x,y,x+w,y+h),mask.resize((w,h),Image.Resampling.LANCZOS))
def age(im,power=0.36):
 g=grain.getchannel('G').resize(im.size)
 n=grain.getchannel('B').resize(im.size)
 im=ImageChops.multiply(im,Image.blend(g,n,.5).point(lambda a: min(255,255-(166-a)*power)).convert('RGB'))
 return im
atlas=Image.new('RGB',(2048,2048))
def add(im,idx):
 atlas.paste(im.resize((512,256),Image.Resampling.LANCZOS),(idx%4*512,idx//4*256))
for i,(txt,bg,fg) in enumerate([
('Г А С Т Р О Н О М','#6e1010','#fff2c2'),('УЛИЦА ДЫБЕНКО','#123965','#f7f6df'),('С О Ю З П Е Ч А Т Ь','#034259','#fffdec'),('ТЕЛЕФОН','#98281b','#fff7cc'),('17   УЛ. ДЫБЕНКО','#251f18','#fffac2'),('ТРАМВАЙ','#11456c','#e4ede8'),('Х Л Е Б','#993b22','#ffe9b2'),('МИЛИЦИЯ','#163052','#f5ede1'),('34–16 ЛЕН','#c6c6b3','#181b21'),('1988','#ae1b11','#ffeebe'),('НЕ ВХОДИТЬ','#dad3bc','#91160c'),('ЛЕНИНГРАД','#0a4553','#d8b960'),('ПРОДУКТЫ','#20433c','#ffe6ab'),('24','#163955','#e2f0ec'),('2841','#972314','#fff6cf'),('П О Ч Т А','#11405a','#e9e9d4')]):
 im=Image.new('RGB',(768,256),bg)
 d=ImageDraw.Draw(im)
 d.rectangle((10,10,757,245),outline=fg,width=4)
 stamp(im,(38,49,692,158),txt,fg)
 for x in [22,746]:
  for y in [22,234]: d.ellipse((x-5,y-5,x+5,y+5),'#523d2d')
 for j in range(1250):
  x=R.randrange(768);y=R.randrange(256)
  d.line((x,y,x+R.randrange(1,6),y+R.randrange(3)),R.choice([bg,'#635444','#736451']))
 add(age(im,.56),i)
for i in range(8):
 im=Image.new('RGB',(512,256),'#e6d6ae')
 d=ImageDraw.Draw(im)
 title=['ПРАВДА','ИЗВЕСТИЯ','СМЕНА','ОГОНЁК','Ленинград','С НОВЫМ ГОДОМ!','К И Н О','ОБЪЯВЛЕНИЕ'][i]
 ink=R.choice(['#ac2012','#124052','#423331'])
 stamp(im,(16,12,480,51),title,ink)
 d.rectangle((14,71,498,75),ink)
 for x in range(14,490,98):
  for y in range(83,250,6):d.line((x,y,x+R.randint(67,90),y),'#5f5543',3)
 if i in (3,4,5,6):
  d.rectangle((80,80,330,255),ink)
  d.ellipse((105,98,220,213),'#ecbe65')
  for k in range(11):
   x=82+22*k
   d.rectangle((x,R.randrange(138,226),x+20,255),'#26212a')
  d.polygon([(255,100),(240,234),(277,234)],fill='#231e21')
 add(age(im),16+i)
for i in range(8):
 im=Image.new('RGB',(512,256),'#c3b790')
 d=ImageDraw.Draw(im)
 for x in range(512):
  q=0.7+.17*math.sin(x*.17)+.07*math.sin(x*.39)+R.random()*.06
  if (x>100+i*9 and x<405-i*14):q=1
  d.line((x,0,x,255),tuple(int(q*c) for c in [239,229,201]))
 if i%2:
  for y in range(0,200,9): d.line((0,y,512,y),'#977c68',4)
 if i%3==0:
  for x in range(8,512,24):
   h=R.randrange(8,50)
   d.rectangle((x,256-h,x+21,255),'#574e42')
 if i in (2,4,6):
  d.rectangle((157,0,162,63),'#4a433a')
  d.polygon([(132,52),(188,52),(210,93),(110,93)],fill='#736252')
  d.ellipse((144,88,174,116),'#fffffe')
 add(age(im,.25).filter(ImageFilter.GaussianBlur(2)),24+i)
atlas.save(dst+'print.jpg',quality=96,subsampling=0)
