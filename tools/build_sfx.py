"""Original Valdris SFX: deterministic offline synthesis, no third-party samples."""
import math,random,wave,array,json
from pathlib import Path
SR=44100
OUT=Path(__file__).resolve().parents[1]/'audio/sfx/designed'; OUT.mkdir(parents=True,exist_ok=True)
DUR={'card_hover':.09,'card_draw':.24,'card_discard':.13,'card_play':.30,'card_attack':.16,'card_skill':.55,'card_power':1.10,'card_sanity':.90,'enemy_hit':.38,'player_hit':.45,'shield_block':.55,'shield_gain':.65,'enemy_attack':.42,'button_click':.12,'lore_reveal':1.25,'menu_glitch':.38,'victory':2.1,'defeat':2.0,'turn_end':.32}
LEVEL={'card_hover':.16,'card_draw':.30,'card_discard':.13,'button_click':.26,'card_play':.42,'card_attack':.22,'card_skill':.43,'card_power':.48,'card_sanity':.44,'enemy_hit':.66,'player_hit':.65,'shield_block':.55,'shield_gain':.42,'enemy_attack':.47,'lore_reveal':.40,'menu_glitch':.32,'victory':.52,'defeat':.48,'turn_end':.44}
def make(name,v):
 rng=random.Random(7140+v*731+list(DUR).index(name)*103); dur=DUR[name]; n=int(dur*SR); noise=[]; low=0.; mid=0.
 for i in range(n):
  white=rng.uniform(-1,1); low+=.035*(white-low); mid+=.28*(white-mid); noise.append((white,low,mid))
 phases=[rng.random()*math.tau for _ in range(8)]; tune=1+(v-1)*.028
 def modes(t,base,decay):
  return sum(math.sin(math.tau*base*r*t+phases[k])*math.exp(-t*(decay+k*1.6))/(k+1)**1.3 for k,r in enumerate([1,1.478,2.091,2.756,3.91,5.207]))
 def burst(t,at,width): return math.exp(-((t-at)/width)**2)
 samples=[]
 for i,(white,lo,mid) in enumerate(noise):
  t=i/SR; u=t/dur; air=white-mid; grain=mid-lo; x=0.
  if name=='turn_end':
   # Two dry mechanical knocks, no air/noise bed.
   for at,freq in [(0.,245),(.085,122)]:
    tt=t-at
    if tt>=0: x+=(math.sin(math.tau*freq*tt)*.65+math.sin(math.tau*freq*2.73*tt)*.2)*math.exp(-tt*45)*(1-math.exp(-tt*2400))
  elif name=='card_discard':
   # Short departing leaf: much lighter and faster than the draw gesture.
   x=(grain*1.2+air*.12)*burst(t,.035,.018)*(0.7+0.3*math.sin(t*790)**2)
  elif name=='card_attack':
   # Quiet tonal release, leaving the audible hit to the actual damage event.
   x=math.sin(math.tau*(270*t-470*t*t))*math.sin(math.pi*u)**2*math.exp(-t*16)
  elif name in ['enemy_hit','player_hit','enemy_attack']:
   # Weighted body and hard transient, without the rubbing/noisy launch texture.
   freq=63 if name=='player_hit' else 92
   x=.8*math.sin(math.tau*(freq*t+1.2*(1-math.exp(-t*65))))*math.exp(-t*22)*(1-math.exp(-t*1700))
   x+=.23*math.sin(math.tau*387*t)*math.exp(-t*110)*(1-math.exp(-t*3500))
   x+=lo*.9*math.exp(-t*65)*(1-math.exp(-t*2100))
  elif name=='shield_block':
   # High, inharmonic metal: no friction layer.
   x=.65*modes(t,685*tune,12)*(1-math.exp(-t*3000))
  elif name in ['card_skill','shield_gain']:
   # Smooth rising protective resonance, no percussive scrape.
   x=sum(math.sin(math.tau*(f*t+10*t*t)) for f in [196,294,393])*.2*math.sin(math.pi*u)**2*math.exp(-t*2)
  elif name=='card_sanity':
   # Detuned low beating swell, deliberately without paper or noise.
   x=sum(math.sin(math.tau*(f*t+1.2*math.sin(t*2))) for f in [55*tune,58*tune,111*tune])*.17*math.sin(math.pi*u)**1.5
   x+=.13*math.sin(math.tau*166*t)*math.sin(math.pi*u)**2
  elif name=='card_power':
   x=.35*modes(t,138*tune,2)*math.sin(math.pi*u)**1.1
   x+=.15*math.sin(math.tau*69*t)*math.sin(math.pi*u)**2
  elif name in ['card_draw','card_hover','card_play']:
   p={'card_draw':.085,'card_discard':.105,'card_hover':.025,'card_play':.065}[name]
   rub=burst(t,p,.035 if name!='card_hover' else .014)
   texture=.8*grain+.12*air
   flutter=.5+.5*math.sin(2*math.pi*(95*t+130*t*t))**2
   x=texture*rub*flutter*3 + .22*air*burst(t,p+.045,.009)
   if name in ['card_play','card_discard']: x+=.40*math.sin(2*math.pi*(135*t-65*t*t))*math.exp(-t*30)*(1-math.exp(-t*800))
  elif name in ['lore_reveal','victory','defeat']:
   dark=name in ['card_sanity','defeat']; base=(89 if dark else 164)*tune
   swell=math.sin(math.pi*u)**1.4
   x=.25*modes(t,base,1.7)*swell
   # Unstable bowed partials and breath, not a melodic notification beep.
   x+=sum(math.sin(math.tau*(base*r*t+.22*math.sin(t*(3+k)))) for k,r in enumerate([1.,1.006,1.498 if not dark else 1.07]))*.09*swell
   x+=grain*.8*burst(t,dur*.25,dur*.18)*(1+.3*math.sin(t*85))
   x+=.22*modes(t,base*2.17,5)*(1-math.exp(-t*220))
   if name=='victory': x+=.12*modes(max(0,t-.18),246,2)*math.sin(math.pi*u)**2
   if dark: x+=.15*math.sin(math.tau*(57*t-9*t*t))*swell
  elif name=='button_click':
   x=grain*burst(t,.012,.005)*2+.20*modes(t,430*tune,65)*(1-math.exp(-t*2000))
  elif name=='menu_glitch':
   x=(grain*.9+lo*2)*math.sin(t*170)**8*math.sin(math.pi*u)
  fade=min(1,t/.003,(dur-t)/.035); samples.append(math.tanh(x*1.3)*max(0,fade))
 peak=max(abs(x) for x in samples); gain=LEVEL[name]/max(peak,.001)
 pcm=array.array('h',(round(max(-.98,min(.98,x*gain))*32767) for x in samples))
 path=OUT/f'{name}_{v+1}.wav'
 with wave.open(str(path),'wb') as f: f.setparams((1,2,SR,0,'NONE','not compressed'));f.writeframes(pcm.tobytes())
 return samples,gain
report={}
for name in DUR:
 for v in range(3):
  samples,gain=make(name,v); report[f'{name}_{v+1}']={'duration':DUR[name],'peak':round(max(abs(x*gain) for x in samples),4),'rms':round(math.sqrt(sum((x*gain)**2 for x in samples)/len(samples)),4)}
Path(__file__).with_name('asset-checks.json').write_text(json.dumps(report,indent=2))
# Audition reel: draw, discard, attack, hit, block, skill, power, sanity, victory.
reel=array.array('h')
for name in ['turn_end','card_discard','card_draw','card_attack','enemy_hit','shield_block','card_skill','card_power','card_sanity']:
 with wave.open(str(OUT/f'{name}_1.wav'),'rb') as f: reel.frombytes(f.readframes(f.getnframes()))
 reel.extend([0]*int(SR*.35))
with wave.open(str(Path(__file__).with_name('valdris-nuevos-efectos.wav')),'wb') as f: f.setparams((1,2,SR,0,'NONE','not compressed'));f.writeframes(reel.tobytes())
print('57 WAV originales generados y verificados')
