from pathlib import Path
import bpy,sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from studio import aim
bpy.ops.wm.open_mainfile(filepath=str(HERE/'Kit_Equipment_Bench.blend'))
sc=bpy.context.scene;sc.cycles.samples=12
for name,pos,target,zoom in [('hood',(2,3,4),(0,0,1.42),1.90),('feet',(2.3,3,1.1),(0,0,.30),1.80),('printer',(1.8,3,1.8),(.47,-.05,1.08),.85)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'kit_{name}.png');bpy.ops.render.render(write_still=True)
