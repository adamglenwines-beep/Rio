import sys,re
p=sys.argv[1]; s=open(p,encoding="utf-8").read()
s=re.sub(r"^<<<<<<< ours\n(.*?)^=======\n(.*?)^>>>>>>> theirs\n", lambda m:m.group(1)+m.group(2), s, flags=re.S|re.M)
open(p,"w",encoding="utf-8",newline="\n").write(s); print(p, s.count("<<<<<<<"))
