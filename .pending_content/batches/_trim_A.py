import json, pathlib
P=pathlib.Path('.pending_content/batches/_raw_m02_A.json')
B=json.loads(P.read_text(encoding='utf-8'))
FIX={
 32:{'scene':"1964-65, Holmdel, New Jersey: Bell Labs ka horn antenna har direction se ek halka shor sun raha tha jo mausam ke saath nahi badalta tha. Unhone antenna ke andar pigeons ka basera suspect kiya, saaf kiya — shor wahi raha."},
 33:{'hook':"1927 mein Lemaître ne expanding universe ka relation publish kiya, ek aisi journal mein jo koi nahi padhta tha. 1929 mein wahi Hubble ke naam se famous hua."},
 35:{'hook':"Dono ek hi waqt pe hue. Mexico mein ~150 km chauda crater mila, aur India ke Deccan se itna lava nikla ki wo zameen pe dikhta hai. Dosh abhi tak settle nahi hua."},
 36:{'hook':"Even ho to aadha karo, odd ho to 3 se guna karke 1 jodo. 27 se shuru karein: 111 steps lagte hain aur beech mein 9232 tak pahunchta hai, phir 1 pe aata hai."},
 37:{'hook':"2013 mein ek lecturer ne paper submit kiya — saalon se unka koi bada kaam nahi chhapa tha. Usne prime gaps ko 70 million tak simet diya. Aaj 246 hai. Par 2 nahi."},
 38:{'hook':"1967 mein Jocelyn Bell ko chart pe ek 'scruffy' signal dikha. Uska naam pehle LGM-1 rakha gaya — Little Green Men. 1974 ka Nobel supervisor ko mila, unhe nahi."},
}
for s in B:
    f=FIX.get(s['day'])
    if not f: continue
    if 'hook' in f: s['card']['hook']=f['hook']
    if 'scene' in f: s['detail']['real_life_scene']=f['scene']
    print('  d%d hook=%d scene=%d title=%d'%(s['day'],len(s['card']['hook']),len(s['detail']['real_life_scene']),len(s['card']['title'])))
P.write_text(json.dumps(B,indent=2,ensure_ascii=False),encoding='utf-8')
print('  trimmed -> %d B'%P.stat().st_size)
