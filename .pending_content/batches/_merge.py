import json, pathlib, calendar, sys
from collections import Counter
P=pathlib.Path('flutter_app/content/science_stories/science_stories_month_01.json')
raw=json.loads(pathlib.Path('.pending_content/batches/_raw_month01.json').read_text(encoding='utf-8'))
FULL,UPG=raw['FULL'],{int(k):v for k,v in raw['UPG'].items()}
# --- idempotent trim: d31 block 4 ---
for s in FULL:
    if s['day']==31:
        b=s['detail']['explanation'][3]
        b['text']=b['text'].replace('zyadatar housewives ko padhati thin, aur khud housewife banne se jadti rahin.',
                                    'zyadatar housewives ko padhati thin.')
LIM=dict(title=81,hook=165,central_question=115,real_life_scene=233,real_world_connection=325,
         established=140,misconception=135,status=76)
KEYS_T=['day','category','card','detail']; KEYS_C=['title','hook','cta']
KEYS_D=['real_life_scene','central_question','explanation','real_world_connection','reality_check','status','sources']
def dart_kind(st):
    t=(st or '').lower()
    if not t.strip(): return 'other'
    for k,n in (('disproven','disproven'),('proven','proven'),('unsolved','unsolved'),('divided','divided'),
                ('review','underReview'),('not established','notEstablished')):
        if k in t: return n
    return 'other'
fails=[]
for s in FULL:
    tag='d%d'%s['day']; d=s['detail']; ship={k:v for k,v in s.items() if k!='expectedKind'}
    if list(ship.keys())!=KEYS_T: fails.append(tag+': topic keys')
    if list(s['card'].keys())!=KEYS_C: fails.append(tag+': card keys')
    if list(d.keys())!=KEYS_D: fails.append(tag+': detail keys')
    if list(d['reality_check'].keys())!=['established','misconception']: fails.append(tag+': rc keys')
    for b in d['explanation']:
        if list(b.keys())!=['heading','text']: fails.append(tag+': block keys')
        if not b['heading'].strip() or not b['text'].strip(): fails.append(tag+': empty block')
    for sr in d['sources']:
        if list(sr.keys())!=['title','url']: fails.append(tag+': source keys')
        if not sr['url'].startswith('https://'): fails.append(tag+': non-https')
    def chk(n,v,hi):
        if len(v)>hi: fails.append('%s.%s: %d > %d'%(tag,n,len(v),hi))
    chk('title',s['card']['title'],LIM['title']); chk('hook',s['card']['hook'],LIM['hook'])
    for k in ('central_question','real_life_scene','real_world_connection'): chk(k,d[k],LIM[k])
    chk('established',d['reality_check']['established'],LIM['established'])
    chk('misconception',d['reality_check']['misconception'],LIM['misconception'])
    chk('status',d['status'],LIM['status'])
    if not (4<=len(d['explanation'])<=6): fails.append(tag+': blocks %d'%len(d['explanation']))
    if not (1<=len(d['sources'])<=3): fails.append(tag+': sources %d'%len(d['sources']))
    bl=[len(b['text']) for b in d['explanation']]
    if max(bl)>520: fails.append(tag+': longest block %d>520'%max(bl))
    if sum(bl)>2715: fails.append(tag+': TOTAL %d>2715'%sum(bl))
    if ' - ' in json.dumps(ship,ensure_ascii=False): fails.append(tag+': ascii dash')
    got=dart_kind(d['status'])
    if got!=s['expectedKind']: fails.append('%s: chip=%s expected=%s'%(tag,got,s['expectedKind']))
    print('  FULL %-4s chip=%-11s bl=%d max=%d tot=%d t=%d h=%d cq=%d sc=%d rwc=%d est=%d mis=%d st=%d src=%d'%(
        tag,got,len(bl),max(bl),sum(bl),len(s['card']['title']),len(s['card']['hook']),len(d['central_question']),
        len(d['real_life_scene']),len(d['real_world_connection']),len(d['reality_check']['established']),
        len(d['reality_check']['misconception']),len(d['status']),len(d['sources'])))
for day,u in sorted(UPG.items()):
    sc,st=u['real_life_scene'],u['status']
    if len(sc)>LIM['real_life_scene']: fails.append('UPG d%d scene %d>233'%(day,len(sc)))
    if ' - ' in sc: fails.append('UPG d%d scene ascii dash'%day)
    if st is None:
        print('  UPG  d%-3d scene=%3d/233 status=(unchanged)'%(day,len(sc)))
    else:
        if len(st)>LIM['status']: fails.append('UPG d%d status %d>76'%(day,len(st)))
        if ' - ' in st: fails.append('UPG d%d status ascii dash'%day)
        print('  UPG  d%-3d scene=%3d/233 status=%2d/76 chip=%s'%(day,len(sc),len(st),dart_kind(st)))
