# -*- coding: utf-8 -*-
"""Shared generator for the Polity chapters 5–8 sprint data."""
from common import mcq, ttt_subtopic, cb_subtopic
from polity_finish_data import CHAPTERS

def _records(chapter_no, widget):
    ch=CHAPTERS[chapter_no]; out=[]; cslug=ch['slug']; cen=ch['en']; chi=ch['hi']
    for number,u in enumerate(ch['units'],1):
        facts=u['facts']; tag=u['tag']
        qs=[]
        for i,(concept,concept_hi,answer,answer_hi) in enumerate(facts):
            # Rotate distractors within the same conceptual unit, so each option is factual
            # somewhere in the lesson but only one answers this precise stem.
            if widget=='ttt':
                distractor_ids=[(i+2)%10,(i+5)%10,(i+7)%10]
                qe=f"For {u['title']}, which statement correctly describes {concept}?"
                qh=f"{u['title_hi']} के संदर्भ में {concept_hi} का सही वर्णन कौन-सा कथन करता है?"
                explanation=f"{answer} This is the key rule to distinguish {concept} from the other institutions and procedures in this chapter."
            else:
                target=(i+1)%10
                target_concept,target_hi,target_answer,target_answer_hi=facts[target]
                distractor_ids=[i,(i+3)%10,(i+6)%10]
                qe=f"In {u['title']}, which rule belongs to {target_concept} rather than {concept}?"
                qh=f"{u['title_hi']} में {concept_hi} और {target_hi} का अंतर करते हुए, कौन-सा नियम {target_hi} से जुड़ता है?"
                explanation=f"{target_answer} This belongs to {target_concept}; the contrasting rule for {concept} is: {answer}"
                answer,answer_hi=target_answer,target_answer_hi
            oe=[answer]+[facts[j][2] for j in distractor_ids]
            oh=[answer_hi]+[facts[j][3] for j in distractor_ids]
            qs.append(mcq(f"{widget}_pol_{chapter_no}_{u['slug']}_{i+1:02d}",qe,qh,oe,oh,0,explanation,tag))
        if widget=='ttt':
            points=[]
            for i in range(0,10,2):
                f1,f2=facts[i],facts[i+1]
                points.append({"heading":f"{f1[0]}: connect the rule to its context",
                    "body":f"{f1[2]} {f2[2]} Read these together: the first tells you the constitutional rule, while the second shows how it works beside a related rule. This prevents mixing up offices, powers, time limits or remedies."})
            rows=[[r[0],r[1],"; ".join(r[2:])] for r in u['rows']]
            out.append(ttt_subtopic('polity',chapter_no,cslug,cen,chi,number,u['slug'],u['title'],u['title_hi'],tag,
                u['hook'],u['anchor'],points,['Question','First side','Related side'],rows,
                [u['facts'][0][2],u['facts'][1][2]],qs[:2],qs[2:]))
        else:
            alerts=[u['anchor'],
                    f"Do not treat {u['pair'][0]} and {u['pair'][2]} as interchangeable: the Constitution assigns them different roles.",
                    "Check the Article, institution, trigger and time limit separately; a familiar label does not make two procedures identical."]
            out.append(cb_subtopic('polity',chapter_no,cslug,cen,chi,number,u['slug'],u['title'],u['title_hi'],
                u['pair'][0],u['pair'][1],u['pair'][2],u['pair'][3],tag,u['anchor'],
                [{"criteria":r[0],"a":r[1],"b":"; ".join(r[2:])} for r in u['rows']],alerts,qs))
    return out

def make_ttt(chapter_no): return _records(chapter_no,'ttt')
def make_cb(chapter_no): return _records(chapter_no,'cb')
