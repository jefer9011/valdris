from pathlib import Path
import random,math,wave,struct,json
root=Path(__file__).resolve().parents[1];sr=24000;seconds=25;n=sr*seconds
rng=random.Random(8147)
channels=[]
for channel in range(2):
 data=[0.0]*n;low=0.;soft=0.
 for i in range(n):
  noise=rng.uniform(-1,1);low=.994*low+.006*noise;soft=.69*soft+.31*noise
  envelope=.8+.12*math.sin(i/sr*.73+channel)+.07*math.sin(i/sr*1.7)
  data[i]=(low*.75+soft*.025)*envelope
 # Log snaps and small ember ticks: short, noisy, damped bursts, independent positions.
 for count,amp,decay in [(50,.33,.035),(210,.055,.009)]:
  for j in range(count):
   start=rng.randrange(n);strength=amp*rng.uniform(.3,1);length=int(sr*decay*5)
   filtered=0.
   for k in range(min(length,n-start)):
    t=k/sr;filtered=.45*filtered+.55*rng.uniform(-1,1)
    attack=min(1,k/7)
    data[start+k]+=strength*attack*math.exp(-t/decay)*(filtered+.15*math.sin(t*math.tau*rng.uniform(170,240)))
 # 1 s equal-power overlap; its end continues into sample 1 s, the loop beginning.
 overlap=sr;body=data[overlap:24*sr]
 blend=[]
 for i in range(overlap):
  t=i/(overlap-1);blend.append(data[24*sr+i]*math.cos(t*math.pi/2)+data[i]*math.sin(t*math.pi/2))
 channels.append(body+blend)
peak=max(abs(v) for ch in channels for v in ch);scale=.72/peak
path=root/'audio/sfx/refuge_fire.wav'
with wave.open(str(path),'wb') as w:
 w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr)
 w.writeframes(b''.join(struct.pack('<hh',int(channels[0][i]*scale*32767),int(channels[1][i]*scale*32767)) for i in range(len(channels[0]))))
print(json.dumps({'duration':24,'sample_rate':sr,'peak':.72,'method':'original offline noise layers and damped log/ember bursts; 1 s loop overlap'}))
