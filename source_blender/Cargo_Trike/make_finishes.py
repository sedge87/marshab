"""Build the packed finish atlas, with wall and upward-facing variants per stock."""
from pathlib import Path
from random import Random
from PIL import Image, ImageChops, ImageDraw, ImageOps
OUT = Path(__file__).resolve().parent / "finishes"
OUT.mkdir(exist_ok=True)
S = 512
rng = Random(937)
STOCK = [
    ((226,224,211),147,5), ((64,78,81),142,65), ((158,172,177),94,208),
    ((46,49,47),209,0), ((76,85,84),191,0), ((100,115,118),125,114),
    ((44,52,56),151,48), ((84,66,54),218,0)]
def noise(n):
    return Image.frombytes("L",(n,n),rng.randbytes(n*n)).resize((S,S),Image.Resampling.BICUBIC)
def tint(im,s):
    return im.point(lambda k:min(255,int(k*s)))
def paint(im,rgb,mask):
    return Image.composite(Image.new("RGB",im.size,rgb),im,mask)
maps = [Image.new("RGB",(S*4,S*4)) for _ in range(3)]
rim = Image.new("L",(S,S))
rim.putdata([int(255*max(0,1-min(x,y,S-1-x,S-1-y)/36)**2) for y in range(S) for x in range(S)])
for stock,(base,rough,metal) in enumerate(STOCK):
    for upper in range(2):
        tile=stock*2+upper
        clouds=Image.blend(noise(12),noise(65),.42)
        grain=noise(S)
        fine=Image.blend(clouds,grain,.39)
        colour=ImageOps.colorize(fine,tuple(max(0,c-12) for c in base),tuple(min(255,c+12) for c in base))
        dust=ImageChops.add(tint(ImageChops.multiply(rim,noise(45)),.62),tint(clouds.point(lambda k:max(0,k-60)),(.64 if upper else .23)*(1.9 if stock==3 else 1)))
        dust=ImageChops.multiply(dust,Image.blend(grain,Image.new("L",(S,S),255),.42))
        # Shoulder rubber picks up oxide in islands, with a narrow splash line
        # on painted returns. Exposed faces retain their stock colour.
        deposits=Image.blend(clouds,noise(34),.30).point(lambda k:min(255,max(0,(k-118)*4)))
        if stock in (3,7):
            dust=ImageChops.add(dust,tint(ImageChops.multiply(deposits,grain),.82 if stock==3 else 1.12))
        if stock in (0,1,5):
            splash=ImageChops.multiply(rim,ImageChops.multiply(deposits,grain))
            dust=ImageChops.add(dust,tint(splash,1.35))
        colour=paint(colour,(157,108,78),dust)
        scratches=Image.new("L",(S,S))
        dr=ImageDraw.Draw(scratches)
        for i in range(410 if stock in (0,1,5) else 125):
            x,y=rng.randrange(S),rng.randrange(S)
            if i%3:
                if i%2: x=rng.choice([1,S-14])+rng.randrange(12)
                else: y=rng.choice([1,S-14])+rng.randrange(12)
            dr.line((x,y,x+rng.randrange(1,13),y+rng.randrange(-4,3)),fill=rng.randrange(32,158),width=rng.choice([1,1,2]))
        colour=paint(colour,(105,103,94) if stock==0 else (158,150,133),scratches)
        roughmap=ImageChops.add(fine.point(lambda k:int(rough*.78+k*rough*.00165)),tint(dust,.23))
        orm=Image.merge("RGB",(Image.new("L",(S,S),255),roughmap,ImageChops.subtract(Image.new("L",(S,S),metal),tint(dust,.4))))
        height=Image.blend(noise(S),noise(220),.55)
        if stock==4:
            weave=Image.new("L",(S,S)); weave.putdata([96+48*((x//2+y//2)%2) for y in range(S) for x in range(S)])
            height=Image.blend(height,weave,.8)
        dx=ImageChops.subtract(ImageChops.offset(height,1,0),height,4.5,128)
        dy=ImageChops.subtract(ImageChops.offset(height,0,1),height,4.5,128)
        normal=Image.merge("RGB",(dx,dy,Image.new("L",(S,S),253)))
        for atlas,im in zip(maps,(colour,orm,normal)): atlas.paste(im,(tile%4*S,tile//4*S))
for atlas,key in zip(maps,("basecolor","orm","normal")): atlas.save(OUT/f"cargo_trike_{key}.png")
