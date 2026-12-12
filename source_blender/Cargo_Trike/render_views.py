from pathlib import Path
import sys
here=Path(__file__).resolve().parent
sys.path.insert(0,str(here))
from studio import bpy,VIEWS,view
sc=bpy.context.scene
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
draft="draft" in args
out=here/("iteration" if draft else "previews")
out.mkdir(exist_ok=True)
if draft:
    sc.render.resolution_percentage=48;sc.cycles.samples=5
for backend in ["OPTIX","CUDA","HIP","ONEAPI"]:
    try:
        cp=bpy.context.preferences.addons["cycles"].preferences
        cp.compute_device_type=backend;cp.refresh_devices()
        devices=[d for d in cp.devices if d.type==backend]
        if devices:
            for d in cp.devices: d.use=d.type==backend
            sc.cycles.device="GPU";print("Rendering on",backend,devices[0].name);break
    except (TypeError,RuntimeError): pass
ids=[int(a) for a in args if a.isdigit()]
for i,shot in enumerate(VIEWS,1):
    if ids and i not in ids: continue
    view(sc,shot);sc.render.filepath=str(out/(shot[0]+".png"))
    bpy.ops.render.render(write_still=True)
