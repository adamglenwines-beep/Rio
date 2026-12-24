"""The sitting man of the rowing file (pack.py works him out): sit.npy, so that the movement begins and ends in exactly that shape"""
import shop,os,sys,numpy as np
p=os.path.join(os.path.dirname(os.path.realpath(__file__)),'..','pack.py');s=open(p).read();s=s[:s.index("SO=np.concatenate(laid)")];s=s.replace("os.path.dirname(os.path.abspath(__file__))",repr(os.path.dirname(os.path.realpath(p)))).replace("TMP='/tmp/gozzo_new/'","TMP='"+shop.S+"tmp/'")
exec(compile(s,'pack','exec'));np.save(shop.S+'sit.npy',S);print(S.shape)
