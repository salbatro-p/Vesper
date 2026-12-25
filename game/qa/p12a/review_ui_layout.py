"""Offline structural review from native control rectangles + real exported items.
Not Godot framebuffer pixels. Draws same card layout/colors using Pillow text/raster."""
import pathlib,json,re,math
from PIL import Image,ImageDraw,ImageFont
root=pathlib.Path.cwd();out=root/'qa/p12a/ui-review';out.mkdir(exist_ok=True)
samples=json.loads((root/'qa/p12a/control-layout-evidence.json').read_text())
items=json.loads((root/'scripts/vault.gd').read_text().split('const ITEMS=',1)[1].split('\nconst CONTRACTS',1)[0])
cols=[(120,224,204),(125,194,232),(219,173,76),(168,117,255),(97,224,232),(247,140,71)]
def font(sz,large=False):return ImageFont.truetype(str(root/'assets/fonts'/('BarlowCondensed.ttf' if large else 'SpaceGrotesk.ttf')),sz)
def rgb(v):return tuple(int(x*255) for x in v)
for cat in [6,7]:
 sample=next(x for x in samples if x['state']==f'vault {cat}')
 w,h=map(int,sample['size']);im=Image.new('RGB',(w,h+30),(3,9,15));d=ImageDraw.Draw(im)
 def txt(x,y,s,f=14,c=(226,239,239),large=False):d.text((x,y),s,font=font(f,large),fill=c,anchor='ls')
 def fit(x,y,s,f,width,c,large=False):
  while f>12 and font(f,large).getlength(s)>width:f-=1
  txt(x,y,s,f,c,large)
 def para(x,y,s,width,fs,c):
  line='';F=font(fs)
  for word in s.split():
   v=(line+' '+word).strip()
   if line and F.getlength(v)>width:txt(x,y,line,fs,c);y+=fs*1.25;line=word
   else:line=v
  if line:txt(x,y,line,fs,c);y+=fs*1.25
  return y
 def panel(x,y,cw,ch,bg,edge):
  d.rounded_rectangle((x,y,x+cw,y+ch),radius=7,fill=bg,outline=edge,width=1)
 teal=(87,227,198);bronze=(242,184,92);muted=(158,191,196);pale=(227,242,245)
 d.rectangle((0,0,w,5),fill=teal);txt(34,45,'ECHO VAULT',36,pale,True);txt(36,70,'FORGED RELICS   /   EARNED THROUGH PLAY',13,muted)
 txt(w*.43,45,'MASTERY  3 / 3',16,teal);txt(w*.43,69,'WORLD MASTERY 3   •   24 FUNCTIONAL DEVICES',12,muted)
 for i in range(3):d.rectangle((w*.43+i*38,80,w*.43+i*38+31,84),fill=teal)
 panel(w-258,16,225,74,(19,21,22),bronze);txt(w-242,40,'ECHO SHARDS',13,muted);txt(w-242,70,'1138' if cat==6 else '1070',30,bronze,True)
 d.line((34,96,w-34,96),fill=(51,100,112),width=1)
 for j,item in enumerate(items[cat*3:cat*3+3]):
  cw=(w-68-28)/3;x=34+j*(cw+14);y=159;ch=h-260;col=cols[(cat-6)*3+j];panel(x,y,cw,ch,(6,11,16),col)
  d.rectangle((x+13,y+14,x+16,y+53),fill=col);fit(x+25,y+31,item['name'],27,cw-45,pale,True);txt(x+25,y+51,'AVAILABLE • PERMANENT',12,muted)
  d.rectangle((x+16,y+65,x+cw-16,y+239),fill=(4,7,12))
  view=Image.open(root/'qa/p12a/device-review'/(item['id']+'.png')).convert('RGB');view=view.resize((248,166),Image.Resampling.LANCZOS)
  im.paste(view,(int(x+cw*.5-124),int(y+69)))
  fit(x+16,y+255,item['effect'],22,cw-32,col,True)
  detail_end=para(x+16,y+282,item['detail'],cw-32,16,pale)
  clue_end=para(x+16,y+348,item['clue'],cw-32,12,muted)
  # actual layouts from Godot; report graphic text overflow, not only button bounds
  if detail_end-20>y+332 or clue_end-15>y+ch-98:print('REVIEW TEXT CHECK',item['id'],detail_end,clue_end,'price line',y+ch-95)
  d.line((x+16,y+ch-95,x+cw-16,y+ch-95),fill=(58,97,112))
  txt(x+16,y+ch-72,f"{item['cost']} SHARDS",16,bronze);txt(x+cw-100,y+ch-72,'AFFORDABLE',12,muted)
 for j,b in enumerate(sample['buttons']):
  x,y,bw,bh=b['rect'];sel=j==3+cat
  panel(x,y,bw,bh,(21,47,51) if sel or j<3 else (12,27,39),teal if sel or j<3 else (62,93,101))
  tt=b['text'];fs=21 if j<3 else 18;F=font(fs,True);d.text((x+bw*.5,y+bh*.5),tt,font=F,fill=pale,anchor='mm')
 txt(34,h-68,'EXPEDITION EQUIPMENT' if cat==6 else 'PRECISION ENGINEERING',13,teal)
 txt(34,h-43,'ALL TIERS OPEN — EVERY INSTALL HAS A REAL EFFECT',18,pale,True)
 txt(34,h-22,'EARN SHARDS FROM WORLD TRUTHS, FIELDWORK, RELICS OR TRIALS. NO REAL MONEY.',11,muted)
 d.rectangle((0,h,w,h+30),fill=(30,40,47));txt(15,h+21,'OFFLINE LAYOUT REVIEW • NATIVE CONTROL RECTANGLES + BLENDER DEVICE GEOMETRY • NOT GAME PIXELS',12,muted)
 im.save(out/(f'vault-category-{cat}.png'))
