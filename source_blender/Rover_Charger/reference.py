from pathlib import Path
import sys,bpy
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'Cargo_Trike'))
from studio import setup,aim
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent.parent/'assets/equipment/mars_rover_dock_v1/models/rover_charger.glb'))
setup();sc=bpy.context.scene;sc.cycles.samples=8;sc.render.resolution_x=800;sc.render.resolution_y=800
sc.camera.location=(3,4,2.6);aim(sc.camera,(0,0,.5));sc.camera.data.ortho_scale=2.4
sc.render.filepath=str(HERE/'reference.png');bpy.ops.render.render(write_still=True)
