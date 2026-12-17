"""Genera una salida breve: aire, siseo de brasas y un último crujido."""
from pathlib import Path
import math,random,wave,struct
root=Path(__file__).resolve().parents[1]
sr=24000;duration=.56;count=int(sr*duration);rng=random.Random(2718)
channels=[]
for channel in range(2):
 data=[];wind=0.;hiss=0.;previous=0.
 for i in range(count):
  t=i/sr;u=t/duration;noise=rng.uniform(-1,1)
  wind=.94*wind+.06*noise
  hiss=.42*hiss+.58*noise
  gust=(math.sin(math.pi*u)**1.3)*(.8+.2*math.sin(t*17+channel*.4))
  ember=math.exp(-t*13)*min(1,t/.012)*(hiss-previous)*.09
  snap=math.exp(-abs(t-.075-channel*.006)*170)*hiss*.08
  data.append((wind*.8*gust+hiss*.045*gust+ember+snap)*min(1,(duration-t)/.035))
  previous=hiss
 channels.append(data)
peak=max(abs(x) for ch in channels for x in ch);scale=.48/peak
with wave.open(str(root/'audio/sfx/refuge_departure.wav'),'wb') as w:
 w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr)
 w.writeframes(b''.join(struct.pack('<hh',int(channels[0][i]*scale*32767),int(channels[1][i]*scale*32767)) for i in range(count)))
print('refuge_departure.wav: 0.56 s, PCM estéreo, 24 kHz')
