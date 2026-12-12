"""Align the authored geological face with the house glTF -Z convention."""
from pathlib import Path
import bpy,math
from mathutils import Matrix
here=Path(__file__).resolve().parent
rotation=Matrix.Rotation(math.pi,4,'Z')
for path in sorted((here/'blend').glob('*.blend')):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    model=bpy.data.objects[path.stem+'_rock']
    if model.get('front_is_minus_z',False):continue
    model.data.transform(rotation);model['front_is_minus_z']=True
    for ob in bpy.context.scene.objects:
        if ob.type in ('LIGHT','CAMERA'):ob.matrix_world=rotation@ob.matrix_world
    bpy.ops.object.select_all(action='DESELECT');model.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(here/'candidate'/(path.stem+'.glb')),export_format='GLB',use_selection=True,export_yup=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True)
