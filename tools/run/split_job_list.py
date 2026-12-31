#!/usr/bin/env python3
"""Cuts Borgo's long job list into an index, one file a job, the rules and an archive.

    python tools/run/split_job_list.py <repo folder>           cut, write, prove
    python tools/run/split_job_list.py <repo folder> --check   prove again, write nothing

No model does the cutting. The old list is only read, never changed or deleted.
It stops, and writes nothing, if claude/jobs/ or the new archive file is there already.

The proof: every piece of the old list stands between two marks,
<!-- old list 12-15 --> and <!-- end -->. After writing, the pieces are read back
from the new files, laid in order, and must give the old list again, byte for byte.
Marks that say "copy" are extra copies for convenience and do not count in the proof.
"""
import hashlib, re, sys
from pathlib import Path

OLD = 'claude/plots-checks-and-cliffs-plan.md'
JOBS = 'claude/jobs'
ARCHIVE = 'claude/archive/job-list-2026-12-31.md'
ARCHIVE_INDEX = 'claude/archive/README.md'
CODE = r'[A-Z]{2,}\d+[a-z]?'

# Sections whose text is rules. Everything above the first "## " heading is, too.
RULES = ('## What Adam decided', '## Rules for the run', '## Rules from finished jobs')

# What "The order" says and a job's own first line does not. Codes in NEEDS are checked:
# once such a job is finished, the job counts as ready by itself.
NEEDS = {'PAINT1': ['BRUSH1']}
NOTE = {
    'ARCH2': 'only if it helps, and only when no side branch waits to be joined',
    'SEA6': 'Adam has to judge MIRROR1',
    'KILN1': 'last of all, after everything else',
    'STATUE1': "DECO1's round 2 is enough: see in DECO1.md whether it is out",
    'WASH1': 'in the order after BRUSH1, MIRROR1 and PLANT1, or beside them',
    'PLANT1': 'in the order before WASH1',
    'CHIM1': 'in the order after WASH1; not beside another job that changes house.gd or kit_house.gd',
    'HOUSE1': 'a test only; in the order after CHIM1; not beside BRUSH1 or COLOUR1 if they hold the same shader files',
    'COLOUR1': 'one piece of work with PAINT1', 'PAINT1': 'one piece of work with COLOUR1',
    'HI1': 'done together with FPS1',
}
WAITS_ON_ADAM_OR_LAST = {'ARCH2', 'SEA6', 'KILN1'}

RULE_LINE = """- **The job list is split (Adam, 31 Dec 2026). Read `claude/jobs/README.md`, the short index, then only the file of the job in hand: `claude/jobs/<JOB>.md`.** At the start of a chat that builds, read `claude/jobs/rules.md` once. Never read `claude/plots-checks-and-cliffs-plan.md` again, whatever older notes say: it is the old list, kept as it was, and nothing is ticked or added there. A new job: its own file and a line in the index. A finished job: its words go to `claude/archive/`, with a line in the index there, and its line leaves the job index.
"""


def text(b):
    return b.decode('utf-8').rstrip('\r\n')


class Job:
    pass