# Actual selected world ledger control rectangles, generated only as a review.
rows=json.loads((root/'qa/p12a/ledger-data.json').read_text())
sample=next(x for x in samples if x['state']=='world ledger')
w,h=map(int,sample['size']);im=Image.new('RGB',(w,h+30),(3,9,15));d=ImageDraw.Draw(im)
def txt(x,y,s,f=14,c=(226,239,239),large=False):d.text((x,y),s,font=font(f,large),fill=c,anchor='ls')
def fit(x,y,s,f,width,c,large=False):
 while f>12 and font(f,large).getlength(s)>width:f-=1
 txt(x,y,s,f,c,large)
def para(x,y,s,width,fs,c):
 line='';F=font(fs)
 for word in s.split():
  v=(line+' '+word).strip()
  if line and F.getlength(v)>width:txt(x,y,line,fs,c);y+=fs*1.25;line=word
  else:line=v
 if line:txt(x,y,line,fs,c);y+=fs*1.25
 return y
row=rows[4];color=rgb(row['color']);roww=min(374,w*.30);right=34+roww+25;pwidth=w-right-34
d.rectangle((0,0,w,5),fill=bronze);txt(34,48,'CHRONOLOGY / WORLD LEDGER',33,pale,True);txt(35,77,'NECESSARY TRUTHS  6 / 6   •   HISTORIC ARCHIVES  6 / 6   •   FIELD TOOLS  3 / 3',14,teal)
for i,b in enumerate(sample['buttons']):
 x,y,bw,bh=b['rect'];col=rgb(rows[i]['color']) if i<6 else teal
 panel(x,y,bw,bh,(17,35,42) if i==4 else (9,18,28),col)
 label=b['text'];d.multiline_text((x+16,y+bh*.5),label,font=font(20 if i<6 else 21,True),fill=pale,anchor='lm',spacing=0)
panel(right,108,pwidth,h-202,(5,10,15),color);d.rectangle((right+12,120,right+16,175),fill=color)
fit(right+26,142,row['name'],31,pwidth-100,pale,True);txt(right+26,165,row['era'],13,color)
d.ellipse((w-34-68,128,w-34-18,178),outline=color,width=2)
txt(right+26,197,'TRUTH RESTORED',15,teal)
yy=max(para(right+26,225,row['lore'],pwidth-52,16,pale)+9,296)
txt(right+26,yy,'SEAM COORDINATES  X %dm • Z %dm'%(row['x'],row['z']),13,muted)
yy+=23;fit(right+26,yy,'REQUIRED  /  '+'    •    '.join(x.replace('_',' ').upper() for x in row['req'])+'    •    '+row['previous'].upper(),14,pwidth-52,teal)
yy+=32;fit(right+26,yy,'UTILITY  /  '+row['reward'],19,pwidth-52,color,True)
yy=para(right+26,yy+25,row['truth'],pwidth-52,14,pale)+9
q=row['fieldwork']
fit(right+26,yy,'FIELDWORK  /  '+q['title']+' • INSTALLED',16,pwidth-52,teal,True);yy+=21
txt(right+26,yy,q['utility'],13,muted);yy+=22
end=para(right+26,yy,q['story'],pwidth-52,12,pale)
print('LEDGER TEXT BOTTOM',end,'PANEL BOTTOM',108+h-202)
lane=108+h-202-45
d.line((right+44,lane,w-34-195,lane),fill=(64,91,96),width=2)
for i,rr in enumerate(rows):
 xx=right+44+(w-34-195-right-44)*i/5;cc=rgb(rr['color']);d.ellipse((xx-17,lane-17,xx+17,lane+17),outline=cc,width=1);d.ellipse((xx-5,lane-5,xx+5,lane+5),fill=cc)
txt(w-34-165,lane-7,'THE CONCORD',13,bronze);txt(w-34-165,lane+15,'CHOOSE COVENANT',13,teal)
txt(34,h-26,'6 TRUTHS + COVENANT  /  ORDER IS YOURS',12,muted)
d.rectangle((0,h,w,h+30),fill=(30,40,47));txt(15,h+21,'OFFLINE LAYOUT REVIEW • NATIVE CONTROL RECTANGLES + ACTUAL WORLD LEDGER DATA • NOT GAME PIXELS',12,muted)
im.save(out/'world-ledger.png')
