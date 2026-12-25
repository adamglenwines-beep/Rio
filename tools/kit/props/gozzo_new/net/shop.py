"""Where the workshop is: NETSHOP = a folder with w/ (tools/kit/people/new with gozzo_new/people over it, xpbd.so made there) and g/ (tools/kit/props/gozzo_new)."""
import os,sys
S=os.environ.get('NETSHOP','/tmp/claude-0/s/327723596098/scratchpad/net')+'/'
sys.path[:0]=[S+'w',S+'g',os.path.dirname(os.path.abspath(__file__))]
BOY=(-.06,.04,0.)                                          # the child sits this much further out from the crate and further aft than in crew.pkl (after the mirror)
def boy(V):
    """the child's points where he sits when there is a net aboard: on the other side of the boat than in crew.pkl"""
    import numpy as np
    return np.asarray(V,float)*[-1,1,1]+BOY
