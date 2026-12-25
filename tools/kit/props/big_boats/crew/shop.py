"""Where the workshop is: BIGCREW = a folder with w/ (tools/kit/people/new with gozzo_new/people over it, xpbd.so made there, man.pkl, man_low.pkl), rast.so (from rast.c)
and out/ (where everything that is worked out here lands)."""
import os,sys
S=os.environ.get('BIGCREW','/tmp/claude-0/s/327723596098/scratchpad/boats')+'/';O=S+'out/crew_';HERE=os.path.dirname(os.path.abspath(__file__))+'/'
REPO=os.path.abspath(HERE+'../../../../..')+'/'
sys.path[:0]=[S+'w',HERE]
