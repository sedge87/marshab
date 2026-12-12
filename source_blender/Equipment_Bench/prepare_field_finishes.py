from pathlib import Path
from random import Random
from PIL import Image
HERE=Path(__file__).resolve().parent
(HERE/'field_finishes').mkdir(exist_ok=True)
for key in ['basecolor','orm','normal']:
    im=Image.open(HERE.parent/'Cargo_Trike/finishes'/f'cargo_trike_{key}.png').resize((1024,1024),Image.Resampling.LANCZOS)
    if key=='basecolor':
        alpha=Image.new('L',(1024,1024),255);rng=Random(71)
        for tile in [14,15]:
            grain=Image.frombytes('L',(32,32),rng.randbytes(1024)).resize((256,256),Image.Resampling.BICUBIC)
            noise=list(grain.getdata());mask=Image.new('L',(256,256))
            mask.putdata([int(175*min(1,min(x,y,255-x,255-y)/45)*(.35+.65*noise[y*256+x]/255)) for y in range(256) for x in range(256)])
            alpha.paste(mask,(tile%4*256,tile//4*256))
        im=im.convert('RGBA');im.putalpha(alpha)
    im.save(HERE/'field_finishes'/f'kit_equipment_bench_{key}.png')
