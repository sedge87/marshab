"""Clean 1024px PBR stock atlas: fine texture and sparse contact-edge wear."""
from pathlib import Path
from random import Random
from PIL import Image,ImageChops,ImageDraw,ImageOps
OUT=Path(__file__).resolve().parent/'finishes';OUT.mkdir(exist_ok=True)
S=256;rng=Random(619)
stocks=[((227,231,229),140,0),((76,90,97),155,12),((195,205,209),100,225),((50,59,64),206,0),((87,99,106),193,0),((135,150,160),135,170),((50,59,64),180,0),((142,94,67),225,0)]
maps=[Image.new('RGB',(1024,1024)) for _ in range(3)]
for stock,(rgb,rough,metal) in enumerate(stocks):
    for upper in range(2):
        grain=Image.frombytes('L',(S,S),rng.randbytes(S*S))
        colour=ImageOps.colorize(grain,tuple(c-3 for c in rgb),tuple(min(255,c+3) for c in rgb))
        if stock in (0,1,5):
            draw=ImageDraw.Draw(colour)
            for j in range(18):
                x=rng.choice([2,S-4]);y=rng.randrange(S)
                draw.line((x,y,x+rng.randrange(-1,2),y+rng.randrange(2,5)),fill=tuple(int(c*.8) for c in rgb))
        orm=Image.merge('RGB',(Image.new('L',(S,S),255),grain.point(lambda x:rough+int((x-128)*.025)),Image.new('L',(S,S),metal)))
        height=grain
        if stock==4:
            height=Image.new('L',(S,S));height.putdata([110+32*((x//2+y//2)%2) for y in range(S) for x in range(S)])
        normal=Image.merge('RGB',(ImageChops.subtract(ImageChops.offset(height,1,0),height,14,128),ImageChops.subtract(ImageChops.offset(height,0,1),height,14,128),Image.new('L',(S,S),255)))
        tile=stock*2+upper
        for atlas,im in zip(maps,(colour,orm,normal)):atlas.paste(im,(tile%4*S,tile//4*S))
for atlas,key in zip(maps,('basecolor','orm','normal')):atlas.save(OUT/f'equipment_bench_{key}.png')
