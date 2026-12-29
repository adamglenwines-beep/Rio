#!/usr/bin/env python3
"""tools/ci/pictures.py : one run of the game on one of GitHub's free machines (C3 of the plots, checks and cliffs run, 25 Dec 2026).

  python3 tools/ci/pictures.py [--minutes 40] [--log FILE] [--take PATH]... [--scratch FOLDER] [--name WORD] [--beside VERSION] -- command...

Run it from the root of a checkout. The game's folder goes there exactly as it stands (saved in git or not), the command runs there with the same
words, in a folder of the same name, and whatever it writes (under --scratch, or new files in the checkout) comes back to the same places here.
Also sent: every file from under --scratch that the command names, those that these scripts name in turn, and the saves of the game that the
command names, from this shell's XDG_DATA_HOME.

Example, pictures in the PC renderer:
  python3 tools/ci/pictures.py --log /tmp/a.log --scratch /tmp/pics -- xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method \\
     forward_plus --rendering-driver vulkan --resolution 1600x900 --audio-driver Dummy -- --play --plotdraw --askplots --qa=res://tests/qa/doors.gd

Old against new in one run (the only fair way to compare times): --beside COMMIT, or --beside FOLDER of another checkout. Its game is then there as
beside/godot, so a script of your own can start `--path beside/godot` and `--path godot` in turns.

How: a commit that lies on no branch of ours is pushed to the branch pictures/run; .github/workflows/pictures.yml starts there; the pictures hang on the
run's page for three days (`--fetch RUN` brings them home once more). Nothing goes into godot-v1 or main. `--tidy` deletes the branch when the work is done.
It ends with the command's own code; 98 means that GitHub could not be used, not that the run failed.
THE REPO AND ITS RUNS CAN BE SEEN BY ANYONE. Never send photos of other people, anything from Rio-reference, or a save that holds personal words.
"""
import argparse, fcntl, json, os, re, shutil, subprocess, sys, tarfile, tempfile, time, zipfile
REPO = os.environ.get('PICTURES_REPO', 'adamglenwines-beep/rio')
BRANCH = 'pictures/run2'
HERE = os.path.dirname(os.path.abspath(__file__))
STATE = os.path.join(tempfile.gettempdir(), 'borgo-pictures')
MOST_FILE, MOST_ALL = 8 << 20, 48 << 20
ENV = ('LOG', 'LOGS', 'J', 'T', 'OLD', 'QUIET')      # words of the shell that go along when they are set
WORDS = ('.sh', '.gd', '.py', '.txt', '.json', '.cfg', '')


def give_up(why): say(why); sys.exit(98)             # (98: not the run's fault: it may be run at home instead)
def say(*a): print(time.strftime('%H:%M:%S', time.gmtime()), *a, flush=True)
def git(*a, env=None, data=None, ok=True):
    r = subprocess.run(['git', *a], input=data, capture_output=True, env=env)
    if ok and r.returncode: give_up('git %s: %s' % (' '.join(a[:3]), r.stderr.decode()[-600:]))
    return r.stdout.decode().strip() if ok else r


def api(path, raw=None, tries=5):
    for i in range(tries):
        r = subprocess.run(['gh', 'api', 'repos/%s/%s' % (REPO, path)], stdout=open(raw, 'wb') if raw else subprocess.PIPE, stderr=subprocess.PIPE)
        if r.returncode == 0: return raw or json.loads(r.stdout)
        time.sleep(4 * (i + 1))
    raise RuntimeError('GitHub: %s: %s' % (path, r.stderr.decode()[-300:]))


def runs():
    """the last runs on the branch; asked at most every 15 seconds, however many wait here"""
    os.makedirs(STATE, exist_ok=True); f = os.path.join(STATE, 'runs.json')
    with open(f + '.lock', 'w') as l:
        fcntl.flock(l, fcntl.LOCK_EX)
        if not os.path.exists(f) or time.time() - os.path.getmtime(f) > 15:
            d = api('actions/runs?branch=%s&per_page=100' % BRANCH)
            slim = [{k: x[k] for k in ('id', 'head_sha', 'status', 'conclusion', 'created_at', 'run_started_at', 'updated_at')} for x in d['workflow_runs']]
            open(f + '.new', 'w').write(json.dumps(slim)); os.replace(f + '.new', f)
        return json.load(open(f))


