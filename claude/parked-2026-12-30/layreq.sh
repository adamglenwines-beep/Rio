#!/bin/bash
# layreq.sh NUMBER JOB SAVE DAYS "about" TURNS NAME=COMMIT [NAME=COMMIT] : one request for his PC (commit it afterwards)
cd /home/user/Rio-reference; python3 - "$@" <<'P'
import json,sys
n,j,s,d,ab,t,*v=sys.argv[1:]
json.dump({"about":ab,"godot":"4.8","save":s,"days":int(d),"turns":int(t),"versions":[dict(zip(("name","commit"),x.split('='))) for x in v]},open(f'pc-tests/requests/{n}-{j}-{s}.json','w'),indent=1)
P
