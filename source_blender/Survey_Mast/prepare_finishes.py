from pathlib import Path
from PIL import Image
HERE=Path(__file__).resolve().parent
(HERE/'finishes').mkdir(exist_ok=True)
for key in ['basecolor','normal','orm']:
    im=Image.open(HERE.parent/'Equipment_Bench/finishes'/f'equipment_bench_{key}.png')
    if key=='basecolor':
        im=im.convert('RGBA')
        alpha=Image.open(HERE.parent/'Equipment_Bench/field_finishes/kit_equipment_bench_basecolor.png').getchannel('A')
        for tile in [14,15]:
            x=tile%4*256;y=tile//4*256
            patch=im.crop((x,y,x+256,y+256));patch.putalpha(alpha.crop((x,y,x+256,y+256)).point(lambda p:int(p*.32)))
            im.paste(patch,(x,y))
    im.save(HERE/'finishes'/f'survey_mast_{key}.png')
