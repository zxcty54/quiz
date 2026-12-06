# -*- coding: utf-8 -*-
"""History TTT, Chapter 6: British expansion and the Revolt of 1857."""
from common import mcq, ttt_subtopic

CHAPTER = ("british_expansion_1857", "British Expansion & the Revolt of 1857", "ब्रिटिश विस्तार एवं 1857 का विद्रोह")

# Short, connected stories define unfamiliar terms and answer the natural follow-up:
# who did what, why did it happen, and what changed afterward?
NARRATIVE = {
    "european_companies_and_battles": [
        {"heading": "Pehle vyapari aaye—shasak banne nahi", "body": "Europe ke vyapari samundari raaste se Bharat aaye kyunki yahan kapda, masale aur doosra maal milta tha. Portuguese Vasco da Gama 1498 mein Calicut pahuncha. English East India Company ek vyapari company thi; Surat ki factory (1613) dukaan/maal rakhne aur vyapar karne ka thikana thi—factory ka matlab aaj ki machine wali factory nahi."},
        {"heading": "Vyapar se Bengal ki rajneeti tak", "body": "Bengal ka Nawab Siraj-ud-daulah Company ki badhti taqat se chintit tha. 1757 ke Plassey mein Robert Clive ki Company jeeti; Mir Jafar ne Nawab ka saath chhod diya. Is jeet ne Company ko Bengal ki rajneeti mein dakhal ka raasta diya, par abhi revenue par pakka adhikar nahi mila tha."},
        {"heading": "Buxar ne jeet ko aur pakka kiya", "body": "1764 mein Buxar ke yuddh mein Company ke Hector Munro ne teen shasakon ki mili-juli sena ko haraya: Bengal ke Mir Qasim, Awadh ke Shuja-ud-daulah aur Mughal badshah Shah Alam II. Isliye Plassey aur Buxar ko na milayein: Plassey mein Clive-Siraj; Buxar mein Munro-triple alliance."},
        {"heading": "Diwani ka seedha matlab kya tha?", "body": "1765 ki Allahabad Treaty ke baad Shah Alam II ne Company ko Bengal, Bihar aur Orissa ki Diwani di. Diwani ka matlab tha zameen se lagaan/rajasv vasool karne ka adhikar. Ab Company sirf maal bechne wali nahi rahi—uske paas sena bhi thi aur logon se tax vasoolne ka paisa bhi. Yahi vyapari se shasak banne ka bada mod tha."},
        {"heading": "Yaad rakhne ki seedhi timeline", "body": "1498: Vasco da Gama Calicut; 1613: English factory Surat; 1757: Plassey—Clive; 1764: Buxar—Hector Munro; 1765: Allahabad Treaty—Diwani. Yuddh ke baad wali sandhi/adhikar ka saal alag hai: Buxar 1764, Diwani 1765."},
    ],
    "company_policies_and_land_revenue": [
        {"heading": "Riyasat ko apne kabze mein liye bina dabav kaise?", "body": "Subsidiary Alliance mein raja ko Company ki sena apne rajya mein rakhni hoti thi aur uska kharcha dena hota tha. Badle mein Company suraksha ka vaada karti, par raja apni marzi se doosri shakti se samjhauta nahi kar pata. Lord Wellesley ne ise badhava diya; Hyderabad ne 1798 mein pehle maana. Dheere-dheere raja ki azadi kam hui."},
        {"heading": "Doctrine of Lapse kya kehti thi?", "body": "Dalhousie ke samay Company ne kuch riyasaton ko is tark par milaya ki raja ka apna janma hua beta/seedha uttaradhikari nahi hai; Company aksar god liye bete ko rajgaddi ka haq nahi maanti thi. Is policy ko Doctrine of Lapse kehte hain. Satara 1848 mein pehla aisa vilay tha. Har rajya ka vilay isi niyam se nahi hua—Awadh iska udaharan nahi."},
        {"heading": "Awadh ka case alag kyon tha?", "body": "Awadh ko 1856 mein Dalhousie ne 'bad governance' yaani kathit kharab prashasan ka bahana dekar milaya. Wahan uttaradhikari maujood tha, isliye ise Doctrine of Lapse kehna galat hai. 'Kathit' isliye, kyunki yeh British ka diya hua karan tha; isse yeh sabit nahi hota ki logon ne is vilay ko sahi maana."},
        {"heading": "Lagaan ka paisa kaise liya gaya?", "body": "Permanent Settlement (1793, Cornwallis) mein zamindar se lagaan ki rakam tay ki gayi; zamindar kisan se vasooli karta. Ryotwari mein Company seedhe kisan/ryot se lagaan leti—Thomas Munro isse juda naam hai. Mahalwari mein gaon ya mahal ko milkar zimmedar maana gaya. Seedha farq: zamindar, kisan, ya gaon—kis se bandobast hua?"},
        {"heading": "In policies ka aam logon par asar", "body": "In vyavasthaon ka maqsad Company ke liye lagatar aamdani aur siyasi kabza badhana tha. Lagaan na de paane par kisan aur zamindar par dabav badh sakta tha; riyasaton ka vilay hone par raja, sainik aur darbari apni jagah kho sakte the. Ye shikayatein 1857 ke bade asantosh ke kai karanon mein se kuch thi—eklauta karan nahi."},
    ],
    "revolt_of_1857_causes_and_leaders": [
        {"heading": "Gussa ek din mein paida nahi hua", "body": "1857 se pehle kai raja Company ke vilay se naraaz the; kuch sipahi vetan, niyam aur door bheje jaane ko lekar pareshan the; aam logon ko lagaan aur badlav ka bojh mehsoos hota tha. Isliye vidroh ke peeche siyasi, sainik aur samajik-arthik shikayatein thi—sirf ek cartridge nahi."},
        {"heading": "Cartridge ne chingari ka kaam kiya", "body": "Nayi rifle ke cartridge ko kholne ke liye sipahi ko uska sir daanton se kaatna padta tha. Afwah thi ki us par gaay aur suar ki charbi lagi hai—Hindu aur Muslim sipahiyon ke liye yeh dharmik roop se apmaan janak tha. Is baat ne pehle se jama gusse ko turant bhadka diya. Isliye ise chingari samjhein, saare karanon ka badal nahi."},
        {"heading": "Meerut se Delhi tak kya hua?", "body": "29 March 1857 ko Barrackpore mein Mangal Pandey ki ghatna hui. Bade vidroh ki shuruaat 10 May ko Meerut mein hui; sipahi Delhi pahunche aur buzurg Mughal badshah Bahadur Shah Zafar ko apna pratikatmak badshah maana. 'Pratikatmak' ka matlab: unka naam ekta ka nishan bana, lekin poore vidroh ko chalane wala ek mazboot kendriya neta nahi tha."},
        {"heading": "Har shehar ka apna neta", "body": "Kanpur mein Nana Saheb aur Tantia Tope; Lucknow/Awadh mein Begum Hazrat Mahal; Jhansi mein Rani Lakshmibai; Bareilly mein Khan Bahadur Khan; Delhi mein Bakht Khan jaise neta ubhre. Ye alag-alag kendr the. Sab jagah ek jaisi yojana, sena ya lakshya nahi tha—isi wajah se vidroh ko ek saath chalana mushkil hua."},
        {"heading": "Natija aur seema dono samjhein", "body": "British ne 1857–58 tak mukhya kendron ko daba diya. Vidroh safal hokar Company ko turant hata nahi saka, lekin isne British ko shasan ka tareeka badalne par majboor kiya. Ise 'sirf sipahiyon ka mamla' kehna bhi adhoora hai: ismein kai shasak, sipahi aur aam log alag-alag jagah shamil hue; bhagidari har kshetra mein ek jaisi nahi thi."},
    ],
    "bihar_1857_and_revolt_aftermath": [
        {"heading": "Bihar ka apna morcha", "body": "1857 mein Bihar ke Jagdishpur (aaj ke Bhojpur zिले) ke zamindar Babu Kunwar Singh ne Company ke khilaf hathiyar uthaye. Woh buzurg the, phir bhi apne ilaqe aur saathiyon ke sahare lade. Unki kahani se samajh aata hai ki vidroh sirf Delhi ya Meerut tak simit nahi tha; alag ilaqon mein apne neta aur apni wajah thi."},
        {"heading": "Jagdishpur aur Patna—do alag naam yaad rakhein", "body": "Kunwar Singh ka mukhya kendra Jagdishpur tha. Patna shahar mein Peer Ali Khan ne vidroh mein hissa liya; British ne unhe giraftar karke 1857 mein phansi di. Dono Bihar ke veer the, par jagah aur bhoomika alag thi: Kunwar Singh—Jagdishpur; Peer Ali—Patna."},
        {"heading": "Kunwar Singh ke baad", "body": "Kunwar Singh ke bhai Amar Singh ne unke baad bhi sangharsh jari rakha. Isse ek aur baat samajh aati hai: vidroh kisi ek vyakti ke saath khatam nahi hua, halanki British fauj ki zyada taqat aur alag-alag kendron ke beech kam samanvay ke karan pratirodh aakhir dab gaya."},
        {"heading": "1858 mein Company se Crown tak", "body": "1857 ke baad British Parliament ne Government of India Act 1858 banaya. Isne East India Company ka shasan khatam karke Bharat ka seedha niyantran British Crown—yaani Britain ke raja/rani ki sarkar—ko diya. Lord Canning pehle Viceroy bane; Viceroy Bharat mein Crown ke pratinidhi the. Dhyan rahe: badlav 1858 mein hua, vidroh 1857 mein shuru hua."},
        {"heading": "Is badlav ka matlab kya tha?", "body": "Ab Company vyapar kar sakti thi, lekin Bharat par shasan uske haath mein nahi raha. British sarkar ne riyasaton ko saath rakhne aur dharm mein dakhal na dene jaise vaade kiye. Isliye 1857 ko yaad karte waqt dono cheezein jodein: Bihar samet desh ke kai kshetron ka vidroh, aur uske baad 1858 mein Company rule ka ant."},
    ],
}

