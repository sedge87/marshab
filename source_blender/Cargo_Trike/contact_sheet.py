"""Assemble the review sheet from the saved Cycles frames, without image synthesis."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
out=Path(__file__).resolve().parent/"previews"
labels=["Front three-quarter","Rear three-quarter","Side elevation","Rear elevation","Open carrier","Fork and front brake","Power and controls","Plan","Front elevation"]
thumb=(464,326);gutter=12
sheet=Image.new("RGB",(3*thumb[0]+4*gutter,3*(thumb[1]+37)+4*gutter),(27,32,34))
font=ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf",18)
draw=ImageDraw.Draw(sheet)
for i,(p,title) in enumerate(zip(sorted(out.glob("[0-9][0-9]_*.png")),labels)):
    x=gutter+(i%3)*(thumb[0]+gutter);y=gutter+(i//3)*(thumb[1]+37+gutter)
    sheet.paste(ImageOps.contain(Image.open(p).convert("RGB"),thumb,Image.Resampling.LANCZOS),(x,y))
    draw.text((x+3,y+thumb[1]+5),title,fill=(234,234,226),font=font)
sheet.save(out/"Cargo_Trike_contact_sheet.jpg",quality=93,subsampling=0)
