# -*- coding: utf-8 -*-
"""Shared builder for the ten planned Indian Economy chapters."""
from common import mcq,ttt_subtopic,cb_subtopic
from economy_ch1_3_data import CHAPTERS as C13
from economy_ch3_data import CHAPTER as C3
from economy_ch4_6_data import CHAPTERS as C46
from economy_ch7_10_data import CHAPTERS as C710
CHAPTERS={**C13,3:C3,**C46,**C710}

def _records(chapter_no,widget):
 ch=CHAPTERS[chapter_no];out=[];facts_ch=ch
 for n,u in enumerate(ch['units'],1):
  facts=u['facts'];tag=u['tag'];qs=[]
  for i,(concept,concept_hi,answer,answer_hi) in enumerate(facts):
   if widget=='ttt':
    distractors=[(i+2)%10,(i+5)%10,(i+7)%10]
    qe=f"In {u['title']}, which statement correctly describes {concept}?"
    qh=f"{u['title_hi']} में {concept_hi} का सही वर्णन कौन-सा है?"
    explanation=f"{answer} Connect this rule to the related concepts and real-world choices described in this lesson."
   else:
    target=(i+1)%10
    target_concept,target_hi,target_answer,target_answer_hi=facts[target]
    distractors=[i,(i+3)%10,(i+6)%10]
    qe=f"In {u['title']}, which statement belongs to {target_concept} rather than {concept}?"
    qh=f"{u['title_hi']} में {concept_hi} और {target_hi} का अंतर करते हुए, कौन-सा कथन {target_hi} से जुड़ता है?"
    explanation=f"{target_answer} The contrast is with {concept}, whose defining fact is: {answer}"
    answer,answer_hi=target_answer,target_answer_hi
   qs.append(mcq(f"{widget}_eco_{chapter_no}_{u['slug']}_{i+1:02d}",qe,qh,[answer]+[facts[j][2] for j in distractors],[answer_hi]+[facts[j][3] for j in distractors],0,explanation,tag))
  if widget=='ttt':
   points=[]
   for i in range(0,10,2):
    a,b=facts[i],facts[i+1]
    points.append({"heading":f"{a[0]} and the connected idea","body":f"{a[2]} {b[2]} Together, these points connect the definition to the practical decision or consequence that follows. This helps distinguish similar economic terms and anticipate who gains, who pays or what changes next."})
   rows=[[r[0],r[1],"; ".join(r[2:])] for r in u['rows']]
   out.append(ttt_subtopic('economy',chapter_no,ch['slug'],ch['en'],ch['hi'],n,u['slug'],u['title'],u['title_hi'],tag,u['hook'],u['anchor'],points,
      ['Dimension','First concept','Related concept'],rows,[facts[0][2],facts[1][2]],qs[:2],qs[2:]))
  else:
   alerts=[u['anchor'],f"Do not treat {u['pair'][0]} and {u['pair'][2]} as interchangeable; they answer different economic questions.",
      "Check the base, time period, eligibility, payer and beneficiary before comparing an economic figure or programme."]
   rows=[{"criteria":r[0],"a":r[1],"b":"; ".join(r[2:])} for r in u['rows']]
   out.append(cb_subtopic('economy',chapter_no,ch['slug'],ch['en'],ch['hi'],n,u['slug'],u['title'],u['title_hi'],u['pair'][0],u['pair'][1],u['pair'][2],u['pair'][3],tag,u['anchor'],rows,alerts,qs))
 return out

def make_ttt(chapter_no):return _records(chapter_no,'ttt')
def make_cb(chapter_no):return _records(chapter_no,'cb')