# Each tuple: p_id suffix, question EN/HI, four options EN/HI, correct index, explanation.
def q(suffix, en, hi, oe, oh, answer, why, tag):
    return mcq(f"ttt_hist_bex_{suffix}", en, hi, oe, oh, answer, why, tag)


def build_history_ttt_2():
    items = []
    chapter_slug, chapter_en, chapter_hi = CHAPTER
    units = [
        {
            "no": 1, "slug": "european_companies_and_battles", "title": ("European Companies, Plassey & Buxar", "यूरोपीय कंपनियाँ, प्लासी एवं बक्सर"),
            "tag": "history.colonial_india.european_companies",
            "hook": "Plassey (1757) ne Bengal mein raasta khola; Buxar (1764) aur Allahabad Treaty (1765) ne Company ko revenue power di.",
            "fail": "Students Plassey aur Buxar ke commanders, European arrival order, aur Diwani ke year ko interchange kar dete hain.",
            "core": ["Portuguese sabse pehle samudri raaste se aaye; Vasco da Gama 1498 mein Calicut pahuncha.", "Plassey: 1757, Robert Clive vs Siraj-ud-daulah; Mir Jafar ne betrayal kiya.", "Buxar: 1764, Hector Munro ne Bengal-Awadh-Mughal alliance ko haraya.", "Allahabad Treaty (1765) ke baad Company ko Bengal, Bihar aur Orissa ki Diwani mili."],
            "rows": [["Plassey", "1757; Robert Clive", "Siraj-ud-daulah defeated"], ["Buxar", "1764; Hector Munro", "Triple alliance defeated"], ["Allahabad Treaty", "1765; Robert Clive", "Diwani rights"], ["First English factory", "Surat, 1613", "Mughal permission" ]],
            "rules": ["Plassey = Clive; Buxar = Hector Munro.", "Company ki Diwani 1765 mein mili; battle Buxar 1764 mein hui."],
            "questions": [
                ("eu01","Who led the Company's army at the Battle of Plassey?","प्लासी के युद्ध में कंपनी की सेना का नेतृत्व किसने किया?",["Robert Clive","Hector Munro","Warren Hastings","Lord Wellesley"],["रॉबर्ट क्लाइव","हेक्टर मुनरो","वॉरेन हेस्टिंग्स","लॉर्ड वेलेजली"],0,"Robert Clive defeated Siraj-ud-daulah at Plassey in 1757."),
                ("eu02","Who commanded the British army at Buxar in 1764?","1764 के बक्सर युद्ध में ब्रिटिश सेना का सेनापति कौन था?",["Robert Clive","Hector Munro","Eyre Coote","Lord Cornwallis"],["रॉबर्ट क्लाइव","हेक्टर मुनरो","आयर कूट","लॉर्ड कॉर्नवालिस"],1,"Major Hector Munro led the Company forces at Buxar."),
                ("eu03","In which year was the Battle of Plassey fought?","प्लासी का युद्ध किस वर्ष लड़ा गया था?",["1757","1764","1765","1773"],["1757","1764","1765","1773"],0,"Plassey was fought on 23 June 1757."),
                ("eu04","Which ruler was defeated by Robert Clive at Plassey?","प्लासी में रॉबर्ट क्लाइव ने किस शासक को हराया?",["Mir Qasim","Siraj-ud-daulah","Shuja-ud-daulah","Shah Alam II"],["मीर कासिम","सिराजुद्दौला","शुजा-उद-दौला","शाह आलम द्वितीय"],1,"Siraj-ud-daulah was defeated after Mir Jafar's betrayal."),
                ("eu05","Which European reached Calicut in 1498 by the sea route?","1498 में समुद्री मार्ग से कालीकट कौन पहुँचा था?",["Vasco da Gama","Christopher Columbus","Albuquerque","Francis Xavier"],["वास्को द गामा","क्रिस्टोफर कोलंबस","अल्बुकर्क","फ्रांसिस जेवियर"],0,"Vasco da Gama landed at Calicut in 1498."),
                ("eu06","Which European power established the first English factory at Surat in 1613?","1613 में सूरत में पहली अंग्रेज़ी फैक्टरी किस शक्ति ने स्थापित की?",["English East India Company","Dutch East India Company","French East India Company","Portuguese Estado da Índia"],["अंग्रेज़ ईस्ट इंडिया कंपनी","डच ईस्ट इंडिया कंपनी","फ्रांसीसी ईस्ट इंडिया कंपनी","पुर्तगाली Estado da Índia"],0,"The English established a factory at Surat in 1613."),
                ("eu07","Which treaty granted the Company Diwani rights in Bengal, Bihar and Orissa?","किस संधि से कंपनी को बंगाल, बिहार और उड़ीसा की दीवानी मिली?",["Treaty of Allahabad","Treaty of Salbai","Treaty of Bassein","Treaty of Madras"],["इलाहाबाद की संधि","सालबाई की संधि","बसीन की संधि","मद्रास की संधि"],0,"The 1765 Treaty of Allahabad granted the Company revenue-collection rights."),
                ("eu08","The Battle of Buxar was fought in which year?","बक्सर का युद्ध किस वर्ष हुआ था?",["1757","1761","1764","1765"],["1757","1761","1764","1765"],2,"Buxar took place in 1764; the treaty followed in 1765."),
                ("eu09","Which Nawab betrayed Siraj-ud-daulah at Plassey?","प्लासी में किस नवाब ने सिराजुद्दौला के साथ विश्वासघात किया?",["Mir Jafar","Mir Qasim","Alivardi Khan","Shuja-ud-daulah"],["मीर जाफर","मीर कासिम","अलीवर्दी खान","शुजा-उद-दौला"],0,"Mir Jafar's defection helped Clive win at Plassey."),
                ("eu10","Which battle decisively strengthened Company rule in eastern India before the Diwani grant?","दीवानी मिलने से पहले किस युद्ध ने पूर्वी भारत में कंपनी की सत्ता निर्णायक रूप से मजबूत की?",["Battle of Buxar","Battle of Wandiwash","Third Battle of Panipat","Battle of Talikota"],["बक्सर का युद्ध","वांडीवाश का युद्ध","पानीपत का तीसरा युद्ध","तालीकोटा का युद्ध"],0,"Buxar's 1764 victory preceded the 1765 Diwani grant."),
            ],
        },
        {
            "no": 2, "slug": "company_policies_and_land_revenue", "title": ("Company Expansion, Annexation & Land Revenue", "कंपनी का विस्तार, विलय एवं भू-राजस्व"),
            "tag": "history.colonial_india.economic_impact",
            "hook": "Wellesley ki Subsidiary Alliance aur Dalhousie ki Doctrine of Lapse alag policies thi; Awadh ko lapse se nahi, alleged misrule se annex kiya gaya.",
            "fail": "Students policy-maker, first annexed state, land-revenue system aur Awadh annexation ka reason mix karte hain.",
            "core": ["Subsidiary Alliance Lord Wellesley ne chalayi; Hyderabad ne 1798 mein pehle accept ki.", "Doctrine of Lapse Lord Dalhousie se judi; Satara 1848 mein pehla annexation tha.", "Permanent Settlement 1793 mein Cornwallis ne Bengal region mein lagu kiya.", "Ryotwari mein cultivator se seedha settlement; Mahalwari mein village/mahal unit mahatvapurn thi."],
            "rows": [["Subsidiary Alliance", "Lord Wellesley", "Hyderabad, 1798"], ["Doctrine of Lapse", "Lord Dalhousie", "Satara, 1848"], ["Permanent Settlement", "Cornwallis, 1793", "Zamindars"], ["Ryotwari", "Thomas Munro", "Individual cultivators"]],
            "rules": ["Awadh 1856 mein alleged misgovernance ke naam par annex hua, Doctrine of Lapse se nahi.", "Permanent Settlement = Cornwallis; Ryotwari = Thomas Munro."],
            "questions": [
                ("pol01","Who introduced the Subsidiary Alliance as a major expansion policy?","विस्तार की प्रमुख नीति के रूप में सहायक संधि किसने शुरू की?",["Lord Wellesley","Lord Dalhousie","Lord Cornwallis","Warren Hastings"],["लॉर्ड वेलेजली","लॉर्ड डलहौज़ी","लॉर्ड कॉर्नवालिस","वॉरेन हेस्टिंग्स"],0,"Wellesley used the Subsidiary Alliance to expand Company influence."),
                ("pol02","Which state was the first to accept Wellesley's Subsidiary Alliance in 1798?","1798 में वेलेजली की सहायक संधि सबसे पहले किस राज्य ने स्वीकार की?",["Hyderabad","Mysore","Awadh","Maratha Peshwa"],["हैदराबाद","मैसूर","अवध","मराठा पेशवा"],0,"The Nizam of Hyderabad accepted it in 1798."),
                ("pol03","Who is associated with the Doctrine of Lapse?","व्यपगत सिद्धांत किस गवर्नर-जनरल से जुड़ा है?",["Lord Dalhousie","Lord Wellesley","Lord Ripon","Lord Canning"],["लॉर्ड डलहौज़ी","लॉर्ड वेलेजली","लॉर्ड रिपन","लॉर्ड कैनिंग"],0,"Dalhousie used the Doctrine of Lapse for annexations."),
                ("pol04","Which state was the first to be annexed under the Doctrine of Lapse?","व्यपगत सिद्धांत के अंतर्गत सबसे पहले किस राज्य का विलय किया गया?",["Satara","Jhansi","Nagpur","Awadh"],["सतारा","झाँसी","नागपुर","अवध"],0,"Satara was annexed in 1848, the first such case."),
                ("pol05","Who introduced the Permanent Settlement in 1793?","1793 में स्थायी बंदोबस्त किसने लागू किया?",["Lord Cornwallis","Thomas Munro","Lord Wellesley","Warren Hastings"],["लॉर्ड कॉर्नवालिस","थॉमस मुनरो","लॉर्ड वेलेजली","वॉरेन हेस्टिंग्स"],0,"Cornwallis introduced Permanent Settlement in 1793."),
                ("pol06","Under the Ryotwari system, revenue settlement was mainly made with whom?","रैयतवाड़ी व्यवस्था में राजस्व का बंदोबस्त मुख्यतः किससे होता था?",["Individual cultivators","Village zamindars","European planters","Trading guilds"],["व्यक्तिगत किसानों","ग्राम ज़मींदारों","यूरोपीय नीलहों","व्यापारी संघों"],0,"Ryotwari dealt directly with individual cultivators (ryots)."),
                ("pol07","Awadh was annexed in 1856 on the stated ground of what?","1856 में अवध का विलय किस घोषित आधार पर किया गया था?",["Misgovernment","No natural heir","Failure to pay tribute","Military defeat in 1857"],["कुशासन","प्राकृतिक उत्तराधिकारी न होना","कर न चुकाना","1857 में सैन्य पराजय"],0,"The British cited alleged misgovernment, not the Doctrine of Lapse."),
                ("pol08","Which settlement is associated with village or mahal as the revenue unit?","किस बंदोबस्त में गाँव या महाल राजस्व की इकाई था?",["Mahalwari","Ryotwari","Permanent Settlement","Ijaradari"],["महालवाड़ी","रैयतवाड़ी","स्थायी बंदोबस्त","इजारेदारी"],0,"Mahalwari assessed revenue through a village/mahal unit."),
                ("pol09","Thomas Munro is chiefly associated with which land-revenue system?","थॉमस मुनरो मुख्यतः किस भू-राजस्व व्यवस्था से जुड़े थे?",["Ryotwari","Mahalwari","Permanent Settlement","Taluqdari"],["रैयतवाड़ी","महालवाड़ी","स्थायी बंदोबस्त","ताल्लुकेदारी"],0,"Munro was a key architect of Ryotwari in southern India."),
                ("pol10","Which pair is correctly matched?","कौन-सा युग्म सही सुमेलित है?",["Wellesley—Subsidiary Alliance","Dalhousie—Permanent Settlement","Cornwallis—Ryotwari","Munro—Doctrine of Lapse"],["वेलेजली—सहायक संधि","डलहौज़ी—स्थायी बंदोबस्त","कॉर्नवालिस—रैयतवाड़ी","मुनरो—व्यपगत सिद्धांत"],0,"Wellesley is correctly matched with the Subsidiary Alliance."),
            ],
        },
        {
            "no": 3, "slug": "revolt_of_1857_causes_and_leaders", "title": ("Revolt of 1857: Causes, Course & Leaders", "1857 का विद्रोह: कारण, घटनाक्रम एवं नेता"),
            "tag": "history.modern_india.revolt_1857",
            "hook": "Meerut se 10 May 1857 ko shuru hua sipahi vidroh Delhi pahuncha; alag-alag kshetron mein alag neta ubhre.",
            "fail": "Exam traps revolt ki shuruaat, cartridges, Mughal figurehead, aur regional leaders ko ek doosre se badal dete hain.",
            "core": ["Greased cartridge controversy ne sepoy resentment ko turant bhadkaya; rifle cartridges ko daanton se kaatna hota tha.", "Meerut mein uprising 10 May 1857 ko phoota aur sipahi Delhi ki taraf badhe.", "Bahadur Shah Zafar ko Delhi mein symbolic emperor ghoshit kiya gaya.", "Kanpur—Nana Saheb; Lucknow—Begum Hazrat Mahal; Jhansi—Rani Lakshmibai."],
            "rows": [["Delhi", "Bahadur Shah Zafar", "Symbolic emperor"], ["Kanpur", "Nana Saheb", "With Tantia Tope"], ["Lucknow", "Begum Hazrat Mahal", "Awadh resistance"], ["Jhansi", "Rani Lakshmibai", "Central India"]],
            "rules": ["Vidroh ka pramukh aarambh Meerut, 10 May 1857 se maana jata hai.", "Bahadur Shah Zafar symbolic leader the; local commanders region-wise alag the."],
            "questions": [
                ("rev01","Where did the major uprising of 10 May 1857 begin?","10 मई 1857 का प्रमुख विद्रोह कहाँ शुरू हुआ?",["Meerut","Delhi","Kanpur","Lucknow"],["मेरठ","दिल्ली","कानपुर","लखनऊ"],0,"The sepoy uprising broke out at Meerut on 10 May 1857."),
                ("rev02","Which issue immediately triggered anger among many sepoys in 1857?","1857 में अनेक सिपाहियों के रोष को तत्काल किस मुद्दे ने भड़काया?",["Greased cartridges","Salt tax","Railway fares","Abolition of Persian"],["चर्बी वाले कारतूस","नमक कर","रेल किराया","फ़ारसी का उन्मूलन"],0,"The cartridge controversy was a major immediate trigger."),
                ("rev03","Who was proclaimed the symbolic emperor by rebels at Delhi?","दिल्ली में विद्रोहियों ने किसे प्रतीकात्मक सम्राट घोषित किया?",["Bahadur Shah Zafar","Akbar II","Nana Saheb","Tantia Tope"],["बहादुर शाह ज़फ़र","अकबर द्वितीय","नाना साहब","तात्या टोपे"],0,"The rebels rallied around the Mughal emperor Bahadur Shah Zafar."),
                ("rev04","Who led the uprising at Kanpur?","कानपुर में विद्रोह का नेतृत्व किसने किया?",["Nana Saheb","Kunwar Singh","Khan Bahadur Khan","Bakht Khan"],["नाना साहब","कुँवर सिंह","खान बहादुर खान","बख़्त ख़ाँ"],0,"Nana Saheb was a leading figure at Kanpur."),
                ("rev05","Who led the resistance at Lucknow during the Revolt of 1857?","1857 के विद्रोह में लखनऊ में प्रतिरोध का नेतृत्व किसने किया?",["Begum Hazrat Mahal","Rani Lakshmibai","Azizun Bai","Annie Besant"],["बेगम हज़रत महल","रानी लक्ष्मीबाई","अज़ीज़ुन बाई","एनी बेसेंट"],0,"Begum Hazrat Mahal led resistance in Lucknow/Awadh."),
                ("rev06","Which queen became a major leader of the revolt at Jhansi?","झाँसी में विद्रोह की प्रमुख नेता कौन-सी रानी बनीं?",["Rani Lakshmibai","Begum Hazrat Mahal","Rani Avantibai","Rani Durgavati"],["रानी लक्ष्मीबाई","बेगम हज़रत महल","रानी अवंतीबाई","रानी दुर्गावती"],0,"Rani Lakshmibai led the resistance at Jhansi."),
                ("rev07","Who was the principal rebel leader at Bareilly?","बरेली में विद्रोह के प्रमुख नेता कौन थे?",["Khan Bahadur Khan","Nana Saheb","Kunwar Singh","Maulvi Ahmadullah Shah"],["खान बहादुर ख़ाँ","नाना साहब","कुँवर सिंह","मौलवी अहमदुल्लाह शाह"],0,"Khan Bahadur Khan led the revolt in Bareilly."),
                ("rev08","Who was an important military commander of the rebels in Delhi?","दिल्ली में विद्रोहियों के एक प्रमुख सैन्य सेनानायक कौन थे?",["Bakht Khan","Lord Canning","Hugh Rose","Colin Campbell"],["बख़्त ख़ाँ","लॉर्ड कैनिंग","ह्यू रोज़","कॉलिन कैंपबेल"],0,"Bakht Khan joined the rebels in Delhi and assumed military leadership."),
                ("rev09","Which factor was one of the long-term causes of the 1857 revolt?","1857 के विद्रोह का एक दीर्घकालीन कारण कौन-सा था?",["Political annexations and discontent","Formation of the Muslim League","Partition of Bengal in 1905","Rowlatt Act"],["राजनीतिक विलय और असंतोष","मुस्लिम लीग की स्थापना","1905 का बंगाल विभाजन","रॉलेट एक्ट"],0,"Annexations and grievances among rulers and elites contributed to unrest."),
                ("rev10","Which description best fits the leadership of the 1857 revolt?","1857 के विद्रोह के नेतृत्व का सबसे उपयुक्त वर्णन क्या है?",["Regional leaders with a symbolic Mughal figurehead","A single centrally appointed commander","Only civilian leaders in Calcutta","A movement led by the Indian National Congress"],["प्रतीकात्मक मुगल सम्राट के साथ क्षेत्रीय नेता","एक केंद्रीय सेनापति","केवल कलकत्ता के नागरिक नेता","भारतीय राष्ट्रीय कांग्रेस का नेतृत्व"],0,"The revolt had regional centers and no single unified central command."),
            ],
        },
        {
            "no": 4, "slug": "bihar_1857_and_revolt_aftermath", "title": ("Bihar in 1857 & the Aftermath", "1857 में बिहार एवं विद्रोह के परिणाम"),
            "tag": "history.freedom_movement.bihar_freedom_struggle",
            "hook": "Bihar mein Jagdishpur ke buzurg zamindar Kunwar Singh aur Patna ke Peer Ali alag par yaadgaar morchon par lade.",
            "fail": "Kunwar Singh ko Patna ke Peer Ali se, aur 1858 ke Crown rule ko 1857 ke Company rule se mix kiya jata hai.",
            "core": ["Babu Kunwar Singh ne Jagdishpur (Shahabad, present-day Bhojpur) mein British ke khilaf sangharsh kiya.", "Peer Ali Khan ne July 1857 mein Patna ke uprising mein hissa liya; unhe phansi di gayi.", "Kunwar Singh ke bhai Amar Singh ne unke baad resistance jari rakha.", "Government of India Act 1858 ke baad Company rule samapt hua aur Crown rule shuru hua."],
            "rows": [["Jagdishpur", "Kunwar Singh", "Bihar's leading rebel"], ["Patna", "Peer Ali Khan", "Executed in 1857"], ["Continuation", "Amar Singh", "Kunwar Singh's brother"], ["Aftermath", "Government of India Act, 1858", "Crown rule"]],
            "rules": ["Kunwar Singh = Jagdishpur; Peer Ali = Patna city.", "1858 Act ne East India Company se British Crown ko shasan transfer kiya."],
            "questions": [
                ("bih01","Who led the revolt from Jagdishpur in Bihar in 1857?","1857 में बिहार के जगदीशपुर से विद्रोह का नेतृत्व किसने किया?",["Babu Kunwar Singh","Peer Ali Khan","Amar Singh","Rajendra Prasad"],["बाबू कुँवर सिंह","पीर अली ख़ाँ","अमर सिंह","राजेंद्र प्रसाद"],0,"Kunwar Singh led the revolt from Jagdishpur in Bihar."),
                ("bih02","Peer Ali Khan is especially associated with the uprising in which city?","पीर अली ख़ाँ 1857 के किस नगर के विद्रोह से विशेष रूप से जुड़े हैं?",["Patna","Jagdishpur","Gaya","Bhagalpur"],["पटना","जगदीशपुर","गया","भागलपुर"],0,"Peer Ali Khan took part in the Patna uprising and was executed."),
                ("bih03","Jagdishpur, the center of Kunwar Singh's resistance, is in which present-day Bihar district?","कुँवर सिंह के संघर्ष का केंद्र जगदीशपुर वर्तमान बिहार के किस ज़िले में है?",["Bhojpur","Patna","Gaya","Saran"],["भोजपुर","पटना","गया","सारण"],0,"Jagdishpur is in present-day Bhojpur district."),
                ("bih04","Who continued resistance in Bihar after Kunwar Singh?","कुँवर सिंह के बाद बिहार में प्रतिरोध किसने जारी रखा?",["Amar Singh","Peer Ali Khan","Bakht Khan","Maulvi Liaquat Ali"],["अमर सिंह","पीर अली ख़ाँ","बख़्त ख़ाँ","मौलवी लियाकत अली"],0,"Amar Singh, Kunwar Singh's brother, continued the struggle."),
                ("bih05","Which act transferred the governance of India from the Company to the British Crown?","किस अधिनियम ने भारत का शासन कंपनी से ब्रिटिश क्राउन को सौंपा?",["Government of India Act, 1858","Charter Act, 1833","Regulating Act, 1773","Indian Councils Act, 1861"],["भारत शासन अधिनियम, 1858","चार्टर अधिनियम, 1833","रेग्युलेटिंग एक्ट, 1773","भारतीय परिषद अधिनियम, 1861"],0,"The 1858 Act ended Company rule and placed India under the Crown."),
                ("bih06","Who became the first Viceroy of India after the transfer to Crown rule?","क्राउन शासन के बाद भारत का पहला वायसराय कौन बना?",["Lord Canning","Lord Dalhousie","Lord Ripon","Lord Curzon"],["लॉर्ड कैनिंग","लॉर्ड डलहौज़ी","लॉर्ड रिपन","लॉर्ड कर्ज़न"],0,"Lord Canning became the first Viceroy under Crown rule."),
                ("bih07","In which year did the East India Company's rule in India formally end?","भारत में ईस्ट इंडिया कंपनी का शासन औपचारिक रूप से किस वर्ष समाप्त हुआ?",["1858","1857","1861","1877"],["1858","1857","1861","1877"],0,"The Government of India Act 1858 transferred power to the Crown."),
                ("bih08","What was the main constitutional consequence of the Revolt of 1857?","1857 के विद्रोह का प्रमुख संवैधानिक परिणाम क्या था?",["Company rule ended and Crown rule began","India became a republic","The Indian National Congress was founded","Separate electorates began"],["कंपनी शासन समाप्त हुआ और क्राउन शासन शुरू हुआ","भारत गणराज्य बना","कांग्रेस की स्थापना हुई","पृथक निर्वाचन शुरू हुआ"],0,"The Crown assumed direct governance after 1858."),
                ("bih09","Kunwar Singh belonged to which broad social background in Bihar?","बिहार में कुँवर सिंह किस व्यापक सामाजिक पृष्ठभूमि से थे?",["A landed Rajput zamindar family","A Bengal-based trading family","A Company sepoy regiment","A Maratha royal family"],["भूमिधर राजपूत ज़मींदार परिवार","बंगाल का व्यापारी परिवार","कंपनी की सिपाही टुकड़ी","मराठा राजपरिवार"],0,"Kunwar Singh was a zamindar of the Ujjainiya Rajput lineage."),
                ("bih10","Which pair correctly matches Bihar's 1857 leaders with their centers?","बिहार के 1857 के नेताओं और उनके केंद्रों का सही युग्म कौन-सा है?",["Kunwar Singh—Jagdishpur; Peer Ali—Patna","Kunwar Singh—Patna; Peer Ali—Jagdishpur","Amar Singh—Delhi; Bakht Khan—Arrah","Peer Ali—Lucknow; Begum Hazrat Mahal—Patna"],["कुँवर सिंह—जगदीशपुर; पीर अली—पटना","कुँवर सिंह—पटना; पीर अली—जगदीशपुर","अमर सिंह—दिल्ली; बख़्त ख़ाँ—आरा","पीर अली—लखनऊ; बेगम हज़रत महल—पटना"],0,"Kunwar Singh led from Jagdishpur; Peer Ali was associated with Patna."),
            ],
        },
    ]
    for unit in units:
        questions = [q(*row, unit["tag"]) for row in unit["questions"]]
        record = ttt_subtopic(
            "history", 6, chapter_slug, chapter_en, chapter_hi,
            unit["no"], unit["slug"], unit["title"][0], unit["title"][1], unit["tag"],
            unit["hook"], unit["fail"], unit["core"],
            ["Topic", "Key fact", "Exam distinction"], unit["rows"], unit["rules"],
            questions[:2], questions[2:],
        )
        record["truth_theory"]["core_points"] = NARRATIVE[unit["slug"]]
        items.append(record)
    return items
