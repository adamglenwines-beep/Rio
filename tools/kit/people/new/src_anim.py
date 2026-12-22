# samples the game's own walk/idle from villager.glb -> npz (world rotations)
import bpy,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/home/claude/adamglenwines-beep/rio/godot/kit/people/test/villager.glb')
rig=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for t in rig.animation_data.nla_tracks: t.mute=True
S=bpy.context.scene; names=[b.name for b in rig.data.bones]; out={'names':np.array(names)}
k=rig.scale[0]
out['rest_h']=np.array([b.head_local for b in rig.data.bones])*k
out['rest_R']=np.array([np.array(b.matrix_local.to_3x3()) for b in rig.data.bones])
for a,n in(('Walk_Loop','walk'),('Idle_Loop','idle'),('Idle_Talking_Loop','talk')):
    act=bpy.data.actions[a]; rig.animation_data.action=act
    if act.slots: rig.animation_data.action_slot=act.slots[0]
    f0,f1=map(int,act.frame_range); R=[];H=[]
    for f in range(f0,f1):
        S.frame_set(f); bpy.context.view_layer.update()
        R.append([np.array(rig.pose.bones[x].matrix.to_3x3().normalized()) for x in names]); H.append([np.array(rig.pose.bones[x].head)*k for x in names])
    out[n+'_R']=np.array(R); out[n+'_h']=np.array(H); print(n,len(R))
np.savez('anim.npz',**out)
