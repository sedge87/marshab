from pathlib import Path
import bpy,sys
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from studio import aim
bpy.ops.wm.open_mainfile(filepath=str(HERE/'Equipment_Bench.blend'))
sc=bpy.context.scene;sc.cycles.samples=16
for name,pos,target,zoom in [('printer',(1.4,3,2.0),(.46,-.06,1.13),.80),('vice',(-1.8,3,2.3),(-.52,.19,1.02),.68),('frame',(-2.5,3,1.35),(0,0,.44),1.7)]:
    sc.camera.location=pos;aim(sc.camera,target);sc.camera.data.ortho_scale=zoom
    sc.render.filepath=str(HERE/'previews'/f'{name}.png');bpy.ops.render.render(write_still=True)
