// Original curriculum data. Strong verbs supply explicit six-person paradigms.
// Helpers cover only declared regular spelling patterns, never infer strong forms.
const seven=a=>[...a,a[5]];
const reg=stem=>{
 const extra=/[dt]$/.test(stem),sibilant=/[sßxz]$/.test(stem);
 return seven([stem+'e',stem+(extra?'est':sibilant?'t':'st'),stem+(extra?'et':'t'),stem+'en',stem+(extra?'et':'t'),stem+'en']);
};
const past=stem=>seven([stem+'te',stem+'test',stem+'te',stem+'ten',stem+'tet',stem+'ten']);
function weak(word,meaning,participle,options={}) {
 const stem=options.stem??word.slice(0,-2);
 const pastStem=stem+(/[dt]$/.test(stem)?'e':'');
 return [word,meaning,options.present??reg(stem),participle,options.aux??'haben',options.past??past(pastStem),options.note??''];
}
function strong(word,meaning,present,participle,preterite,aux='haben',note='') {
 return [word,meaning,seven(present),participle,aux,seven(preterite),note];
}
const a1=[
 weak('sagen','to say','gesagt'),weak('fragen','to ask','gefragt'),weak('suchen','to look for','gesucht'),
 weak('brauchen','to need','gebraucht'),weak('lieben','to love','geliebt'),
 weak('kochen','to cook','gekocht'),weak('leben','to live / be alive','gelebt'),
 strong('essen','to eat',['esse','isst','isst','essen','esst','essen'],'gegessen',['aß','aßest','aß','aßen','aßt','aßen'],'haben','Essen changes e to i with du and er/sie/es: du isst, er isst. The participle is gegessen.'),
];
const a2=[
 weak('zahlen','to pay an amount','gezahlt'),
 weak('öffnen','to open','geöffnet',{present:seven(['öffne','öffnest','öffnet','öffnen','öffnet','öffnen']),past:seven(['öffnete','öffnetest','öffnete','öffneten','öffnetet','öffneten']),note:'The stem ends in a consonant plus n; use öffnest and öffnet, with an extra e.'}),
 weak('bestellen','to order','bestellt'),weak('kosten','to cost','gekostet'),
 weak('zeigen','to show','gezeigt'),weak('hoffen','to hope','gehofft'),
 strong('schreiben','to write',['schreibe','schreibst','schreibt','schreiben','schreibt','schreiben'],'geschrieben',['schrieb','schriebst','schrieb','schrieben','schriebt','schrieben']),
 strong('sehen','to see',['sehe','siehst','sieht','sehen','seht','sehen'],'gesehen',['sah','sahst','sah','sahen','saht','sahen']),
];
const b1=[
 strong('finden','to find',['finde','findest','findet','finden','findet','finden'],'gefunden',['fand','fandest','fand','fanden','fandet','fanden']),
 strong('bleiben','to stay',['bleibe','bleibst','bleibt','bleiben','bleibt','bleiben'],'geblieben',['blieb','bliebst','blieb','blieben','bliebt','blieben'],'sein'),
 strong('bringen','to bring',['bringe','bringst','bringt','bringen','bringt','bringen'],'gebracht',['brachte','brachtest','brachte','brachten','brachtet','brachten']),
 strong('denken','to think',['denke','denkst','denkt','denken','denkt','denken'],'gedacht',['dachte','dachtest','dachte','dachten','dachtet','dachten']),
 strong('wissen','to know a fact',['weiß','weißt','weiß','wissen','wisst','wissen'],'gewusst',['wusste','wusstest','wusste','wussten','wusstet','wussten']),
 strong('werden','to become',['werde','wirst','wird','werden','werdet','werden'],'geworden',['wurde','wurdest','wurde','wurden','wurdet','wurden'],'sein','These forms use werden as a full verb meaning become. Its participle is geworden; passive constructions use worden instead.'),
 strong('anrufen','to call by phone',['rufe an','rufst an','ruft an','rufen an','ruft an','rufen an'],'angerufen',['rief an','riefst an','rief an','riefen an','rieft an','riefen an']),
 strong('anfangen','to begin',['fange an','fängst an','fängt an','fangen an','fangt an','fangen an'],'angefangen',['fing an','fingst an','fing an','fingen an','fingt an','fingen an']),
 strong('treffen','to meet / hit a target',['treffe','triffst','trifft','treffen','trefft','treffen'],'getroffen',['traf','trafst','traf','trafen','traft','trafen']),
 strong('schlafen','to sleep',['schlafe','schläfst','schläft','schlafen','schlaft','schlafen'],'geschlafen',['schlief','schliefst','schlief','schliefen','schlieft','schliefen']),
 strong('laufen','to run / walk',['laufe','läufst','läuft','laufen','lauft','laufen'],'gelaufen',['lief','liefst','lief','liefen','lieft','liefen'],'sein','These examples describe movement from one place to another and use sein in compound past forms.'),
 strong('tragen','to carry / wear',['trage','trägst','trägt','tragen','tragt','tragen'],'getragen',['trug','trugst','trug','trugen','trugt','trugen']),
 strong('verlieren','to lose',['verliere','verlierst','verliert','verlieren','verliert','verlieren'],'verloren',['verlor','verlorst','verlor','verloren','verlort','verloren']),
 strong('gewinnen','to win',['gewinne','gewinnst','gewinnt','gewinnen','gewinnt','gewinnen'],'gewonnen',['gewann','gewannst','gewann','gewannen','gewannt','gewannen']),
 strong('entscheiden','to decide an issue',['entscheide','entscheidest','entscheidet','entscheiden','entscheidet','entscheiden'],'entschieden',['entschied','entschiedest','entschied','entschieden','entschiedet','entschieden']),
 weak('erklären','to explain','erklärt'),weak('erzählen','to tell / narrate','erzählt'),weak('planen','to plan','geplant'),
 weak('reisen','to travel','gereist',{aux:'sein'}),weak('üben','to practise','geübt'),
];
const b2=[
 strong('empfehlen','to recommend',['empfehle','empfiehlst','empfiehlt','empfehlen','empfehlt','empfehlen'],'empfohlen',['empfahl','empfahlst','empfahl','empfahlen','empfahlt','empfahlen']),
 weak('erlauben','to allow','erlaubt'),
 strong('vermeiden','to avoid',['vermeide','vermeidest','vermeidet','vermeiden','vermeidet','vermeiden'],'vermieden',['vermied','vermiedest','vermied','vermieden','vermiedet','vermieden']),
 strong('vergleichen','to compare',['vergleiche','vergleichst','vergleicht','vergleichen','vergleicht','vergleichen'],'verglichen',['verglich','verglichst','verglich','verglichen','verglicht','verglichen']),
 strong('beschreiben','to describe',['beschreibe','beschreibst','beschreibt','beschreiben','beschreibt','beschreiben'],'beschrieben',['beschrieb','beschriebst','beschrieb','beschrieben','beschriebt','beschrieben']),
 weak('begründen','to give reasons for','begründet'),weak('behaupten','to claim / assert','behauptet'),weak('erwarten','to expect','erwartet'),
 weak('fordern','to demand','gefordert',{stem:'forder',present:seven(['fordere','forderst','fordert','fordern','fordert','fordern'])}),
 weak('fördern','to support / promote','gefördert',{stem:'förder',present:seven(['fördere','förderst','fördert','fördern','fördert','fördern'])}),
 weak('unterstützen','to support','unterstützt'),
 weak('entwickeln','to develop something','entwickelt',{stem:'entwickel',present:seven(['entwickle','entwickelst','entwickelt','entwickeln','entwickelt','entwickeln'])}),
 strong('anbieten','to offer',['biete an','bietest an','bietet an','bieten an','bietet an','bieten an'],'angeboten',['bot an','botest an','bot an','boten an','botet an','boten an']),
 strong('vorschlagen','to propose',['schlage vor','schlägst vor','schlägt vor','schlagen vor','schlagt vor','schlagen vor'],'vorgeschlagen',['schlug vor','schlugst vor','schlug vor','schlugen vor','schlugt vor','schlugen vor']),
 strong('teilnehmen','to participate',['nehme teil','nimmst teil','nimmt teil','nehmen teil','nehmt teil','nehmen teil'],'teilgenommen',['nahm teil','nahmst teil','nahm teil','nahmen teil','nahmt teil','nahmen teil']),
 weak('organisieren','to organize','organisiert'),weak('diskutieren','to discuss','diskutiert'),weak('analysieren','to analyse','analysiert'),
 weak('prüfen','to check / examine','geprüft'),weak('beeinflussen','to influence','beeinflusst'),
];
const c1=[
 weak('berücksichtigen','to take into account','berücksichtigt'),weak('gewährleisten','to ensure','gewährleistet'),
 weak('erläutern','to explain in detail','erläutert',{stem:'erläuter',present:seven(['erläutere','erläuterst','erläutert','erläutern','erläutert','erläutern'])}),
 weak('veranschaulichen','to illustrate','veranschaulicht'),weak('beurteilen','to assess','beurteilt'),
 weak('bewerten','to evaluate','bewertet'),weak('beabsichtigen','to intend','beabsichtigt'),weak('befürworten','to advocate','befürwortet'),
 weak('rechtfertigen','to justify','gerechtfertigt'),weak('differenzieren','to differentiate','differenziert'),
 weak('interpretieren','to interpret','interpretiert'),weak('argumentieren','to argue / reason','argumentiert'),
 weak('überprüfen','to verify','überprüft'),weak('widerlegen','to refute','widerlegt'),
 weak('darstellen','to present / depict','dargestellt',{stem:'stell',present:seven(['stelle dar','stellst dar','stellt dar','stellen dar','stellt dar','stellen dar']),past:seven(['stellte dar','stelltest dar','stellte dar','stellten dar','stelltet dar','stellten dar'])}),
 strong('einbeziehen','to include / involve',['beziehe ein','beziehst ein','bezieht ein','beziehen ein','bezieht ein','beziehen ein'],'einbezogen',['bezog ein','bezogst ein','bezog ein','bezogen ein','bezogt ein','bezogen ein']),
 strong('hervorheben','to highlight',['hebe hervor','hebst hervor','hebt hervor','heben hervor','hebt hervor','heben hervor'],'hervorgehoben',['hob hervor','hobst hervor','hob hervor','hoben hervor','hobt hervor','hoben hervor']),
 strong('nachweisen','to demonstrate / prove',['weise nach','weist nach','weist nach','weisen nach','weist nach','weisen nach'],'nachgewiesen',['wies nach','wiesest nach','wies nach','wiesen nach','wiest nach','wiesen nach']),
 weak('ermitteln','to determine / investigate','ermittelt',{stem:'ermittel',present:seven(['ermittle','ermittelst','ermittelt','ermitteln','ermittelt','ermitteln'])}),
 weak('präzisieren','to specify precisely','präzisiert'),
];
const c2=[
 strong('abwägen','to weigh alternatives',['wäge ab','wägst ab','wägt ab','wägen ab','wägt ab','wägen ab'],'abgewogen',['wog ab','wogst ab','wog ab','wogen ab','wogt ab','wogen ab']),
 strong('widersprechen','to contradict',['widerspreche','widersprichst','widerspricht','widersprechen','widersprecht','widersprechen'],'widersprochen',['widersprach','widersprachst','widersprach','widersprachen','widerspracht','widersprachen']),
 strong('unterstreichen','to emphasize',['unterstreiche','unterstreichst','unterstreicht','unterstreichen','unterstreicht','unterstreichen'],'unterstrichen',['unterstrich','unterstrichst','unterstrich','unterstrichen','unterstricht','unterstrichen']),
 strong('erschließen','to infer / open up',['erschließe','erschließt','erschließt','erschließen','erschließt','erschließen'],'erschlossen',['erschloss','erschlossest','erschloss','erschlossen','erschlosst','erschlossen']),
 strong('erwägen','to consider',['erwäge','erwägst','erwägt','erwägen','erwägt','erwägen'],'erwogen',['erwog','erwogst','erwog','erwogen','erwogt','erwogen']),
 strong('verwerfen','to reject / discard',['verwerfe','verwirfst','verwirft','verwerfen','verwerft','verwerfen'],'verworfen',['verwarf','verwarfst','verwarf','verwarfen','verwarft','verwarfen']),
 strong('unterbinden','to prevent / stop',['unterbinde','unterbindest','unterbindet','unterbinden','unterbindet','unterbinden'],'unterbunden',['unterband','unterbandest','unterband','unterbanden','unterbandet','unterbanden']),
 strong('vorwegnehmen','to anticipate',['nehme vorweg','nimmst vorweg','nimmt vorweg','nehmen vorweg','nehmt vorweg','nehmen vorweg'],'vorweggenommen',['nahm vorweg','nahmst vorweg','nahm vorweg','nahmen vorweg','nahmt vorweg','nahmen vorweg']),
 weak('implizieren','to imply','impliziert'),weak('relativieren','to qualify / put in perspective','relativiert'),
 weak('nuancieren','to nuance','nuanciert'),weak('konkretisieren','to make concrete','konkretisiert'),
 weak('problematisieren','to examine critically','problematisiert'),weak('konstatieren','to state / establish','konstatiert'),
 weak('postulieren','to postulate','postuliert'),weak('antizipieren','to anticipate','antizipiert'),
 weak('plausibilisieren','to make plausible','plausibilisiert'),weak('verifizieren','to verify','verifiziert'),
 weak('falsifizieren','to falsify / disprove','falsifiziert'),weak('operationalisieren','to operationalize','operationalisiert'),
];
function expandVerbSets(sets){
 sets.A1.push(...a1);sets.A2.push(...a2);
 Object.assign(sets,{B1:b1,B2:b2,C1:c1,C2:c2});
 const seen=new Set();
 for(const [level,verbs] of Object.entries(sets)) {
  if(verbs.length!==20)throw Error(`Expected 20 verbs for ${level}`);
  for(const [word,,present,participle,auxiliary,preterite] of verbs){
   if(seen.has(word))throw Error('Repeated verb across levels: '+word);seen.add(word);
   if(present.length!==7||!participle||!['haben','sein'].includes(auxiliary)||(level!=='A1'&&preterite?.length!==7))throw Error('Incomplete verb: '+word);
  }
 }
 return sets;
}
module.exports={expandVerbSets};
