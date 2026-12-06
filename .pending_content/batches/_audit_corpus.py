import json,pathlib,re,calendar,collections
D='flutter_app/content/science_stories/'
OFF={1:0,2:31,3:59,4:90,5:120,6:151,7:181,8:212,9:243,10:273,11:304,12:334}
LIM=dict(title=81,hook=165,cq=115,sc=233,rwc=325,est=140,mis=135,status=76,heading=56,block=671,total=2715)
MOMENT=re.compile(r'(\b(?:1[5-9]\d\d|20\d\d)s?\b)|(\b(?:billion|crore|lakh) saal\b)|(century)|(\bancient\b)',re.I)
BOILER={'what is known','what we know','what is still open','open question','why it matters','established fact',
        'common misconception','the evidence','bottom line','real world link','current status','the problem',
        'the context','the claim','what happened next','conclusion','summary',''}
def is_template(h):
    x=h.strip().lower()
    for pre in ('problem:','context:','status:','claim:'):
        if x.startswith(pre): x=x[len(pre):].strip()
    return x in BOILER
def kind(st):
    t=(st or '').lower()
    for k,n in (('disproven','disproven'),('proven','proven'),('unsolved','unsolved'),('divided','divided'),
                ('review','underReview'),('not established','notEstablished')):
        if k in t: return n
    return 'other'
problems=[]; chips=collections.Counter(); tot_bytes=0; n=0
for mo in range(1,13):
    p=pathlib.Path('%sscience_stories_month_%02d.json'%(D,mo)); raw=p.read_bytes(); tot_bytes+=len(raw)
    s=raw.decode('utf-8')
    if json.dumps(json.loads(s),indent=2,ensure_ascii=False)!=s: problems.append('m%02d: round-trip differs'%mo)
    if s.endswith('\n'): problems.append('m%02d: trailing newline'%mo)
    m=json.loads(s); nd=calendar.monthrange(2026,mo)[1]
    days=[t['day'] for t in m['topics']]
    if days!=list(range(OFF[mo]+1,OFF[mo]+nd+1)): problems.append('m%02d: day seq'%mo)
    if len({t['card']['title'] for t in m['topics']})!=nd: problems.append('m%02d: dup titles'%mo)
    if len({t['card']['hook'] for t in m['topics']})!=nd: problems.append('m%02d: dup hooks'%mo)
    heads=collections.Counter()
    for t in m['topics']:
        n+=1; c=t['card']; d=t['detail']; tag='m%02d d%d'%(mo,t['day'])
        for k in ('title','hook'):
            if len(c[k])>LIM[k]: problems.append('%s: %s=%d'%(tag,k,len(c[k])))
        for k,lab in (('central_question','cq'),('real_life_scene','sc'),('status','status'),('real_world_connection','rwc')):
            if len(d[k])>LIM[lab]: problems.append('%s: %s=%d'%(tag,lab,len(d[k])))
        for k in ('established','misconception'):
            if len(d['reality_check'][k])>LIM[k[:3]]: problems.append('%s: rc_%s=%d'%(tag,k[:3],len(d['reality_check'][k])))
        bl=d['explanation']
        if not 4<=len(bl)<=6: problems.append('%s: %d blocks'%(tag,len(bl)))
        for b in bl:
            if len(b['heading'])>LIM['heading']: problems.append('%s: heading=%d'%(tag,len(b['heading'])))
            if len(b['text'])>LIM['block']: problems.append('%s: block=%d'%(tag,len(b['text'])))
            if not b['heading'].strip() or not b['text'].strip(): problems.append('%s: empty block'%tag)
            heads[b['heading'].strip().lower()]+=1
            if is_template(b['heading']): problems.append('%s: template heading "%s"'%(tag,b['heading']))
        if sum(len(b['text']) for b in bl)>LIM['total']: problems.append('%s: TOTAL=%d'%(tag,sum(len(b['text']) for b in bl)))
        if not 1<=len(d['sources'])<=3: problems.append('%s: %d sources'%(tag,len(d['sources'])))
        for sr in d['sources']:
            if not str(sr.get('url','')).startswith('https://'): problems.append('%s: non-https source'%tag)
            if not sr.get('title'): problems.append('%s: source without title'%tag)
        if not MOMENT.search(d['real_life_scene']): problems.append('%s: scene has no moment'%tag)
        kk=kind(d['status']); chips[kk]+=1
        if kk=='other' and ':' not in d['status']: problems.append('%s: bare chip "%s"'%(tag,d['status'][:60]))
        blob=json.dumps(t,ensure_ascii=False)
        if ' - ' in blob: problems.append('%s: ascii dash'%tag)
        if any(0x4e00<=ord(ch)<=0x9fff for ch in blob): problems.append('%s: CJK'%tag)
        if any(0x0900<=ord(ch)<=0x097f for ch in blob): problems.append('%s: Devanagari'%tag)
        yrs=[int(x) for x in re.findall(r'\b(1[5-9]\d\d|20\d\d)\b',
            ' '.join(b['heading']+' '+b['text'] for b in bl)+' '+d['real_life_scene']+' '+d['central_question']+' '
            +d['real_world_connection']+' '+json.dumps(d['reality_check'],ensure_ascii=False)+' '+d['status'])]
        diffs={str(abs(a-b)) for a in yrs for b in yrs}
        body=' '.join(b['heading']+' '+b['text'] for b in bl)+' '+d['real_life_scene']+' '+d['central_question']+' '+d['real_world_connection']+' '+json.dumps(d['reality_check'],ensure_ascii=False)+' '+d['status']
        unsup=[x for x in re.findall(r'\b(\d[\d,.]*)\b',c['title']+' '+c['hook']) if x not in '0 1 2 3 4 5 6'.split() and x not in body and x not in diffs]
        if unsup: problems.append('%s: unsupported card numbers %s'%(tag,unsup))
    dup=[(h,k) for h,k in heads.items() if k>1]
    if dup: problems.append('m%02d: duplicate headings %s'%(mo,dup))
print('stories=%d  bytes=%d  months=12'%(n,tot_bytes))
print('chips:',dict(chips))
print('PROBLEMS: %d'%len(problems))
for x in problems[:80]: print('  !!',x)
