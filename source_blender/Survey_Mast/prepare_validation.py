from pathlib import Path
HERE=Path(__file__).resolve().parent
source=HERE.parent/'Survey_Console'
v=(source/'validate.py').read_text()
v=v.replace("NAME='survey_console'","NAME='survey_mast'").replace('dims[0]-1.4','dims[0]-1.2').replace('dims[2]-1.0','dims[2]-1.2').replace('dims[1]-1.9','dims[1]-6.0')
v=v.replace("else:assert 'screen' in names and 'lamp' in names","else:assert any('regolith' in name for name in names)")
(HERE/'validate.py').write_text(v)
s=(source/'import_asset.py').read_text().replace('Survey_Console','Survey_Mast').replace('Survey console validation','Survey mast validation').replace('check_console.gd','check_mast.gd')
(HERE/'import_asset.py').write_text(s)
c=(source/'contact_sheet.py').read_text().replace("names=['front','rear','controls','screens','samples','frame']","names=['front','rear','side','head','footing','solar']").replace('Survey_Console_contact_sheet.jpg','Survey_Mast_contact_sheet.jpg')
(HERE/'contact_sheet.py').write_text(c)
