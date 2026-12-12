from pathlib import Path
import subprocess,shutil,os,sys,hashlib,json
from validate import HERE,OUTDOOR,NAME
ROOT=HERE.parent.parent;REL=Path('assets/models/outposts' if OUTDOOR else 'assets/models/loop');STAGE=HERE/('engine_outdoor' if OUTDOOR else 'engine')
env=os.environ.copy();env['APPDATA']=str(ROOT/'.build_runtime/Roaming');env['LOCALAPPDATA']=str(ROOT/'.build_runtime/Local')
godot=ROOT/'.build_tools/Godot_v4.7.2-stable_win64_console.exe'
if '--install' not in sys.argv:
    (STAGE/REL).mkdir(parents=True,exist_ok=True)
    (STAGE/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Greenhouse planter validation"\n[rendering]\nrenderer/rendering_method="forward_plus"\n')
    for src in (ROOT/REL).glob(NAME+'*'):
        if src.is_file():shutil.copy2(src,STAGE/REL/src.name)
    shutil.copy2(HERE/'candidate'/f'{NAME}.glb',STAGE/REL/f'{NAME}.glb')
    with (HERE/('outdoor_import.log' if OUTDOOR else 'import.log')).open('w') as out:
        sidecar=STAGE/REL/f'{NAME}.glb.import'
        for attempt in range(2):
            if sidecar.exists():sidecar.write_text(sidecar.read_text().replace('meshes/generate_lods=true','meshes/generate_lods=false'))
            subprocess.run([str(godot),'--headless','--editor','--path',str(STAGE),'--import','--quit'],env=env,stdout=out,stderr=subprocess.STDOUT,check=True)
            if 'meshes/generate_lods=false' in sidecar.read_text():break
        assert 'meshes/generate_lods=false' in sidecar.read_text()
else:
    first_install=not (HERE/'OUTDOOR_INSTALLATION.json').exists()
    digest=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
    assert digest(HERE/'candidate'/f'{NAME}.glb')==digest(STAGE/REL/f'{NAME}.glb')
    backup=ROOT/('backups/Kit_Greenhouse_Planter/pre_upgrade_2026-12-07' if OUTDOOR else 'backups/Greenhouse_Planter/pre_upgrade_2026-12-07')
    for folder,sub in [(REL,'models'),(Path('.godot/imported'),'imported')]:
        for src in ((ROOT/folder).glob(NAME+'*') if first_install else []):
            if src.is_file():
                dst=backup/sub/src.name;dst.parent.mkdir(parents=True,exist_ok=True)
                if not dst.exists():shutil.copy2(src,dst)
        for src in (STAGE/folder).glob(NAME+'*'):
            if src.is_file():
                dst=ROOT/folder/src.name;tmp=dst.with_name(dst.name+'.new');shutil.copy2(src,tmp);os.replace(tmp,dst)
    assert digest(HERE/'candidate'/f'{NAME}.glb')==digest(ROOT/REL/f'{NAME}.glb')
    (HERE/('OUTDOOR_INSTALLATION.json' if OUTDOOR else 'INSTALLATION.json')).write_text(json.dumps(dict(path=str(REL/f'{NAME}.glb'),sha256=digest(ROOT/REL/f'{NAME}.glb')),indent=2))
    checks=[('source_blender/Greenhouse_Planter/check_outdoor.gd','outdoor_integration.log')]
    for script,log in checks:
        with (HERE/log).open('w') as out:
            subprocess.run([str(godot),'--headless','--path',str(ROOT),'--script','res://'+script],env=env,stdout=out,stderr=subprocess.STDOUT,check=True)
    print('Installed '+NAME+'; configured checks passed.')
