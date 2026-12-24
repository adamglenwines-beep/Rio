"""Which stretch of a take is which movement (clip), how many moments of it are kept, and how the played movement runs through them.
A clip in the game's file: rows (numbers of its moments in the textures) and at (seconds), both with one moment more before its beginning and after its end,
so that the curve through them goes over into the movement before and after without a corner; length in seconds; loop."""
from moves import *
def rope_clips(m):
    """name: (from, to in seconds of the take, moments kept, loop)"""
    return dict(rest=(0.,REST,8,True),to_haul=(REST+.25,m.H0,9,False),haul=(m.H0+HAUL,m.H0+2*HAUL,16,True),from_haul=(m.H1,m.R1,11,False),
        to_gather=(m.R1+.5,m.G0,9,False),gather=(m.G0+GATHER,m.G0+2*GATHER,18,True),from_gather=(m.G1,m.R2,10,False),
        sit_down=(m.S0,m.S1,13,False),sit=(m.S1,m.S2,8,True))
JOIN=dict(rest=('rest','rest'),to_haul=('rest','haul'),haul=('haul','haul'),from_haul=('haul','rest'),to_gather=('rest','gather'),gather=('gather','gather'),from_gather=('gather','rest'),sit_down=('rest','sit'),sit=('sit','sit'))
def slopes(k):
    a,b,c,d=k;return b-a,c-b,d-c
def weights(t,k):
    """how much each of the four moments round t counts; k: their seconds (the smooth curve of net/moments.py, as crew_play.gd has it)"""
    h0,h,h2=slopes(k);u=(t-k[1])/h;w=np.zeros(4);w[1]+=2*u**3-3*u*u+1;w[2]+=3*u*u-2*u**3
    for g,i,a,b in((u**3-2*u*u+u,1,h0,h),(u**3-u*u,2,h,h2)):
        s=g*h;q=a/(b*(a+b));r=b/(a*(a+b));w[i+1]+=s*q;w[i]+=s*(r-q);w[i-1]-=s*r
    return w
def played(A,c,t):
    """the points A[row] at t seconds of clip c"""
    at=np.array(c['at']);n=len(at);i=int(np.clip(np.searchsorted(at,t,side='right')-1,1,n-3));w=weights(t,at[i-1:i+3]);r=c['rows'][i-1:i+3];return np.tensordot(w,A[r],1)
def net_clips(m): return dict(net_rest=(0.,m.T0,8,True),to_net=(m.T0+.25,m.H0,10,False),net=(m.H0+NROUND,m.H0+2*NROUND,16,True),from_net=(m.H1,m.R1,11,False))
JOIN.update(net_rest=('net_rest','net_rest'),to_net=('net_rest','net'),net=('net','net'),from_net=('net','net_rest'))