b1p=pathlib.Path('.pending_content/batches/batch1.json'); B1=[]
if b1p.exists():
    b1=json.loads(b1p.read_text(encoding='utf-8'))
    rows=b1 if isinstance(b1,list) else b1.get('stories',b1.get('topics',[]))
    B1=[r for r in rows if r.get('month')==1]
    print('  batch1.json %d B -> month-1 rows %s'%(b1p.stat().st_size,[r['day'] for r in B1]))
    for r in B1:
        d=r['detail']; tag='d%d'%r['day']
        if len(r['card']['title'])>LIM['title']: fails.append(tag+' title>81')
        if len(r['card']['hook'])>LIM['hook']: fails.append(tag+' hook>165')
        if len(d['real_life_scene'])>LIM['real_life_scene']: fails.append(tag+' scene>233')
        if len(d['status'])>LIM['status']: fails.append(tag+' status>76')
        if sum(len(b['text']) for b in d['explanation'])>2715: fails.append(tag+' total>2715')
        if dart_kind(d['status'])!=r['expectedKind']:
            fails.append('%s chip=%s exp=%s'%(tag,dart_kind(d['status']),r['expectedKind']))
else:
    print('  !! batch1.json MISSING')
print('\n  GUARD FAILS: %d'%len(fails))
for f in fails: print('    !! '+f)
if fails: sys.exit(1)
before=P.read_bytes(); m=json.loads(before.decode('utf-8')); root_keys=list(m.keys())
byday={t['day']:t for t in m['topics']}
old={d:{'title':t['card']['title'],'status':t['detail']['status'],
        'scene':len(t['detail']['real_life_scene']),'src':len(t['detail']['sources']),
        'chars':sum(len(b['text']) for b in t['detail']['explanation'])} for d,t in byday.items()}
nfull=nupg=0
for s in FULL:
    ship={k:v for k,v in s.items() if k!='expectedKind'}
    idx=[i for i,t in enumerate(m['topics']) if t['day']==s['day']][0]; m['topics'][idx]=ship; nfull+=1
for r in B1:
    ship={k:v for k,v in r.items() if k not in ('month','expectedKind')}
    idx=[i for i,t in enumerate(m['topics']) if t['day']==r['day']][0]; m['topics'][idx]=ship; nfull+=1
for day,u in UPG.items():
    idx=[i for i,t in enumerate(m['topics']) if t['day']==day][0]
    m['topics'][idx]['detail']['real_life_scene']=u['real_life_scene']
    if u['status'] is not None: m['topics'][idx]['detail']['status']=u['status']
    nupg+=1
days=[t['day'] for t in m['topics']]
assert days==list(range(1,32)), 'days broken len=%d'%len(days)
assert list(m.keys())==root_keys, 'root keys changed'
assert m['coverage']=={'start_day':1,'end_day':31,'complete_month':True}, m['coverage']
assert m['coverage']['end_day']==calendar.monthrange(2026,1)[1]
blob=json.dumps(m,indent=2,ensure_ascii=False)
assert ' - ' not in blob, 'ascii dash in shipped file'
titles=[t['card']['title'] for t in m['topics']]; assert len(set(titles))==31, 'dup titles'
hooks=[t['card']['hook'] for t in m['topics']]; assert len(set(hooks))==31, 'dup hooks'
kc=Counter(); bare=0; nosrc=0
BARE={'proven','divided','disproven','still unsolved','not established','other'}
for t in m['topics']:
    d=t['detail']; kc[dart_kind(d['status'])]+=1
    if d['status'].strip().lower() in BARE: bare+=1
    if not d['sources']: nosrc+=1
    assert list(t.keys())==KEYS_T and list(d.keys())==KEYS_D, 'd%d key order'%t['day']
    assert 4<=len(d['explanation'])<=6
    assert all(len(b['text'])<=671 for b in d['explanation'])
    assert sum(len(b['text']) for b in d['explanation'])<=2715
    assert len(d['status'])<=76 and len(d['real_life_scene'])<=233
    assert 1<=len(d['sources'])<=3
    for s_ in d['sources']: assert s_['url'].startswith('https://')
P.write_text(blob,encoding='utf-8'); after=P.read_bytes()
print('\n  MERGED: %d full rewrites + %d scene/status upgrades'%(nfull,nupg))
print('  file %d -> %d B ; trailing newline: %s'%(len(before),len(after),'YES' if after.endswith(b'\n') else 'NO'))
print('  chips: %s ; bare chips left: %d ; w/o source: %d'%(dict(kc),bare,nosrc))
print('\n  day | kind      | OLD status -> NEW status | sc | src | chars')
for d in range(1,32):
    new=m['topics'][d-1]; o=old[d]
    ch_st=o['status']!=new['detail']['status']; ch_ti=o['title']!=new['card']['title']
    if ch_st or ch_ti:
        nch=sum(len(b['text']) for b in new['detail']['explanation'])
        print('  %3d [%s] %-26s -> %-40s sc %3d->%3d src %d->%d ch %4d->%4d'%(
            d,'REWRITE' if ch_ti else 'upgrade',o['status'][:26],new['detail']['status'][:40],
            o['scene'],len(new['detail']['real_life_scene']),o['src'],len(new['detail']['sources']),o['chars'],nch))
