"""Weakness scan for the 365-day Hindi science corpus.

Measures ABSENCE OF EVIDENCE (the thing the old tension score missed):
  years  distinct 4-digit discovery years in the body
  units  measured numbers (a number attached to a unit / quantity word)
  named  distinct named people, institutions or journals
  chars  total body length (blocks only)
  src    number of sources
  dup    worst pairwise 6-word-shingle overlap between two blocks
         (the "blocks 3-5 repeat the same sentence" signal)
  hedge  hedging phrases ("ho sakta hai", "non-specific", ...)

score = 3*years + min(units,8) + 1.5*named + chars/900
        + (4 if src>1 else 0) - 6*dup - 0.4*hedge
"""
import json, glob, re, sys, pathlib

YEAR = re.compile(r'\b(1[5-9]\d\d|20\d\d)\b')
UNIT = re.compile(r'\d[\d,.]*\s*(?:%|°C|g/L|mg|ml|km|m/s|nm|Hz|kW|kg|'
                  r'crore|lakh|million|billion|saal|mahine|din|ghante|'
                  r'minute|second|bachche|patients|cases|log|cells|metre|meter)', re.I)
NAMED = re.compile(
    r'\b(WHO|NASA|ISRO|CERN|NIH|CDC|ICMR|MIT|IISc|TIFR|BNHS|ASI|ESA|JAXA|NOAA|USGS|'
    r'Lancet|Nature|Science|PNAS|NEJM|BMJ|JAMA|Cochrane|Nobel|Royal Society|'
    r'et al\.?|Dr\.?|Prof\.?|Sir)\b')
HEDGE = re.compile(r'ho sakta|non-specific|shayad|maybe|kuch log|zaroori nahi|'
                   r'sambhav hai|pata nahi|clear nahi', re.I)

def shingles(words, n=6):
    return {' '.join(words[i:i+n]) for i in range(max(0, len(words)-n+1))}

def dup_score(texts):
    if len(texts) < 2: return 0.0
    sh = [shingles(t.lower().split()) for t in texts]
    worst = 0.0
    for i in range(len(sh)):
        for j in range(i+1, len(sh)):
            a, b = sh[i], sh[j]
            if not a or not b: continue
            small, big = (a, b) if len(a) <= len(b) else (b, a)
            worst = max(worst, len(small & big)/len(small))
    return round(worst, 2)

def scan():
    rows = []
    for f in sorted(glob.glob('flutter_app/content/science_stories/science_stories_month_*.json')):
        m = json.loads(pathlib.Path(f).read_bytes().decode('utf-8'))
        for t in m['topics']:
            d = t['detail']; ex = d.get('explanation') or []
            texts = [b.get('text','') for b in ex]
            body = ' '.join((b.get('heading','')+' '+b.get('text','')) for b in ex)
            full = body+' '+d.get('real_life_scene','')+' '+d.get('central_question','')+' '+ \
                   d.get('real_world_connection','')+' '+json.dumps(d.get('reality_check',{}),ensure_ascii=False)+' '+ \
                   d.get('status','')
            years = len(set(YEAR.findall(full)))
            units = len(UNIT.findall(full))
            named = len(set(NAMED.findall(full)))
            chars = sum(len(x) for x in texts)
            src = len(d.get('sources') or [])
            dup = dup_score(texts)
            hedge = len(HEDGE.findall(body))
            sc = (3*years + min(units,8) + 1.5*named + chars/900 +
                  (4 if src>1 else 0) - 6*dup - 0.4*hedge)
            rows.append(dict(month=m['month'], day=t['day'], cat=t.get('category',''),
                             title=t['card']['title'], years=years, units=units, named=named,
                             chars=chars, src=src, dup=dup, hedge=hedge,
                             score=round(sc,1), blocks=len(texts),
                             status=d.get('status','')))
    rows.sort(key=lambda r: r['score'])
    return rows

if __name__ == '__main__':
    rows = scan()
    weak = [r for r in rows if r['score'] < 6]
    out = pathlib.Path('.pending_content/batches/weak_worklist.json')
    out.write_text(json.dumps(weak, indent=2, ensure_ascii=False), encoding='utf-8')
    allout = pathlib.Path('.pending_content/batches/simple_slots_scan.json')
    allout.write_text(json.dumps(rows, indent=2, ensure_ascii=False), encoding='utf-8')
    print('stories=%d  weak(score<6)=%d  -> %s' % (len(rows), len(weak), out))
    print('median chars=%d  zero-year=%d  single-source=%d  dup>=0.45=%d' % (
        sorted(r['chars'] for r in rows)[len(rows)//2],
        sum(1 for r in rows if r['years']==0),
        sum(1 for r in rows if r['src']<2),
        sum(1 for r in rows if r['dup']>=0.45)))
    print('\nworst 30:')
    for r in weak[:30]:
        print('  d%-4d m%-2d %-28s y=%d u=%-2d n=%-2d c=%-4d s=%d dup=%.2f  %6.1f  %s' % (
            r['day'], r['month'], r['cat'][:28], r['years'], r['units'], r['named'],
            r['chars'], r['src'], r['dup'], r['score'], r['title'][:52]))
