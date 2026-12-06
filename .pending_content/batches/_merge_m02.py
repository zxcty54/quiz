import json, pathlib, calendar, re, sys
from collections import Counter
RAW=sys.argv[1]
ALLOW_CATEGORY_CHANGE={44}  # Hilbert's Hotel (GK explainer) -> Thermus aquaticus / Taq-PCR credit story
B=json.loads(pathlib.Path(RAW).read_text(encoding='utf-8'))
# ---- inline fixes ----
for s in B:
    if s['day']==36:
        s['card']['title']="Simple rule, 1937 se khula sawaal: kya har number 1 pe pahunchta hai?"
    if s['day']==37:
        s['detail']['status']="Still unsolved: gap 246 is established; gap 2 is not"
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
for s in B:
    tag='d%d'%s['day']; d=s['detail']; c=s['card']; ship={k:v for k,v in s.items() if k not in ('month','expectedKind')}
    if list(ship.keys())!=KEYS_T: fails.append(tag+': topic keys %s'%list(ship.keys()))
    if list(c.keys())!=KEYS_C: fails.append(tag+': card keys')
    if list(d.keys())!=KEYS_D: fails.append(tag+': detail keys')
    if list(d['reality_check'].keys())!=['established','misconception']: fails.append(tag+': rc keys')
    for b in d['explanation']:
        if list(b.keys())!=['heading','text']: fails.append(tag+': block keys')
        if not b['heading'].strip() or not b['text'].strip(): fails.append(tag+': empty block')
    for sr in d['sources']:
        if list(sr.keys())!=['title','url']: fails.append(tag+': source keys')
        if not sr['url'].startswith('https://'): fails.append(tag+': non-https')
    for k in ('title','hook'):
        if len(c[k])>LIM[k]: fails.append('%s.%s %d>%d'%(tag,k,len(c[k]),LIM[k]))
    for k in ('central_question','real_life_scene','real_world_connection','status'):
        if len(d[k])>LIM[k]: fails.append('%s.%s %d>%d'%(tag,k,len(d[k]),LIM[k]))
    for k in ('established','misconception'):
        if len(d['reality_check'][k])>LIM[k]: fails.append('%s.%s %d>%d'%(tag,k,len(d['reality_check'][k]),LIM[k]))
    if not (4<=len(d['explanation'])<=6): fails.append('%s: blocks %d'%(tag,len(d['explanation'])))
    if not (1<=len(d['sources'])<=3): fails.append('%s: sources %d'%(tag,len(d['sources'])))
    bl=[len(b['text']) for b in d['explanation']]
    if max(bl)>520: fails.append('%s: longest block %d>520'%(tag,max(bl)))
    if sum(bl)>2715: fails.append('%s: TOTAL %d>2715'%(tag,sum(bl)))
    if ' - ' in json.dumps(ship,ensure_ascii=False): fails.append(tag+': ascii dash')
    got=dart_kind(d['status'])
    if got!=s['expectedKind']: fails.append('%s: chip=%s expected=%s'%(tag,got,s['expectedKind']))
    # unsupported-number check: title/hook digits must be in body or a difference of two body years
    body=' '.join(b['heading']+' '+b['text'] for b in d['explanation'])
    body+=' '+d['real_life_scene']+' '+d['central_question']+' '+d['real_world_connection']
    body+=' '+json.dumps(d['reality_check'],ensure_ascii=False)+' '+d['status']
    yrs=[int(x) for x in re.findall(r'\b(1[5-9]\d\d|20\d\d)\b',body)]
    diffs={str(abs(a-b)) for a in yrs for b in yrs}
    nums=[n for n in re.findall(r'\b(\d[\d,\.]*)\b',c['title']+' '+c['hook']) if n not in '1 2 3 4 5 6 0'.split()]
    unsup=[n for n in nums if n not in body and n not in diffs]
    if unsup: fails.append('%s: unsupported numbers in card %s (body years %s)'%(tag,unsup,sorted(set(yrs))))
    print('  %s chip=%-13s bl=%d max=%3d tot=%4d T=%2d H=%3d cq=%3d sc=%3d rwc=%3d st=%2d src=%d unsup=%s'%(
        tag,got,len(bl),max(bl),sum(bl),len(c['title']),len(c['hook']),len(d['central_question']),
        len(d['real_life_scene']),len(d['real_world_connection']),len(d['status']),len(d['sources']),unsup or '-'))
print('\n  GUARD FAILS: %d'%len(fails))
for f in fails: print('    !! '+f)
if fails: sys.exit(1)
# ---- merge ----
mth=B[0]['month']
P=pathlib.Path('flutter_app/content/science_stories/science_stories_month_%02d.json'%mth)
before=P.read_bytes(); m=json.loads(before.decode('utf-8'))
cur={t['day']:t for t in m['topics']}
OFF={1:0,2:31,3:59,4:90,5:120,6:151,7:181,8:212,9:243,10:273,11:304,12:334}
nd=calendar.monthrange(2026,mth)[1]
for s in B:
    assert s['day'] in cur, 'day %d not in month %d'%(s['day'],mth)
    if cur[s['day']]['category']!=s['category']:
        assert s['day'] in ALLOW_CATEGORY_CHANGE, 'd%d category drift: %r -> %r'%(s['day'],cur[s['day']]['category'],s['category'])
        print('  NOTE d%d category replaced: %r -> %r'%(s['day'],cur[s['day']]['category'],s['category']))
    idx=[i for i,t in enumerate(m['topics']) if t['day']==s['day']][0]
    m['topics'][idx]={k:v for k,v in s.items() if k not in ('month','expectedKind')}
days=[t['day'] for t in m['topics']]
assert days==list(range(OFF[mth]+1,OFF[mth]+nd+1)), 'day sequence broken'
blob=json.dumps(m,indent=2,ensure_ascii=False)
assert ' - ' not in blob
assert len({t['card']['title'] for t in m['topics']})==nd, 'dup titles'
assert len({t['card']['hook'] for t in m['topics']})==nd, 'dup hooks'
P.write_text(blob,encoding='utf-8'); after=P.read_bytes()
print('\n  MERGED %d stories into month_%02d'%(len(B),mth))
print('  %d -> %d B ; trailing newline: %s'%(len(before),len(after),'YES' if after.endswith(b'\n') else 'NO'))