def read_old(raw):
    """Returns lines, and one owner for each line: a job's name, 'rules' or 'archive'."""
    if b'\r' in raw.replace(b'\r\n', b''):
        sys.exit('odd line ends')
    L = [x for x in re.findall(rb'[^\n]*\n|[^\n]+$', raw)]
    T = [text(x) for x in L]
    owner, jobs, head, i = [None] * len(L), [], '', 0
    heads = [''] * len(L)
    while i < len(L):
        t = T[i]
        if re.match(r'##+ ', t):
            if t.startswith('## ') or not head:
                head = t
        heads[i] = head
        m = re.match(r'- \[(.)\] ?(.*)$', t)
        if not m:
            is_rule = head == '' or head.startswith(RULES)
            owner[i] = 'rules' if is_rule else 'archive'
            i += 1
            continue
        end = i + 1
        while end < len(L) and (T[end].startswith((' ', '\t')) or
                                (not T[end] and end + 1 < len(L) and T[end + 1].startswith((' ', '\t')))):
            end += 1
        j = Job()
        j.a, j.b, j.box, j.head = i, end, m[1], head
        b = re.search(r'\*\*(.+?)\*\*', m[2])
        j.bold = b[1] if b else m[2][:80]
        j.before = m[2][:b.start()].strip() if b else ''
        c = re.match(CODE, j.bold)
        j.name = c[0] if c else 'JOB-line-%d' % (i + 1)
        parts = j.bold.split(' · ')
        j.title = parts[-1].rstrip('.') if len(parts) > 1 else j.bold
        j.status = ' · '.join(parts[1:-1])
        j.version = (re.search(r'v\d+\.\d+', j.before) or [''])[0]
        j.part = 'so far' in j.before or 'still to do' in j.before + j.bold
        j.open = j.box != 'x' or j.part
        jobs.append(j)
        for k in range(i, end):
            owner[k], heads[k] = (j.name if j.open else 'archive'), head
        i = end
    names = [j.name for j in jobs]
    if len(set(names)) != len(names):
        sys.exit('two jobs have one name: %s' % sorted(n for n in names if names.count(n) > 1))
    for bad in ('rules', 'README'):
        assert bad not in names
    return L, T, owner, heads, jobs


def blocks(T, jobs):
    """The text outside jobs in pieces: a line at the left edge with what is indented under it."""
    inside = {k for j in jobs for k in range(j.a, j.b)}
    out, i = [], 0
    while i < len(T):
        if not T[i] or i in inside or T[i].startswith('#'):
            i += 1
            continue
        a = i
        i += 1
        while i < len(T) and i not in inside and T[i].startswith((' ', '\t')):
            i += 1
        out.append((a, i))
    return out


def runs(owner, who):
    out, i = [], 0
    while i < len(owner):
        if owner[i] == who:
            a = i
            while i < len(owner) and owner[i] == who:
                i += 1
            out.append((a, i))
        else:
            i += 1
    return out


