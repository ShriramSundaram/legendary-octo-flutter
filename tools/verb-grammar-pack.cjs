// Original teaching text; explicit stems/forms avoid guessing irregular verbs.
const people=['ich','du','er / sie / es','wir','ihr','sie','Sie'];
const subjects=['ich','du','er','wir','ihr','sie','Sie'];
const haben=['habe','hast','hat','haben','habt','haben','haben'];
const sein=['bin','bist','ist','sind','seid','sind','sind'];
const hatte=['hatte','hattest','hatte','hatten','hattet','hatten','hatten'];
const war=['war','warst','war','waren','wart','waren','waren'];
const werden=['werde','wirst','wird','werden','werdet','werden','werden'];
const seven=forms=>[...forms,forms[5]];
function regular(stem){return seven([stem+'e',stem+'st',stem+'t',stem+'en',stem+'t',stem+'en']);}
const sets={
 A1:[
  ['verstehen','to understand',regular('versteh'),'verstanden','haben'],
  ['lernen','to learn',regular('lern'),'gelernt','haben'],
  ['machen','to do / make',regular('mach'),'gemacht','haben'],
  ['wohnen','to live / reside',regular('wohn'),'gewohnt','haben'],
  ['spielen','to play',regular('spiel'),'gespielt','haben'],
  ['kaufen','to buy',regular('kauf'),'gekauft','haben'],
  ['hören','to hear / listen',regular('hör'),'gehört','haben'],
  ['trinken','to drink',regular('trink'),'getrunken','haben'],
  ['gehen','to go',regular('geh'),'gegangen','sein'],
  ['kommen','to come',regular('komm'),'gekommen','sein'],
  ['haben','to have',haben,'gehabt','haben'],
  ['sein','to be',sein,'gewesen','sein'],
 ],
 A2:[
  ['arbeiten','to work',seven(['arbeite','arbeitest','arbeitet','arbeiten','arbeitet','arbeiten']),'gearbeitet','haben',seven(['arbeitete','arbeitetest','arbeitete','arbeiteten','arbeitetet','arbeiteten'])],
  ['warten','to wait',seven(['warte','wartest','wartet','warten','wartet','warten']),'gewartet','haben',seven(['wartete','wartetest','wartete','warteten','wartetet','warteten'])],
  ['antworten','to answer',seven(['antworte','antwortest','antwortet','antworten','antwortet','antworten']),'geantwortet','haben',seven(['antwortete','antwortetest','antwortete','antworteten','antwortetet','antworteten'])],
  ['bezahlen','to pay',regular('bezahl'),'bezahlt','haben',seven(['bezahlte','bezahltest','bezahlte','bezahlten','bezahltet','bezahlten'])],
  ['besuchen','to visit',regular('besuch'),'besucht','haben',seven(['besuchte','besuchtest','besuchte','besuchten','besuchtet','besuchten'])],
  ['aufstehen','to get up',seven(['stehe auf','stehst auf','steht auf','stehen auf','steht auf','stehen auf']),'aufgestanden','sein',seven(['stand auf','standest auf','stand auf','standen auf','standet auf','standen auf'])],
  ['nehmen','to take',seven(['nehme','nimmst','nimmt','nehmen','nehmt','nehmen']),'genommen','haben',seven(['nahm','nahmst','nahm','nahmen','nahmt','nahmen'])],
  ['fahren','to travel / drive',seven(['fahre','fährst','fährt','fahren','fahrt','fahren']),'gefahren','sein',seven(['fuhr','fuhrst','fuhr','fuhren','fuhrt','fuhren'])],
  ['geben','to give',seven(['gebe','gibst','gibt','geben','gebt','geben']),'gegeben','haben',seven(['gab','gabst','gab','gaben','gabt','gaben'])],
  ['helfen','to help',seven(['helfe','hilfst','hilft','helfen','helft','helfen']),'geholfen','haben',seven(['half','halfst','half','halfen','halft','halfen'])],
  ['lesen','to read',seven(['lese','liest','liest','lesen','lest','lesen']),'gelesen','haben',seven(['las','lasest','las','lasen','last','lasen'])],
  ['sprechen','to speak',seven(['spreche','sprichst','spricht','sprechen','sprecht','sprechen']),'gesprochen','haben',seven(['sprach','sprachst','sprach','sprachen','spracht','sprachen'])],
 ]};
