from pathlib import Path
import sys,bpy
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent.parent/'assets/equipment/mars_observation_v1/models/camera_mast.glb'))
setup();sc=bpy.context.scene;sc.cycles.samples=12
sc.render.resolution_x=900;sc.render.resolution_y=1000
sc.camera.location=(7,10,7);aim(sc.camera,(0,0,3.0));sc.camera.data.ortho_scale=7.0
sc.render.filepath=str(HERE/'reference.png');bpy.ops.render.render(write_still=True)
