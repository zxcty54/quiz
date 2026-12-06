import json,pathlib,re,calendar,sys
D='flutter_app/content/science_stories/'
LIM=dict(title=81,hook=165,central_question=115,real_life_scene=233,real_world_connection=325,
         established=140,misconception=135,status=76,heading=56,block=671,total=2715)
OFF={1:0,2:31,3:59,4:90,5:120,6:151,7:181,8:212,9:243,10:273,11:304,12:334}
def kind(st):
    t=(st or '').lower()
    for k,n in (('disproven','disproven'),('proven','proven'),('unsolved','unsolved'),('divided','divided'),
                ('review','underReview'),('not established','notEstablished')):
        if k in t: return n
    return 'other'
MOMENT=re.compile(r'(\b(?:1[5-9]\d\d|20\d\d)s?\b)|(\b(?:billion|crore|lakh) saal\b)|(century)|(\bancient\b)',re.I)
PATCH=json.loads(pathlib.Path(sys.argv[1]).read_text(encoding='utf-8'))
REPLACE=json.loads(pathlib.Path(sys.argv[2]).read_text(encoding='utf-8')) if len(sys.argv)>2 else []
fails=[]; bymonth={}
for r in PATCH+REPLACE: bymonth.setdefault(r['month'],[]).append(r)
for mth,recs in sorted(bymonth.items()):
    p=pathlib.Path('%sscience_stories_month_%02d.json'%(D,mth)); raw=p.read_bytes()
    m=json.loads(raw.decode('utf-8')); idx={t['day']:i for i,t in enumerate(m['topics'])}
    for r in recs:
        day=r['day']; tag='d%d'%day
        if day not in idx: fails.append(tag+': day not in month'); continue
        full = r in REPLACE
        if full:
            m['topics'][idx[day]]={k:v for k,v in r.items() if k not in ('month','expectedKind')}
            t=m['topics'][idx[day]]; c=t['card']; d=t['detail']
            assert t['day']==day
        else:
            t=m['topics'][idx[day]]; c=t['card']; d=t['detail']
            if 'category' in r:
                if t['category']!=r['category']:
                    assert r.get('allowCategory'), 'd%d category change not allowed'%(day,)
                t['category']=r['category']
            for k in ('title','hook'):
                if k in r: c[k]=r[k]
            for k in ('real_life_scene','status','central_question','real_world_connection'):
                if k in r: d[k]=r[k]
            for b in r.get('b',[]):
                blk=d['explanation'][b['i']]
                if 'h' in b: blk['heading']=b['h']
                if 't' in b: blk['text']=b['t']
        # ---- guards ----
        for k in ('title','hook'):
            if len(c[k])>LIM[k]: fails.append('%s.%s %d>%d'%(tag,k,len(c[k]),LIM[k]))
        for k in ('central_question','real_life_scene','status','real_world_connection'):
            if len(d[k])>LIM[k]: fails.append('%s.%s %d>%d'%(tag,k,len(d[k]),LIM[k]))
        for k in ('established','misconception'):
            if len(d['reality_check'][k])>LIM[k]: fails.append('%s.rc.%s %d>%d'%(tag,k,len(d['reality_check'][k]),LIM[k]))
        bl=d['explanation']
        if not (4<=len(bl)<=6): fails.append('%s: %d blocks'%(tag,len(bl)))
        for b in bl:
            if len(b['heading'])>LIM['heading']: fails.append('%s: heading %d>56 (%s)'%(tag,len(b['heading']),b['heading'][:30]))
            if len(b['text'])>LIM['block']: fails.append('%s: block %d>671'%(tag,len(b['text'])))
            if 't' in r.get('b',[{}])[0] and False: pass
            if not b['heading'].strip() or not b['text'].strip(): fails.append(tag+': empty block')
        if sum(len(b['text']) for b in bl)>LIM['total']: fails.append('%s: TOTAL %d'%(tag,sum(len(b['text']) for b in bl)))
        if not (1<=len(d['sources'])<=3): fails.append('%s: %d sources'%(tag,len(d['sources'])))
        for sr in d['sources']:
            if not sr['url'].startswith('https://'): fails.append(tag+': non-https')
        if not MOMENT.search(d['real_life_scene']): fails.append('%s: scene has no moment'%tag)
        got=kind(d['status'])
        if got!=r['expectedKind']: fails.append('%s: chip=%s expected=%s'%(tag,got,r['expectedKind']))
        blob=json.dumps(t,ensure_ascii=False)
        if ' - ' in blob: fails.append(tag+': ascii dash')
        if any(0x4e00<=ord(ch)<=0x9fff for ch in blob): fails.append(tag+': CJK chars')
        body=' '.join(b['heading']+' '+b['text'] for b in bl)+' '+d['real_life_scene']+' '+d['central_question']
        body+=' '+d['real_world_connection']+' '+json.dumps(d['reality_check'],ensure_ascii=False)+' '+d['status']
        yrs=[int(x) for x in re.findall(r'\b(1[5-9]\d\d|20\d\d)\b',body)]
        diffs={str(abs(a-b)) for a in yrs for b in yrs}
        unsup=[n for n in re.findall(r'\b(\d[\d,\.]*)\b',c['title']+' '+c['hook']) if n not in '0 1 2 3 4 5 6'.split() and n not in body and n not in diffs]
        if unsup: fails.append('%s: unsupported card numbers %s'%(tag,unsup))
        print('  %s chip=%-13s bl=%d max=%3d tot=%4d T=%2d H=%3d sc=%3d st=%2d unsup=%s'%(
            tag,got,len(bl),max(len(b['text']) for b in bl),sum(len(b['text']) for b in bl),
            len(c['title']),len(c['hook']),len(d['real_life_scene']),len(d['status']),unsup or '-'))
    if fails: continue
    nd=calendar.monthrange(2026,mth)[1]
    days=[x['day'] for x in m['topics']]
    assert days==list(range(OFF[mth]+1,OFF[mth]+nd+1)),'day seq m%d'%mth
    assert len({x['card']['title'] for x in m['topics']})==nd,'dup titles m%d'%mth
    assert len({x['card']['hook'] for x in m['topics']})==nd,'dup hooks m%d'%mth
    out=json.dumps(m,indent=2,ensure_ascii=False)
    assert ' - ' not in out and not out.endswith('\n')
    p.write_text(out,encoding='utf-8')
    print('  MERGED %d patches into month_%02d: %d -> %d B'%(len(recs),mth,len(raw),len(out.encode())))
print('\nGUARD FAILS: %d'%len(fails))
for f in fails: print('  !! '+f)
sys.exit(1 if fails else 0)
