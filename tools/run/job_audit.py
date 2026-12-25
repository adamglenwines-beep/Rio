#!/usr/bin/env python3
"""job_audit.py JOB.json OUT_DIR : a full account of one job, from the records Claude Code keeps of every helper.

JOB.json: {"job": "H2", "helpers": [{"label": "Try 1, builder", "round": "Try 1", "file": ".../agent-x.jsonl"}, ...]}
Writes OUT_DIR/<job>-steps.csv (every step in order) and OUT_DIR/<job>-sums.json (all totals), and prints the sums.

A step = one answer of the model with the commands it gave. Units = one million tokens' worth of reading something new:
new x 1, read again from the store x 0.05 (Opus 5.6; the audit of 25 Dec 2026 used 0.1), written x 5 (the proportions of the price list; the store's own surcharge is left out).
"""
import json, sys, re, csv, base64, io, collections, datetime as D
W = 5e-6; N = 1e-6; R = 5e-8
SCRATCH = r'/tmp/claude-\d+/\S*?scratchpad/'      # left out of the lists: it says nothing
LIMIT = 1500                      # a silence longer than this many seconds before an answer, or a dead reply, is a stop, not work
def ts(t): return D.datetime.strptime(t[:23], '%Y-%m-%dT%H:%M:%S.%f')
def picsize(b):
    try:
        from PIL import Image
        w, h = Image.open(io.BytesIO(base64.b64decode(b))).size
        k = min(1, 1568 / max(w, h)); return w, h, min(int(w * k * h * k / 750), 1600) if False else int(w * h / 750)
    except Exception: return 0, 0, 1500
KINDS = [   # the first that fits; asked of the command and its own description
 ('waiting', r'^\s*(sleep|timeout \d+ (bash -c .)?(until|while|sleep))|\bsleep \d{2,}|until .*sleep|while .*sleep|tail --pid|\bwait\b.*(run|for)|^wait '),
 ('films and pictures', r'xvfb|film|shoot|stage\.sh|bench\.sh|ffmpeg|montage|convert |sheet|pictures|contact|rows|pack\d|look\d?\.(py|sh)|--view|mk\d|f5[ab]|crop|\.png|\.jpg'),
 ('working out the movement', r'netsim|sim\.sh|cast\.py|poses|dress|bake|blender|bpy|reach\.py|go\d+\.sh|all\d|remend|hands|cross\.py|oars|sleeves|check\.py|chk|fig\.py'),
 ('timing runs', r'turns\.sh|marks|playtimes|freeze|_ms\b|frame time|wholetown|time_|timing|ft\.sh|hitch|measure|p95|longest'),
 ('checks of the game', r'tests\.sh|_test\.gd|fresh_start|stories|redraw|new_game|farfull|check-only|--import|net_day|fishing_day|far\.sh|pl\.sh|pc\.sh|godot '),
 ('keeping the work (git)', r'^\s*(cd [^;&]*(;|&&)\s*)?git (commit|add|merge|checkout|diff|status|log|show|push)|git commit'),
 ('writing code', r"python3 - <<|cat >|cat >>|sed -i|perl -|apply|\.write\("),
 ('reading code and notes', r'grep|sed -n|cat |head|tail|ls |awk|find '),
]
def kind(name, inp):
    if name == 'Read':
        return 'looking at pictures' if re.search(r'\.(png|jpe?g|webp|gif)$', str(inp.get('file_path', '')), re.I) else 'reading code and notes'
    if name in ('Edit', 'Write'): return 'writing code'
    if name in ('Grep', 'Glob'): return 'reading code and notes'
    if name != 'Bash': return 'other'
    c = inp.get('command', ''); d = inp.get('description', '')
    for k, r in KINDS:
        if k == 'waiting' and (re.search(r, c, re.M) or re.search(r'(?i)^wait', d)):
            q = re.sub(r'sleep [\d.]+|timeout \d+', '', c)
            for k2, r2 in KINDS[1:6]:
                if re.search(r2, q, re.M): return 'waiting: ' + k2
            return 'waiting: not said for what'
        if re.search(r, d if k == 'waiting' and re.search(r'(?i)^wait', d) else c, re.M): return k
    if re.search(r'(?i)^wait', d): return 'waiting'
    return 'other'
def saying(name, i):
    t = i.get('description') or i.get('file_path') or ''
    if not t and name == 'Bash':
        L = [x.strip() for x in i.get('command', '').split('\n') if x.strip() and not x.strip().startswith(('#', 'export ', 'S='))]
        t = re.sub(r'^(cd \S+\s*(;|&&)\s*)+', '', L[0]) if L else 'Bash'
        t = re.sub(r'^(S|D|T)=\S+;\s*(cd \S+\s*(;|&&)\s*)?', '', t)
    t = t or name
    return re.sub(r'\s+', ' ', re.sub(SCRATCH, '', t).replace('/home/user/', ''))[:110]