ABOUT_ADAM = re.compile(r'qasave[= ]+.?adam|adamsave|photos26|adam\.save|xdg-adam|adam-marked-up', re.I)


def private(files):
    """26 Dec 2026: Adam's own saved town went out by accident. The repo is public: his saves, by name or by content, and his marked-up photos never leave this machine"""
    import hashlib
    known = {l.split()[0] for l in open(os.path.join(HERE, 'never_send.txt'))} if os.path.exists(os.path.join(HERE, 'never_send.txt')) else set()
    for p in files:
        n = os.path.basename(p).lower()
        if (n.endswith('.save') and 'adam' in n) or any(w in p for w in ('/adamsave/', '/photos26/', 'Rio-reference')) or (os.path.isfile(p) and hashlib.sha256(open(p, 'rb').read()).hexdigest() in known):
            give_up('NOT SENT: %s is private to Adam and the repo is public. Run it on this machine (HERE=1), or take it out of the words, the scripts and the save folder of this run' % p)


def wanted(cmd, scratch, take, data):
    """files from outside the checkout that the run needs: named in the command, or in a script that is sent"""
    out, todo = {}, [os.path.abspath(p) for p in take]
    find = re.compile(r'(%s/[A-Za-z0-9_./+-]+)' % re.escape(scratch)) if scratch else None
    text = ' '.join([*cmd, *(os.environ.get(k, '') for k in ENV)]); folders = set()
    if find: todo += find.findall(text)
    asked = set(todo[:len(take)])
    while todo:
        p = os.path.normpath(todo.pop())
        if 'Rio-reference' in p: continue
        b = p if os.path.isdir(p) else os.path.dirname(p)      # (every folder that is named is there too, empty)
        if os.path.isdir(b): folders.add(b)
        if p in out or not os.path.exists(p): continue
        if os.path.isdir(p):
            if p in asked: todo += [os.path.join(b, n) for b, _, fs in os.walk(p) for n in fs]; asked.update(todo)
            continue
        kind = os.path.splitext(p)[1].lower()
        if p not in asked and (kind in ('.png', '.jpg', '.jpeg', '.webp', '.mp4', '.log', '.out', '.save', '.zip', '.so') or os.path.getsize(p) > MOST_FILE): continue
        if kind in WORDS and p.startswith(scratch or '//') and ABOUT_ADAM.search(open(p, errors='replace').read()):    # (notes and scripts about his town: not taken along)
            if p in asked: give_up('NOT SENT: %s speaks of Adam\'s own town and the repo is public. Put what is for late or fresh into a script and a folder of its own' % p)
            print('left out, it speaks of Adam\'s own town: %s' % p, file=sys.stderr); continue
        out[p] = os.path.getsize(p)
        if find and kind in WORDS and out[p] < MOST_FILE:
            t = open(p, errors='replace').read(); todo += find.findall(t); text += t if kind == '.sh' else ''
            if kind == '.gd':                                # (a script may load what lies beside it by a name put together on the way)
                b = os.path.dirname(p); near = [os.path.join(b, n) for n in os.listdir(b) if os.path.splitext(n)[1] in WORDS + ('.gdshader', '.tscn')]
                near = [n for n in near if os.path.isfile(n) and os.path.getsize(n) < 300000]
                if len(near) < 200: todo += near
    if data:
        d = os.path.join(data, 'godot/app_userdata/Borgo Godot Test/saves')
        for n in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            if n.endswith('.save') and re.search(r'\b%s\b' % re.escape(n[:-5]), text): out[os.path.join(d, n)] = os.path.getsize(os.path.join(d, n))
    private(out)
    if sum(out.values()) > MOST_ALL: give_up('too much to send: %d MB' % (sum(out.values()) >> 20))
    return sorted(out), sorted(folders)


