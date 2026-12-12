from pathlib import Path
from PIL import Image,ImageOps,ImageDraw
HERE=Path(__file__).resolve().parent
names=['kit_front','kit_rear','kit_lamp','kit_hood','kit_feet','kit_printer']
canvas=Image.new('RGB',(1500,1060),(28,34,38));draw=ImageDraw.Draw(canvas)
for i,name in enumerate(names):
    im=Image.open(HERE/'previews'/f'{name}.png').convert('RGB')
    im=ImageOps.contain(im,(500,500));x=i%3*500;y=i//3*530
    canvas.paste(im,(x+(500-im.width)//2,y));draw.text((x+15,y+507),name.replace('_',' ').title(),fill=(230,234,235))
canvas.save(HERE/'previews/Kit_Equipment_Bench_contact_sheet.jpg',quality=94)
