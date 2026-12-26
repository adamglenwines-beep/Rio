"""The numbers of a boat's rig as the movements need them, and a few boxes and sticks to look at them with."""
import shop,json,os,numpy as np
def rig(boat):
    p=shop.REPO+'godot/data/big_boats.json'
    return json.load(open(p))[boat]['rig'] if os.path.exists(p) else None
def rope(boat):
    """the rope man: his station is the deck straight below the pin, facing the bow (-y here); lean = how far the rope goes sideways for each metre up"""
    r=rig(boat)['rope_man'];a,b=np.array(r['rope_from'],float),np.array(r['rope_to'],float);d=(a-b)/(a[1]-b[1])
    g=dict(pin=b[1]-r['deck'],lean=(d[0],-d[2]),stand=.47,top=1.86,origin=(b[0],r['deck'],b[2]));g.update(FIT[boat]);h=rig(boat)['hatch'];g['hatch']=(-.20,(b[2]-(h['centre'][2]+h['length']/2)) if boat=='tartana' else .90,h['height']);return g
FIT=dict(tartana=dict(top=1.85),leudo=dict(stand=.39,top=1.74,gpull=.52,elbow=(.62,.15,-.8)))
def tiller(boat):
    """the helmsman: his station is the stern deck straight below the point where the tiller sits on the rudder's axis"""
    r=rig(boat);t=r['tiller'];a,b=np.array(r['rudder_axis'],float);ax=b-a;return dict(axis=(ax[0],-ax[2],ax[1]),out=OUT,tiller=t['hand'][1]-t['deck'],seat=r['helmsman']['seat'][1]-t['deck'],seat_x=SEAT_X,length=t['length'],origin=(0.,t['deck'],t['pivot'][2]))
OUT,SEAT_X=.85,-.62                                       # how far from the axis he holds the tiller; where his hips are, from the middle line
NET_Z=-1.55                                                   # half way between the two men who haul the net, along the boat
def net(boat):
    """the net over the rail, on the side of the poles: his station is the deck straight below the inner edge of the rail"""
    r=rig(boat);return dict(rail=.39,origin=(1.47,.41,NET_Z))
def way(boat,name):
    """T3-net: the ways between a station and the net (ways.py)"""
    import ways
    return ways.Way(name,dict(origin=(tiller if 'tiller' in name else rope)(boat)['origin'],net=net(boat)['origin']))
WAYS=('tiller_net','haul_tiller','rope_net','haul_rope')          # (try 2: haul_.. = the bag over the rail, then back; net_tiller and net_rope are no longer played)
def mover(what,boat):
    import moves
    if what in WAYS: return way(boat,what)
    if what=='guide': import hoist;return hoist.Guide()          # T3-hoist: the same for every boat, pier and hatch
    return dict(rope=moves.Rope,tiller=moves.Steer,net=moves.Net)[what](dict(rope=rope,tiller=tiller,net=net)[what](boat))
def box(a,b):
    a,b=np.array(a,float),np.array(b,float);V=np.array([[x,y,z] for z in(a[2],b[2]) for y in(a[1],b[1]) for x in(a[0],b[0])]);T=[(0,2,3),(0,3,1),(4,5,7),(4,7,6),(0,1,5),(0,5,4),(2,6,7),(2,7,3),(0,4,6),(0,6,2),(1,3,7),(1,7,5)];return V,np.array(T)
def stick(p,q,r0,r1=None,n=8):
    p,q=np.array(p,float),np.array(q,float);r1=r0 if r1 is None else r1;d=(q-p)/np.linalg.norm(q-p);x=np.cross(d,[1,0,0] if abs(d[0])<.9 else [0,1,0]);x/=np.linalg.norm(x);y=np.cross(d,x);a=np.arange(n)*2*np.pi/n;c=np.outer(np.cos(a),x)+np.outer(np.sin(a),y);V=np.vstack([p+c*r0,q+c*r1]);T=[(i,(i+1)%n,n+(i+1)%n) for i in range(n)]+[(i,n+(i+1)%n,n+i) for i in range(n)];return V,np.array(T)
WOOD=(80,120,165)
def scenery(s,what,m,t):
    V,T=box((-1.3,-1.2,-.03),(1.3,1.5,0));s.tris(V,T,(110,140,160))
    if what=='rope':
        L=m.L;s.tris(*stick(L.at(L.pin-.05),L.at(3.2),.014),(170,200,215));s.tris(*box((-.03,-.05,L.pin-.12),(.03,.05,L.pin-.05)),WOOD)
        ex,ey,ez=m.g['hatch'];s.tris(*box((-1.01,ey,0),(.09,ey+1.2,ez)),(100,150,190))
        off=L.at(3.)-L.at(0);s.tris(*stick(L.at(0)+[0,-.45,0],L.at(3.2)+[0,-.35,0],.13),WOOD)
    if what=='tiller':
        c,ax=m.stick(t);o=np.array([0,0,m.top]);s.tris(*stick(o,o+ax*m.g['length'],.035,.019),WOOD);s.tris(*stick(o-m.n*.9,o+m.n*.1,.05),WOOD);x=m.g['seat_x'];s.tris(*box((x-.35,-1.35,m.h-.05),(x+.10,-.2,m.h)),WOOD)
    if what=='net':
        s.tris(*box((-1.3,-.07,0),(1.3,0,m.g['rail'])),WOOD);p=m.at(0);s.tris(*stick(p,m.at(.75),.028),(120,140,90));s.tris(*stick(p,p+[0,-.35,-.9],.028),(120,140,90))
    if what=='guide':                                      # the line to the load, the ring and the sling with a board of 1.0 m under it
        import hoist
        if m.H0-.4<t<m.A-.3: s.tris(*stick(m.at(-.1),m.at(3.),.009),(170,200,215))
        if m.A-.3<t<m.D:
            r=np.array([0,hoist.RING_Y,m.ring(t)]);s.tris(*stick(r+[0,0,-.16],r+[0,0,1.6],.012),(170,200,215));z=r[2]-1.10;s.tris(*box((-.5,r[1]-.5,z-.04),(.5,r[1]+.5,z)),WOOD)
            for x in(-.45,.45):
                for y in(-.45,.45): s.tris(*stick(r+[0,0,-.16],[x,r[1]+y,z],.01),(170,200,215))
