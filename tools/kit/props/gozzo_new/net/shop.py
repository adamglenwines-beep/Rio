"""Where the workshop is: NETSHOP = a folder with w/ (tools/kit/people/new with gozzo_new/people over it, xpbd.so made there) and g/ (tools/kit/props/gozzo_new)."""
import os,sys
S=os.environ.get('NETSHOP','/tmp/claude-0/s/327723596098/scratchpad/net')+'/'
sys.path[:0]=[S+'w',S+'g',os.path.dirname(os.path.abspath(__file__))]
