"""Generate seamless winter room tone, steps and distant metal resonances."""
import wave, random, math, array, os
R=random.Random(501)
dst="game/art/"
sr=24000
tau=math.tau
def write(name,data,scale):
 peak=max(map(abs,data))
 samples=array.array('h',(int(x*scale*32760/peak) for x in data))
 with wave.open(dst+name+'.wav','wb') as out:
  out.setnchannels(1)
  out.setframerate(sr)
  out.setsampwidth(2)
  out.writeframes(samples.tobytes())
def noise(duration):
 return [R.uniform(-1,1) for i in range(int(sr*duration))]
def low(signal,cut):
 alpha=1-math.exp(-tau*cut/sr)
 x=0
 out=[]
 for a in signal:
  x+=alpha*(a-x)
  out.append(x)
 return out
def band(signal,lo,hi):
 return [a-b for a,b in zip(low(signal,hi),low(signal,lo))]
def wind():
 n=noise(26)
 rumble=band(n,33,124)
 hiss=band(n,220,500)
 air=band(n,1150,4000)
 hum=low(n,90)
 out=[]
 for i in range(len(n)):
  t=i/sr
  gust=.5+.2*math.cos(.85*t)+.18*math.sin(1.43*t)+.13*math.cos(.26*t)
  a=math.sin(t*tau*78+1.6*math.sin(t*.6))
  b=math.sin(t*tau*77.74+math.sin(t*.87))
  drone=.009*(a+b)+.007*math.sin(t*tau*39)+.002*math.cos(t*tau*154)
  distant=.004*math.sin(t*tau*315+7*math.sin(t*1.6))*(.5+.5*math.sin(t*.69))
  out.append(drone+distant+rumble[i]*(.2+.65*gust)+hiss[i]*(.051+.16*gust)+air[i]*(.01+.024*gust)+.033*hum[i])
 fade=sr*3
 for i in range(fade):
  k=.5-.5*math.cos(math.pi*i/fade)
  out[i]=out[i]*k+out[-fade+i]*(1-k)
 write("wind",low(out[:-fade],1500),.45)
def step(snow,index):
 n=noise(.53)
 thud=band(n,55,176)
 scuff=band(n,430,2100)
 tap=band(n,1070,5900)
 crush=band(n,250,820)
 granular=[0.]*len(n)
 for i in range(110 if snow else 23):
  start=R.randrange(0,int(sr*.19))
  peak=R.uniform(.1,1.)
  for j in range(R.randint(9,115)):
   granular[start+j]+=peak*n[start+j]*math.exp(-j*.037)
 out=[]
 for i in range(len(n)):
  t=i/sr
  env=math.exp(-t*18)+.58*math.exp(-abs(t-.112)*26)
  foot=math.sin(t*tau*(83+27*math.exp(-t*24)))*math.exp(-t*36)
  a=.15*foot+thud[i]*1.18
  if snow:
   a=a*.76+crush[i]*(.67+.22*math.sin(t*286))+granular[i]*.29+scuff[i]*.13
  else:
   a+=.135*tap[i]*math.exp(-t*47)+.113*granular[i]+.146*scuff[i]
  out.append(a*env*min(1,t*113)+scuff[i]*.008*math.exp(-abs(t-.27)*24))
 write(('snow' if snow else 'heel')+str(index),low(out,3100 if snow else 2400),.55)
def chime():
 out=[]
 for i in range(sr*7):
  t=i/sr
  a=0
  for delay in [0,.297,1.94]:
   x=t-delay
   if x>0:
    for j,f in enumerate([478,480.7,779,1245,1655,2493,3026]):
     a+=math.sin(tau*x*f)*math.exp(-x*(1.71+.28*j))/(1+j)
  out.append(a)
 write('bell',out,.54)
def buzz():
 out=[]
 n=band(noise(3),1100,3500)
 for i in range(len(n)):
  t=i/sr
  out.append(math.sin(tau*100*t)+.36*math.sin(tau*150*t)+.21*math.cos(tau*350*t)+n[i]*(.28+.17*math.sin(tau*50*t)))
 write('hum',out,.43)
wind()
for i in range(3):
 step(True,i)
 step(False,i)
chime()
buzz()
