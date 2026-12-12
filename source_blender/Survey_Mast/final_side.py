import bpy
from mathutils import Vector
from pathlib import Path
HERE=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(HERE/'Survey_Mast.blend'))
sc=bpy.context.scene
sc.camera.location=(10,0,6)
sc.camera.rotation_euler=(Vector((0,0,3))-sc.camera.location).to_track_quat('-Z','Y').to_euler()
sc.camera.data.ortho_scale=6.8
sc.render.resolution_x=1100;sc.render.resolution_y=1500
sc.render.filepath=str(HERE/'previews/side.png')
bpy.ops.render.render(write_still=True)
