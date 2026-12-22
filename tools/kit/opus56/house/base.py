"""the game's present pieces, put together with flat game colours; used for 'today' pictures"""
import sys;sys.path.insert(0,'/home/claude/w')
from cmp_ao import *
K='/home/claude/rio/godot/kit/'
COL=dict(Plaster=(.60,.36,.17,.9),Trim=(.62,.56,.45,.8),Sill=(.55,.50,.42,.8),Frame=(.70,.68,.62,.5),Glass=(.05,.08,.10,.12),Interior=(.02,.018,.015,1),Shutter=(.045,.19,.10,.6),Iron=(.03,.03,.032,.5),Door=(.14,.07,.03,.6),Stone=(.36,.34,.31,.9),Wood=(.20,.12,.06,.8),Terracotta=(.48,.20,.09,.9),TerracottaAged=(.45,.24,.14,.9),Plant=(.06,.16,.03,.7),PlantDark=(.03,.09,.02,.7),PlantLight=(.13,.25,.05,.7),FlowerRed=(.60,.03,.02,.6),FlowerPink=(.70,.10,.22,.6),Soil=(.05,.03,.02,1))
def get(f,nodes,loc=(0,0,0)):
    old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=K+f+'.glb');out=[]
    N=[o for o in bpy.data.objects if o not in old]
    keep=[o for o in N if o.type=='MESH' and (o.name.split('.')[0] in nodes or (o.parent and o.parent.name.split('.')[0] in nodes))]
    for o in keep:
        w=o.matrix_world.copy();o.parent=None;o.matrix_world=Matrix.Translation(loc)@w;out.append(o)
    for o in N:
        if o not in keep:bpy.data.objects.remove(o)
    for o in out:
        for m in o.data.materials:
            c=COL.get(m.name.split('.')[0])
            if c and 'Principled BSDF' in m.node_tree.nodes:p=m.node_tree.nodes['Principled BSDF'];[m.node_tree.links.remove(l) for l in p.inputs['Base Color'].links];p.inputs['Base Color'].default_value=(*c[:3],1);p.inputs['Roughness'].default_value=c[3];p.inputs['Metallic'].default_value=0
    return out
def today():
    win=(0,0,0);get('window_2400_upper',['Wall','Surround'],win);z=json_attach
if __name__=='__main__':pass
def bay(kind,x,z,poor=False):
    o=(x,0,z)
    if kind in('win_up','win_gr'):
        f='window_2400_upper' if kind=='win_up' else 'window_2400_ground';zz=z+.85 if kind=='win_up' else z+GZ
        get(f,['Wall','Surround'],o);get('shutter_1000x1600',['ShutL_Open','ShutR_Open'],(x,0,zz));get('props/plants/windowbox_flowers',['Box1000_Geranium'],(x,0,zz))
    if kind=='door':get('door_2400_ground',['Wall','Surround'],o)
    if kind=='balc':get('balcony_2400_upper',['Wall','Balcony','Surround'],o);get('shutter_1050x2300',['ShutL_Open','ShutR_Open'],(x,0,z+.05))
GZ=.95
def facade():
    bay('win_gr',-1.2,0);bay('door',1.2,0);bay('balc',-1.2,3.3);bay('win_up',1.2,3.3)
