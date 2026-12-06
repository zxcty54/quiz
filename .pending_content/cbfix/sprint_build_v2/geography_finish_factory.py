# -*- coding: utf-8 -*-
"""Builders for Geography chapters 1–8."""
from common import mcq,ttt_subtopic,cb_subtopic
from geography_ch1_data import CHAPTER as CHAPTER_1
from geography_ch2_4_data import CHAPTERS as CHAPTERS_2_4
from geography_ch5_8_data import CHAPTERS as CHAPTERS_5_8

def _records(chapter,chapter_no,widget):
 out=[];slug=chapter['slug'];cen=chapter['en'];chi=chapter['hi']
 for n,u in enumerate(chapter['units'],1):
  qs=[];facts=u['facts'];tag=u['tag']
  for i,(concept,concept_hi,answer,answer_hi) in enumerate(facts):
   if widget=='ttt':
    distractors=[(i+2)%10,(i+5)%10,(i+7)%10]
    qe=f"In {u['title']}, which statement correctly describes {concept}?"
    qh=f"{u['title_hi']} में {concept_hi} का सही वर्णन कौन-सा है?"
    explanation=f"{answer} Keep this definition connected to the other processes and locations in this lesson."
   else:
    target=(i+1)%10
    target_concept,target_hi,target_answer,target_answer_hi=facts[target]
    distractors=[i,(i+3)%10,(i+6)%10]
    qe=f"In {u['title']}, which statement belongs to {target_concept} rather than {concept}?"
    qh=f"{u['title_hi']} में {concept_hi} और {target_hi} का अंतर करते हुए, कौन-सा कथन {target_hi} से जुड़ता है?"
    explanation=f"{target_answer} The contrast is with {concept}, whose defining fact is: {answer}"
    answer,answer_hi=target_answer,target_answer_hi
   qs.append(mcq(f"{widget}_geo_{chapter_no}_{u['slug']}_{i+1:02d}",qe,qh,[answer]+[facts[j][2] for j in distractors],[answer_hi]+[facts[j][3] for j in distractors],0,explanation,tag))
  if widget=='ttt':
   points=[]
   for i in range(0,10,2):
    f1,f2=facts[i],facts[i+1]
    points.append({"heading":f"{f1[0]} and the connected idea","body":f"{f1[2]} {f2[2]} Together, these ideas connect the geographical process to the places and patterns people observe. Use the cause, location or reference point to distinguish nearby terms and anticipate what changes next."})
   rows=[[r[0],r[1],"; ".join(r[2:])] for r in u['rows']]
   out.append(ttt_subtopic('geography',chapter_no,slug,cen,chi,n,u['slug'],u['title'],u['title_hi'],tag,u['hook'],u['anchor'],points,
     ['Dimension','First idea','Related idea'],rows,[facts[0][2],facts[1][2]],qs[:2],qs[2:]))
  else:
   alerts=[u['anchor'],f"Do not swap {u['pair'][0]} with {u['pair'][2]}: the reference, process or outcome differs.",
     "When a term feels similar, ask what it measures, where it occurs and what process causes it."]
   rows=[{"criteria":r[0],"a":r[1],"b":"; ".join(r[2:])} for r in u['rows']]
   out.append(cb_subtopic('geography',chapter_no,slug,cen,chi,n,u['slug'],u['title'],u['title_hi'],u['pair'][0],u['pair'][1],u['pair'][2],u['pair'][3],tag,u['anchor'],rows,alerts,qs))
 return out

def _get_chapter(n):
 if n==1:return CHAPTER_1
 if n in CHAPTERS_2_4:return CHAPTERS_2_4[n]
 return CHAPTERS_5_8[n]
def make_ttt(): return _records(CHAPTER_1,1,'ttt')
def make_cb(): return _records(CHAPTER_1,1,'cb')
def make_chapter_ttt(n): return _records(_get_chapter(n),n,'ttt')
def make_chapter_cb(n): return _records(_get_chapter(n),n,'cb')
