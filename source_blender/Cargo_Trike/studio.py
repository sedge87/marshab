from fabrication import *
VIEWS=[
    ("01_front_quarter",(3.05,-4.05,2.12),(0,-.04,.64),3.49),
    ("02_rear_quarter",(-3.3,4.15,2.47),(0,.06,.66),3.52),
    ("03_side",(4.8,0,.75),(0,0,.75),3.30),
    ("04_rear",(0,5,.71),(0,0,.71),2.47),
    ("05_cargo",(1.85,3.10,3.38),(0,.72,.91),2.31),
    ("06_front_suspension",(-2.26,-2.22,1.20),(0,-.86,.69),1.54),
    ("07_power_and_controls",(2.2,-.57,1.53),(0,-.11,.76),1.68),
    ("08_plan",(0,0,6),(0,0,0),3.38),
    ("09_front",(0,-5,.75),(0,0,.75),2.65)]
def aim(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def setup():
    sc=bpy.context.scene
    studio=collection("06   |   Photographic stage (excluded from export)")
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.0007))
    ground=bpy.context.object; ground.name="Cyclorama";ground.users_collection[0].objects.unlink(ground);studio.objects.link(ground)
    m=bpy.data.materials.new("Studio graphite");m.use_nodes=True
    bs=next(n for n in m.node_tree.nodes if n.type=="BSDF_PRINCIPLED");bs.inputs["Base Color"].default_value=(.051,.065,.071,1);bs.inputs["Roughness"].default_value=.76;ground.data.materials.append(m)
    def softbox(name,loc,size,power,col):
        data=bpy.data.lights.new(name,"AREA");data.energy=power;data.shape="DISK";data.size=size;data.color=col
        o=bpy.data.objects.new(name,data);studio.objects.link(o);o.location=loc;aim(o,(0,0,.58))
    softbox("Diffusion sail",(-3,-3,5.4),4.2,470,(1,.92,.81))
    softbox("Front bounce",(3,-1.5,3.1),3.0,193,(.80,.90,1))
    softbox("Long rim",(1,3.5,4.0),3.4,610,(1,.88,.76))
    sc.world=bpy.data.worlds.new("Soft grey surround");sc.world.use_nodes=True
    bg=next(n for n in sc.world.node_tree.nodes if n.type=="BACKGROUND");bg.inputs[0].default_value=(.39,.45,.52,1);bg.inputs[1].default_value=.35
    sc.render.engine="CYCLES";sc.cycles.samples=20;sc.cycles.use_denoising=True;sc.cycles.max_bounces=5
    sc.render.resolution_x=1280;sc.render.resolution_y=900;sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="PNG";sc.view_settings.view_transform="AgX"
    cam=bpy.data.objects.new("Studio camera",bpy.data.cameras.new("Studio camera"));studio.objects.link(cam);sc.camera=cam
    cam.data.type='ORTHO'; view(sc,VIEWS[0])
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active;sp.region_3d.view_rotation=cam.rotation_euler.to_quaternion();sp.region_3d.view_distance=4.2;sp.region_3d.view_location=(0,0,.62);sp.overlay.show_overlays=False
def view(sc,shot):
    name,pos,target,extent=shot;cam=sc.camera;cam.location=pos;aim(cam,target);cam.data.ortho_scale=extent
    if name=="08_plan": cam.rotation_euler=(0,0,0);cam.data.ortho_scale=4.35