def send(root, cmd, a):
    data = os.path.abspath(os.environ['XDG_DATA_HOME']) if os.environ.get('XDG_DATA_HOME') else ''
    files, folders = wanted(cmd, a.scratch, a.take, data)
    tmp = tempfile.mkdtemp(prefix='pictures-')
    with tarfile.open(tmp + '/files.tar', 'w') as t:
        for p in folders: t.add(p, arcname=p.lstrip('/'), recursive=False)
        for p in files: t.add(p, arcname=p.lstrip('/'))
    q = lambda s: "'" + s.replace("'", "'\\''") + "'"
    keep = {k: os.environ[k] for k in (*ENV, *(a.env or [])) if k in os.environ}
    open(tmp + '/request.sh', 'w').write('AT=%s\nDATA=%s\nLIMIT=%d\nROOTS=%s\nCMD=(%s)\n%s' % (q(root), q(data), a.minutes * 60, q(' '.join(x for x in [a.scratch, *a.back] if x)),
        ' '.join(q(c) for c in cmd), ''.join('export %s=%s\n' % (k, q(v)) for k, v in keep.items())))
    env = dict(os.environ, GIT_INDEX_FILE=tmp + '/index')
    shutil.copy(git('rev-parse', '--path-format=absolute', '--git-path', 'index'), tmp + '/index')
    git('add', '-A', '--', 'godot', 'tools', env=env)
    if a.beside:                                             # another version, or another checkout as it stands, as beside/godot: old and new in one run
        if os.path.isdir(a.beside):
            e2 = dict(os.environ, GIT_INDEX_FILE=tmp + '/index2'); shutil.copy(git('-C', a.beside, 'rev-parse', '--path-format=absolute', '--git-path', 'index'), tmp + '/index2')
            git('-C', a.beside, 'add', '-A', '--', 'godot', env=e2); other = git('-C', a.beside, 'write-tree', env=e2)
        else: other = git('rev-parse', a.beside + '^{tree}')
        git('read-tree', '--prefix=beside/godot/', other + ':godot', env=env)
    for src, dst in ((tmp + '/request.sh', '.pictures/request.sh'), (tmp + '/files.tar', '.pictures/files.tar'),
                     (os.path.join(HERE, 'pictures.yml') if os.path.exists(os.path.join(HERE, 'pictures.yml')) else os.path.join(HERE, '../../.github/workflows/pictures.yml'), '.github/workflows/pictures.yml'),
                     (next(p for p in (os.path.join(HERE, 'godot_pick.sh'), os.path.join(HERE, '../run/godot_pick.sh')) if os.path.exists(p)), 'tools/run/godot_pick.sh'),
                     (os.path.join(HERE, 'pictures_there.sh'), 'tools/ci/pictures_there.sh')):
        git('update-index', '--add', '--cacheinfo', '100644,%s,%s' % (git('hash-object', '-w', src), dst), env=env)
    tree = git('write-tree', env=env); url = 'origin'
    base = git('merge-base', 'HEAD', 'origin/godot-v1')
    os.makedirs(STATE, exist_ok=True)
    with open(STATE + '/push.lock', 'w') as l:              # (each request stands on the one before, so the branch only ever grows and nothing is forced)
        fcntl.flock(l, fcntl.LOCK_EX)
        for i in range(6):
            r = git('ls-remote', url, 'refs/heads/' + BRANCH, ok=False).stdout.decode().split()
            parents = ['-p', base]
            if r:
                if git('cat-file', '-e', r[0], ok=False).returncode: git('fetch', '-q', url, 'refs/heads/' + BRANCH, ok=False)
                parents = ['-p', r[0], '-p', base]
            c = git('commit-tree', tree, *parents, '-m', a.name)
            p = git('push', '-q', url, '%s:refs/heads/%s' % (c, BRANCH), ok=False)
            if p.returncode == 0: break
            say('push not taken:', p.stderr.decode()[-300:].strip()); time.sleep(3 * (i + 1))
        else: give_up('the branch does not take the push')
    shutil.rmtree(tmp)
    say('sent %s as %s, with %d files from outside the repo%s' % (a.name, c[:8], len(files), (': ' + ', '.join(os.path.basename(f) for f in files[:14])) if files else ''))
    return c