def build(root):
    raw = (root / OLD).read_bytes()
    L, T, owner, heads, jobs = read_old(raw)
    nl = b'\r\n' if b'\r\n' in raw else b'\n'
    assert not any('<!-- old list' in t or t == '<!-- end -->' for t in T)

    def own(s):
        return s.encode('utf-8').replace(b'\n', nl)

    def piece(a, b, kind='old list'):
        body = b''.join(L[a:b])
        # A last line without a line end keeps that: the end mark then says so.
        gap = b'' if body.endswith(b'\n') else nl
        mark = '<!-- end -->\n' if not gap else '<!-- end, no line end before this -->\n'
        return own('<!-- %s %d-%d -->\n' % (kind, a + 1, b)) + body + gap + own(mark)

    files = {}
    opened = [j for j in jobs if j.open]
    by = {j.name: j for j in jobs}
    text_blocks = blocks(T, jobs)

    # What each job needs first
    done_in_archive = (root / ARCHIVE_INDEX).read_text(encoding='utf-8')
    for j in opened:
        s = re.sub(r',? in one piece of work.*', '', j.status)
        need = []
        for m in re.finditer(r'after ((?:[^·(]|\([^)]*\))*)', s):
            need += [(c[1], bool(c[2])) for c in re.finditer(r"(%s)('s first version)?" % CODE, m[1])]
        need += [(c, False) for c in NEEDS.get(j.name, [])]
        j.need, j.wait = [], []
        for c, first in dict(need).items():
            if c in by and by[c].open and not (first and by[c].version):
                j.wait.append(c)
                j.need.append('**%s**' % c)
            elif c in by or re.search(r'\| [^|]*\b%s\b' % c, done_in_archive):
                j.need.append(c + ' (out)')
            else:
                j.wait.append(c)
                j.need.append('**%s** (not found: check)' % c)
        prio = 'a priority' if 'a priority' in j.status else ''
        left = re.search(r'[^·;]*still to do', j.before + ' · ' + j.status)
        j.needs = '; '.join(filter(None, [', '.join(j.need) or ('nothing' if prio or left else ''),
                                          NOTE.get(j.name), left and left[0].strip().lower(), prio])) or 'nothing'
        if j.box == '-':
            j.group = 'Not a go'
        elif j.wait or j.name in WAITS_ON_ADAM_OR_LAST:
            j.group = 'Waits'
        elif j.part:
            j.group = 'Begun'
        else:
            j.group = 'Ready'

    # One file for each open job
    for j in opened:
        o = own('# %s: %s\n\n' % (j.name, j.title))
        o += own('One job from the old list, word for word. State on the day of the split: %s. Needs first: %s.\n\n## The job\n\n'
                 % ({'Ready': 'ready', 'Begun': 'begun, a part is out', 'Waits': 'waits', 'Not a go': 'not a go, do not build'}[j.group]
                    + (' (%s)' % j.version if j.version else ''), j.needs))
        o += piece(j.a, j.b)
        # The text that stands above it under the same heading
        ctx = []
        if j.head.startswith('## '):
            above = [(a, b) for a, b in text_blocks if heads[a] == j.head and a < j.a]
            ctx = [(a, b) for a, b in above if not T[a].startswith('- ')]
            k = len(above) - 1
            last = above[k][0] if above else None
            while k >= 0 and T[above[k][0]].startswith('- '):
                ctx.append(above[k])
                if k and not any(above[k - 1][1] <= x.a < above[k][0] for x in jobs):
                    k -= 1
                else:
                    break
        ctx = sorted(set(ctx))
        rest = [(a, b) for a, b in text_blocks if (a, b) not in ctx and
                re.search(r'\b%s\b' % re.escape(j.name), '\n'.join(T[a:b]))]
        if ctx:
            o += own('\n## What stands above it in the old list (a copy; it may speak of other jobs too)\n\n%s\n\n' % j.head.lstrip('# '))
            o += b''.join(piece(a, b, 'copy') for a, b in ctx)
        if rest:
            o += own('\n## What the old list says about it elsewhere (a copy)\n\n')
            o += b''.join(piece(a, b, 'copy') for a, b in rest)
        also = [x.name for x in opened if x is not j and re.search(r'\b%s\b' % re.escape(j.name), '\n'.join(T[x.a:x.b]))]
        if also:
            o += own('\nIt is also named in: %s.\n' % ', '.join('`%s.md`' % x for x in also))
        files['%s/%s.md' % (JOBS, j.name)] = o

    files[JOBS + '/rules.md'] = own(
        '# The rules for building Borgo\n\nFrom the old job list, word for word. Read this once at the start of a chat that builds. '
        'Where it says "this file" or "the boxes", the index `claude/jobs/README.md` and the job files are meant now. Some lines are about '
        'one day or one run in December 2026: what Adam says now goes above them.\n\n') + b''.join(piece(a, b) for a, b in runs(owner, 'rules'))

    files[ARCHIVE] = own(
        '# The old job list: finished jobs and all other text\n\nMoved word for word on 31 December 2026. Nothing here is to be built. Do not read it '
        'whole: search for a name. It holds the finished jobs that were still in the list, "The order", "To talk over with Adam later" and '
        '"Not in this run".\n\n') + b''.join(piece(a, b) for a, b in runs(owner, 'archive'))

    # The index
    o = ['# Borgo\'s jobs: the index\n', 'Read this page, then only the file of the job in hand. `rules.md` once at the start of a chat. '
         '**Build only a job on this page, or what Adam asks for himself.** What Adam wants to talk over first, and what he put off, is in '
         '`%s`: not a go.\n' % ARCHIVE,
         'His order: a job marked "a priority" first, then what changes how the game plays, then looks.\n']
    words = {'Ready': 'Ready: a go, and nothing has to come first', 'Begun': 'Begun: a part is out, the rest can go on',
             'Waits': 'Waits: a go, but something comes first (bold: still open)', 'Not a go': 'Remembered only: do not build before Adam says so'}
    for g in words:
        rows = [j for j in opened if j.group == g]
        if rows:
            o += ['## %s\n' % words[g], '| Job | What | Needs first, and notes |', '|---|---|---|']
            o += ['| [%s](%s.md)%s | %s | %s |' % (j.name, j.name, ' ' + j.version if j.version else '', j.title.replace('|', '/'), j.needs) for j in rows]
            o.append('')
    o += ['Finished jobs: `claude/archive/README.md`. A finished job leaves this page; its words go to the archive with a line there. '
          'Then look whether a job that waited for it is ready now.']
    files[JOBS + '/README.md'] = own('\n'.join(o) + '\n')
    return raw, files, jobs, opened