require('./verb-grammar-expansion.cjs').expandVerbSets(sets);
const tenses={
 present:{label:'Präsens · Present',rule:'The finite verb changes with the subject. Regular present endings are ich -e, du -st, er/sie/es -t, wir -en, ihr -t and sie/Sie -en. Compare ich, du and wir; learn irregular forms as a group. Präsens can also describe the future when a time expression makes it clear.',extension:false},
 perfect:{label:'Perfekt · Past',rule:'Use a present form of haben or sein plus the past participle. In a full statement, the participle usually goes at the end. Practise the auxiliary and participle together.',extension:false},
 future:{label:'Futur I · Future',rule:'Use a present form of werden plus the infinitive at the end. Everyday German also uses Präsens with a future time expression. This is an optional early introduction, not a claim of required core coverage at this starter level.',extension:true},
 preterite:{label:'Präteritum · Simple past',rule:'Präteritum uses one finite past-tense verb. It is common in written narratives; sein, haben and modal verbs are also common in spoken Präteritum. Other verbs often use Perfekt in everyday conversation.',extension:false},
 pluperfect:{label:'Plusquamperfekt · Earlier past',rule:'Use hatte or war plus the past participle for an event before another past event. For example: Ich hatte bezahlt, bevor ich ging. This is an optional stretch topic beyond the core A2 starter progression.',extension:true}
};
tenses.conditional={label:'Konjunktiv II · würde',rule:'This mood presents an imagined situation, possibility or polite proposal; it is not a separate past tense. Practise würde/würdest/würde/würden/würdet/würden plus the infinitive. Some verbs also have common synthetic forms; this lesson targets the würde construction.',extension:false};
tenses.reported={label:'Konjunktiv I · Reported speech',rule:'Konjunktiv I is a mood used especially to attribute statements in formal reported speech. Build its forms from the present stem with -e, -est, -e, -en, -et and -en. Some forms match the indicative; speakers and writers may switch to Konjunktiv II or würde to clarify attribution.',extension:false};
tenses.futurePerfect={label:'Futur II · Completed future',rule:'Use a present form of werden + past participle + haben or sein. It can describe completion by a future reference time, or an assumption about a past event. Keep the participle and final auxiliary together at the end of the clause.',extension:false};
const levelForms={A1:['present','perfect','future'],A2:['present','perfect','preterite','future','pluperfect'],B1:['present','perfect','preterite','future','pluperfect'],B2:['present','perfect','preterite','future','pluperfect','conditional'],C1:['present','perfect','preterite','future','pluperfect','conditional','reported'],C2:['present','perfect','preterite','future','pluperfect','conditional','reported','futurePerfect']};
const would=['würde','würdest','würde','würden','würdet','würden','würden'];
function reportedForms(infinitive,present){
 const particle=present[0].includes(' ')?present[0].split(' ').slice(1).join(' '):'';
 const base=particle?infinitive.slice(particle.length):infinitive;
 const stem=base.endsWith('en')?base.slice(0,-2):base.slice(0,-1);
 return [stem+'e',stem+'est',stem+'e',base,stem+'et',base,base].map(f=>f+(particle?' '+particle:''));
}
function formHint(tense,infinitive,participle,auxiliary,note){
 if(tense==='present')return note;
 if(tense==='preterite')return 'This is the finite Präteritum form.';
 if(tense==='future')return 'The werden form agrees with the subject; the infinitive stays '+infinitive+'.';
 if(tense==='conditional')return 'The würde form agrees with the subject; the infinitive stays '+infinitive+'. This is the targeted hypothetical construction.';
 if(tense==='reported')return 'This is the Konjunktiv I form for attributing a statement. When it matches the indicative, a replacement form may make the attribution clearer.';
 if(tense==='futurePerfect')return 'Conjugate werden for the subject, then use '+participle+' '+auxiliary+' at the end of the target clause.';
 return 'The auxiliary agrees with the subject; the participle stays '+participle+'.';
}
function buildVerbLessons(){
 const lessons=[];
 for(const [level,verbs] of Object.entries(sets))for(const verb of verbs){
  const [infinitive,meaning,present,participle,auxiliary,preterite,customNote]=verb;
  for(const tense of levelForms[level]){
   const info={...tenses[tense],extension:(tense==='future'&&['A1','A2'].includes(level))||(tense==='pluperfect'&&level==='A2')};
   const forms=tense==='present'?present:tense==='preterite'?preterite:
    tense==='future'?werden.map(a=>`${a} ${infinitive}`):
    tense==='conditional'?would.map(a=>`${a} ${infinitive}`):
    tense==='reported'?reportedForms(infinitive,present):
    tense==='futurePerfect'?werden.map(a=>`${a} ${participle} ${auxiliary}`):
    (tense==='perfect'?(auxiliary==='sein'?sein:haben):(auxiliary==='sein'?war:hatte)).map(a=>`${a} ${participle}`);
   if(forms.length!==7||new Set(forms).has(undefined))throw Error('Missing form: '+infinitive);
   const id=`grammar_${level.toLowerCase()}_${infinitive.replace('ö','oe')}_${tense}`;
   const note=customNote || (present[0].includes(' ')?'This verb is separable. In a main clause, its finite part comes before the separated particle. Compare the joined infinitive with the split personal forms.':null) || (infinitive.endsWith('ieren')?'Verbs ending in -ieren do not add ge- in the past participle.':null) || (infinitive==='aufstehen'?'Aufstehen is separable: the finite part comes first and auf closes a simple statement. In the participle, ge sits inside the prefix: aufgestanden.':
    infinitive==='verstehen'?'Verstehen has no present-tense vowel change. Its irregular participle is verstanden; the inseparable prefix ver- does not add ge-.':
    infinitive==='fahren'?'These travel examples mean moving from one place to another, so the past auxiliary is sein. Transitive fahren, such as driving a particular vehicle, can use haben.':
    ['nehmen','geben','helfen','lesen','sprechen'].includes(infinitive)?'Notice the stem change in du and er/sie/es in the present. Wir, sie and formal Sie keep the infinitive-like form.':
    ['arbeiten','warten','antworten'].includes(infinitive)?'An extra e makes the du, er/sie/es and ihr present forms easier to pronounce: -est and -et.':
    ['bezahlen','besuchen'].includes(infinitive)?'The inseparable prefix be- does not add ge- in the past participle.':
    ['sein','haben'].includes(infinitive)?'This is an essential irregular verb. Learn its forms together rather than adding regular endings.':'Compare the ending of each form with its subject, and learn the past participle as part of the verb.');
   const rule=tense==='future'&&!info.extension?'Use a present form of werden plus the infinitive at the end. Präsens with a future time expression is also common.':tense==='pluperfect'&&!info.extension?'Use hatte or war plus the past participle for an event before another past event. Compare the earlier completed action with the later past reference point.':info.rule;
   const guidance=rule+' '+note;
   lessons.push({id,version:1,area:'grammar',level,title:`${infinitive} · ${info.label}`,objective:`Learn ${infinitive} (${meaning}) with every personal form, then practise typing the forms.`,
    status:'preview',rule:guidance,conjugation:{infinitive,meaning,tense,label:info.label,extension:info.extension,forms:people.map((person,i)=>({person,form:forms[i]}))},
    examples:[{de:`ich ${forms[0]}`,en:`${infinitive} with ich (I)`},{de:`wir ${forms[3]}`,en:`${infinitive} with wir (we)`}],
    questions:people.map((person,i)=>({id:`${id}_${i+1}`,prompt:`${subjects[i]} ___`,hint:`${info.label}: enter the complete verb form for ${person}.`,
     choices:[forms[i]],correctOption:0,
     explanation:`${person} → ${forms[i]}. ${formHint(tense,infinitive,participle,auxiliary,note)} Formal Sie uses the same verb form as plural sie, but keeps a capital S.`}))});
  }
 }
 return lessons;
}
module.exports={buildVerbLessons,sets,tenses,levelForms};