def main():
    ap = argparse.ArgumentParser(usage='pictures.py [--minutes N] [--log FILE] [--take PATH]... [--back FOLDER]... [--scratch FOLDER] [--name WORD] [--beside COMMIT or FOLDER] -- command...  |  pictures.py --fetch RUN  |  pictures.py --tidy')
    ap.add_argument('--minutes', type=int, default=40); ap.add_argument('--log'); ap.add_argument('--take', action='append', default=[]); ap.add_argument('--back', action='append', default=[])
    ap.add_argument('--scratch', default=os.environ.get('PICTURES_SCRATCH', '')); ap.add_argument('--name', default='pictures'); ap.add_argument('--env', action='append')
    ap.add_argument('--beside', default=''); ap.add_argument('--tidy', action='store_true'); ap.add_argument('--fetch', type=int); ap.add_argument('cmd', nargs=argparse.REMAINDER)
    a = ap.parse_args()
    if a.tidy: git('push', '-q', 'origin', '--delete', BRANCH, ok=False); return say('the branch', BRANCH, 'is gone')
    cmd = a.cmd[1:] if a.cmd[:1] == ['--'] else a.cmd
    a.scratch = os.path.abspath(a.scratch) if a.scratch else ''; a.name = re.sub(r'[^A-Za-z0-9 ._-]', ' ', a.name)[:60]
    if a.fetch: return fetch(a.fetch, git('rev-parse', '--show-toplevel'), a, time.time(), time.time())
    if not cmd: ap.error('no command')
    root = git('rev-parse', '--show-toplevel'); t0 = time.time(); c = send(root, cmd, a); t1 = time.time()
    run = None; was = ''
    while True:
        time.sleep(5 if not run else 8)
        try:
            x = [r for r in runs() if r['head_sha'] == c]
            # (a long run can drop off the list of the newest hundred while many others are sent: then ask for it by its number)
            if not x and run and not time.sleep(20): x = [api('actions/runs/%s' % run['id'])]
        except RuntimeError as e: say(e); continue
        if not x:
            if time.time() - t1 > 600: give_up('GitHub started no run in ten minutes')
            continue
        run = x[0]
        if run['status'] != was: was = run['status']; say(a.name, was, 'https://github.com/%s/actions/runs/%d' % (REPO, run['id']))
        if run['status'] == 'completed': break
    fetch(run['id'], root, a, t0, t1)


def fetch(rid, root, a, t0, t1):
    t2 = time.time(); d = tempfile.mkdtemp(prefix='pictures-'); page = 'https://github.com/%s/actions/runs/%d' % (REPO, rid)
    arts = api('actions/runs/%d/artifacts' % rid)['artifacts']
    if not arts: give_up('the run brought nothing back: ' + page)
    api('actions/artifacts/%d/zip' % arts[0]['id'], raw=d + '/back.zip')
    zipfile.ZipFile(d + '/back.zip').extractall(d + '/back'); n = 0
    allowed = [x for x in [a.scratch, *map(os.path.abspath, a.back)] if x]
    for top, to in ((d + '/back/new', '/'), (d + '/back/repo', root)):
        for b, _, fs in os.walk(top):
            for f in fs:
                src = os.path.join(b, f); dst = os.path.normpath(os.path.join(to, os.path.relpath(src, top)))
                if to == '/' and not any(dst.startswith(x + '/') for x in allowed): continue
                if to == root and not dst.startswith(root + '/'): continue
                os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.move(src, dst); n += 1
    m = {}
    if os.path.exists(d + '/back/measures.txt'): m = dict(l.strip().split('=', 1) for l in open(d + '/back/measures.txt') if '=' in l)
    if a.log and os.path.exists(d + '/back/run.log'): shutil.copy(d + '/back/run.log', a.log)
    if not m and os.path.exists(d + '/back/import.log'): print(open(d + '/back/import.log', errors='replace').read()[-1500:])
    shutil.rmtree(d); t3 = time.time()
    if not m: give_up('the run did not get as far as its command: ' + page)
    rc = int(m['RC'])
    say('%s: rc %d, %d files back in %.1f min (sending %d s; there: waiting %s s, setting up %s s, the run %s s; fetching %d s); most memory %s MB, largest program %s MB' % (
        a.name, rc, n, (t3 - t0) / 60, t1 - t0, int(m['BEGAN']) - int(m.get('SET_UP_S', 0)) - int(t1), m.get('SET_UP_S', '?'), m.get('RAN_S', '?'), t3 - t2, m.get('MOST_MB', '?'), m.get('LARGEST_MB', '?')))
    sys.exit(rc)


if __name__ == '__main__': main()