def prove(raw, files):
    """Lays the pieces of the new files in order and compares them with the old list."""
    got = []
    for name, data in files.items():
        for m in re.finditer(rb'<!-- old list (\d+)-(\d+) -->\r?\n(.*?)<!-- end(, no line end before this)? -->\r?\n', data, re.S):
            body = m[3]
            if m[4]:
                body = re.sub(rb'\r?\n$', b'', body)
            got.append((int(m[1]), int(m[2]), body, name))
    got.sort()
    at = 1
    for a, b, body, name in got:
        if a != at:
            sys.exit('NOT PROVED: line %d of the old list is missing or doubled (%s)' % (at, name))
        at = b + 1
    if b''.join(g[2] for g in got) != raw:
        sys.exit('NOT PROVED: the pieces do not give the old list again')
    n = len(re.findall(rb'[^\n]*\n|[^\n]+$', raw))
    if at != n + 1:
        sys.exit('NOT PROVED: the end of the old list is missing')
    return n, len(got)


def put_in(path, marker, new, where):
    """Adds text to an existing page once; everything already there stays."""
    s = path.read_bytes().decode('utf-8')
    nl = '\r\n' if '\r\n' in s else '\n'
    if marker in s:
        return
    at = where(s)
    path.write_bytes((s[:at] + new.replace('\n', nl) + s[at:]).encode('utf-8'))


def main():
    root = Path(sys.argv[1])
    check = '--check' in sys.argv
    raw, files, jobs, opened = build(root)
    prove(raw, files)                                   # before anything is written
    if not check:
        if (root / JOBS).exists() or (root / ARCHIVE).exists():
            sys.exit('%s or %s is there already: nothing written' % (JOBS, ARCHIVE))
        (root / JOBS).mkdir(parents=True)
        for f, data in files.items():
            (root / f).write_bytes(data)
        # One rule in CLAUDE.md, under the rule about the archives
        def after_archives(s):
            i = s.find('- **Old notes are in archives')
            return len(s) if i < 0 else s.index('\n', i) + 1
        put_in(root / 'CLAUDE.md', 'claude/jobs/README.md', RULE_LINE, after_archives)
        # A line in the archive's index for each finished job that has none yet
        idx = (root / ARCHIVE_INDEX).read_text(encoding='utf-8')
        rows = ''.join('| %s | %s | `%s` | %s |\n' % (j.name, j.version or '?', Path(ARCHIVE).name, j.title)
                       for j in jobs if not j.open and not re.search(r'\| [^|]*\b%s\b' % j.name, idx))
        if rows:
            put_in(root / ARCHIVE_INDEX, Path(ARCHIVE).name, rows,
                   lambda s: re.search(r'\|---\|---\|---\|---\|\r?\n', s).end())
    disk = {f: (root / f).read_bytes() for f in files}  # what really stands on the disk
    n, pieces = prove(raw, disk)
    if (root / OLD).read_bytes() != raw:
        sys.exit('the old list has changed meanwhile')
    size = lambda f: len(disk[f])
    print('PROVED: all %d lines of the old list (%d bytes) are in the new files, once each, in %d pieces; put together they give it again byte for byte.' % (n, len(raw), pieces))
    print('sha256 of the old list: ' + hashlib.sha256(raw).hexdigest())
    print('%d open or parked jobs, %d finished ones' % (len(opened), len(jobs) - len(opened)))
    for f in (JOBS + '/README.md', JOBS + '/rules.md', ARCHIVE):
        print('%7d bytes  %s' % (size(f), f))
    js = sorted(size('%s/%s.md' % (JOBS, j.name)) for j in opened)
    print('job files: %d, from %d to %d bytes, the middle one %d' % (len(js), js[0], js[-1], js[len(js) // 2]))


main()