job = json.load(open(sys.argv[1])); out = sys.argv[2]
rows = []; per = []; big = []
for H in job['helpers']:
    ev = []
    for l in open(H['file'], errors='replace'):
        try: j = json.loads(l)
        except Exception: continue
        if j.get('type') in ('user', 'assistant') and j.get('timestamp'): ev.append(j)
    steps = []; cur = None; calls = {}; last = None; pend_img = []; pend_txt = 0; ctx = 0; rd = collections.Counter()
    dead = 0
    for j in ev:
        t = ts(j['timestamp']); t = max(t, last) if last else t; m = j.get('message') or {}; c = m.get('content'); c = c if isinstance(c, list) else [{'type': 'text', 'text': c or ''}]
        if j['type'] == 'assistant':
            if m.get('model') == '<synthetic>': dead += 1; last = t; continue
            if not cur or cur['id'] != m['id']:
                u = m['usage']; new = u.get('input_tokens', 0) + u.get('cache_creation_input_tokens', 0); rr = u.get('cache_read_input_tokens', 0)
                wait = (t - last).total_seconds() if last else 0
                full = max(0, ctx - rr) if ctx and rr < 0.7 * ctx else 0      # the store had run out: what was known is read again at the full price
                full = min(full, new)
                cur = {'id': m['id'], 'H': H, 'start': last or t, 'think': 0.0, 'tool': 0.0, 'stop': 0.0, 'new': new, 're': rr, 'out': u.get('output_tokens', 0), 'full': full,
                       'first': len(steps) == 0, 'img': pend_img, 'txt': pend_txt, 'kinds': collections.Counter(), 'what': [], 'err': 0, 'seen': 0, 'ctx': new + rr}
                pend_img = []; pend_txt = 0; ctx = new + rr; steps.append(cur)
                if wait > LIMIT: cur['stop'] += wait
                else: cur['think'] += wait
            else: cur['think'] += (t - last).total_seconds()
            for b in c:
                if b.get('type') == 'tool_use':
                    i = b['input']; k = kind(b['name'], i); calls[b['id']] = (k, b['name'], i, cur); cur['kinds'][k] += 0
                    cur['what'].append(saying(b['name'], i)); cur['seen'] += len(json.dumps(i))
                    if b['name'] == 'Read': rd[i.get('file_path')] += 1
                elif b.get('type') == 'text': cur['seen'] += len(b.get('text') or '')
        else:
            dt = (t - last).total_seconds() if last else 0; hit = None
            for b in c:
                if b.get('type') == 'tool_result':
                    hit = calls.get(b.get('tool_use_id')); x = b.get('content'); x = x if isinstance(x, list) else [{'type': 'text', 'text': x or ''}]
                    n = 0
                    for y in x:
                        if y.get('type') == 'image': s = picsize(y['source']['data']); pend_img.append(s); n += s[2]
                        else: n += len(y.get('text') or '') // 3.6
                    pend_txt += sum(len(y.get('text') or '') for y in x if y.get('type') != 'image') / 3.6
                    if hit: big.append((n, H['label'], str(hit[2].get('description') or hit[2].get('file_path'))[:100], hit[0]))
                    if b.get('is_error') and hit: hit[3]['err'] += 1
                elif b.get('type') == 'text' and last: pend_txt += len(b.get('text') or '') / 3.6
            if hit and cur:
                if dt > 7300: cur['stop'] += dt
                else: cur['tool'] += dt; cur['kinds'][hit[0]] += dt
        last = t
    P = collections.Counter(); K = collections.Counter(); KC = collections.Counter(); KU = collections.Counter()
    for n, s in enumerate(steps, 1):
        main = s['kinds'].most_common(1)[0][0] if s['kinds'] else 'answering'
        u = s['out'] * W + s['new'] * N + s['re'] * R
        P.update({'steps': 1, 'units': u, 'written': s['out'], 'new': s['new'], 'reread': s['re'], 'full': s['full'], 'first_brief': s['new'] if s['first'] else 0, 'think_s': s['think'], 'tool_s': s['tool'], 'stop_s': s['stop'],
                  'img': len(s['img']), 'img_tok': sum(i[2] for i in s['img']), 'txt_tok': s['txt'], 'err': s['err'], 'seen_tok': s['seen'] / 3.6, 'expiries': 1 if s['full'] else 0})
        KC[main] += 1; KU[main] += u
        for k, v in s['kinds'].items(): K[k] += v
        rows.append([job['job'], H['round'], H['label'], n, s['start'].strftime('%d %b %H:%M:%S'), round(s['think']), round(s['tool']), round(s['stop'] / 60), main, ' + '.join(s['what'])[:260], s['new'], s['full'], s['re'], s['out'], s['ctx'], len(s['img']), s['err'], round(u, 4)])
    P['dead'] = dead; P['peak'] = max([s['ctx'] for s in steps] or [0]); P['start_ctx'] = steps[0]['ctx'] if steps else 0
    per.append({'label': H['label'], 'round': H['round'], 'from': ev[0]['timestamp'][:16], 'to': ev[-1]['timestamp'][:16], **{k: round(v, 3) for k, v in P.items()}, 'time_by_kind_min': {k: round(v / 60, 1) for k, v in K.most_common()},
                'steps_by_kind': dict(KC), 'units_by_kind': {k: round(v, 2) for k, v in KU.most_common()}, 'files_read_again': [(re.sub(SCRATCH, '', k or ''), v) for k, v in rd.most_common(5) if v > 1]})
with open(f"{out}/{job['job']}-steps.csv", 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['job', 'round', 'helper', 'step', 'time (UTC)', 'thinking and writing, s', 'commands running, s', 'stopped, min', 'kind of work', 'what', 'tokens read new', 'of that known before (store had run out)', 'tokens read again cheaply', 'tokens written', 'size of the conversation', 'pictures looked at', 'failed commands', 'units']); w.writerows(rows)
json.dump({'helpers': per, 'biggest_results': sorted(big, reverse=True)[:25]}, open(f"{out}/{job['job']}-sums.json", 'w'), indent=1)
for p in per: print(json.dumps(p)); print()
