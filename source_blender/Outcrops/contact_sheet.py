from pathlib import Path
from PIL import Image,ImageOps,ImageDraw,ImageFont
here=Path(__file__).resolve().parent/'previews'
font=ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',18)
for prefix,cols in [('outcrop',4),('chunk',4)]:
    files=sorted(here.glob(prefix+'_*.png'));rows=(len(files)+cols-1)//cols
    sheet=Image.new('RGB',(cols*380+16,(rows)*330+16),(26,31,33));draw=ImageDraw.Draw(sheet)
    for i,file in enumerate(files):
        x=16+(i%cols)*380;y=16+(i//cols)*330
        sheet.paste(ImageOps.contain(Image.open(file).convert('RGB'),(364,281)),(x,y))
        label=file.stem.split('_',1)[1].capitalize()
        draw.text((x+5,y+287),label,font=font,fill=(230,230,222))
    sheet.save(here/(prefix+'_contact_sheet.jpg'),quality=94)
