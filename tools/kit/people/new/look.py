import sys;from scene import *
reset();light();P,I=scene(sys.argv[1]+'.pkl');build(P,I);H=I['top']
clay(None,'/tmp/o.png',[(0,H/2+.03,.0,1.12*H/1.0),(0,H/2+.03,.75,1.12*H),(0,H/2+.03,math.pi-.5,1.12*H)],(620,1040),24)
clay(None,'/tmp/o2.png',[(0,H-.13,.0,.42),(0,H-.13,.8,.42),(.10,.14,.8,.42)],(620,620),32)
import subprocess;subprocess.run('convert /tmp/o.png /tmp/o2.png -append /tmp/o3.png',shell=True)
