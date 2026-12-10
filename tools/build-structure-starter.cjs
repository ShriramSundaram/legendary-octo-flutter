// Original starter exercises for editorial/owner review. No external text,
// images or audio are copied. Publication is explicit, never inferred here.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const root=path.resolve(__dirname,'..'),lessons=[];
function grammar(level,title,objective,rule,examples,rows){
 const id=`grammar_${level.toLowerCase()}_starter`;
 lessons.push({id,version:1,area:'grammar',level,title,objective,rule,status:'preview',examples:examples.map(([de,en])=>({de,en})),
  questions:rows.map(([prompt,answer,wrong1,wrong2,explanation],i)=>{
   const choices=[answer,wrong1,wrong2];for(let r=0;r<i%3;r++)choices.push(choices.shift());
   return {id:`${id}_${i+1}`,prompt,hint:objective,choices,correctOption:choices.indexOf(answer),explanation};
  })});
}
function sentences(level,title,objective,rule,examples,rows){
 const id=`sentences_${level.toLowerCase()}_starter`;
 lessons.push({id,version:1,area:'sentences',level,title,objective,rule,status:'preview',examples:examples.map(([de,en])=>({de,en})),
  questions:rows.map(([english,sentence,start,explanation,alternatives=[]],i)=>({id:`${id}_${i+1}`,prompt:english,
   hint:`Build the target sentence. Start with: ${start}`,tokens:sentence.split(' '),solutions:[sentence,...alternatives],explanation}))});
}
grammar('A1','Present tense: who does what?','Understand how present-tense verbs agree with their subjects.',
 'In these present-tense statements the finite verb follows the subject. Regular endings include ich -e, du -st, er/sie -t and wir -en. Sein and haben have irregular forms. A yes/no question begins with the finite verb.',
 [['Ich lerne Deutsch.','I am learning German.'],['Wir haben Zeit.','We have time.']], [
 ['Ich ___ Wasser.','trinke','trinkst','trinkt','Ich takes trinke: the regular ich ending is -e.'],
 ['Du ___ Deutsch.','lernst','lernen','lernt','Du takes lernst: the regular du ending is -st.'],
 ['Wir ___ in Berlin.','wohnen','wohnt','wohne','With wir, use wohnen, the -en form.'],
 ['Er ___ heute Zeit.','hat','haben','hast','Haben is irregular: er hat.'],
 ['Ich ___ müde.','bin','bist','sind','The ich form of sein is bin.'],
 ['___ ihr aus Deutschland?','Kommt','Kommen','Kommst','A yes/no question starts with the verb. Ihr takes kommt.'],
 ]);
sentences('A1','Build your first sentences','Put the verb in the right place in statements and questions.',
 'In a simple statement the finite verb occupies the second constituent position. The first constituent can be a subject or a time expression. A question word such as wann comes before the finite verb.',
 [['Heute lerne ich Deutsch.','Today I am learning German.'],['Wo wohnt ihr?','Where do you live?']], [
 ['I drink water.','Ich trinke Wasser.','Ich','Ich is followed by the finite verb trinke.'],
 ['You are learning German.','Du lernst Deutsch.','Du','The verb lernst agrees with du.'],
 ['We live in Berlin.','Wir wohnen in Berlin.','Wir','Wir is the subject; wohnen follows it.'],
 ['The train arrives today.','Der Zug kommt heute.','Der Zug','Der Zug is one subject phrase. The verb kommt follows that phrase.'],
 ['Today he works from home.','Heute arbeitet er zu Hause.','Heute','After the fronted time expression Heute, the verb arbeitet comes before er.'],
 ['When does the course begin?','Wann beginnt der Kurs?','Wann','A question word is followed by the finite verb, then the subject.'],
 ]);
grammar('A2','Talking about the past','Learn how auxiliaries and participles form the Perfekt.',
 'The Perfekt combines a present-tense auxiliary with a past participle. Many verbs use haben; the movement verbs in this lesson use sein. In the target statements, the participle closes the verb bracket.',
 [['Ich habe gekocht.','I cooked.'],['Sie ist nach Hause gegangen.','She went home.']], [
 ['Ich ___ gestern gekocht.','habe','bin','ist','Kochen uses haben here; with ich, choose habe.'],
 ['Sie ___ nach Hause gegangen.','ist','hat','haben','Gehen in this change-of-location example uses sein: sie ist gegangen.'],
 ['Wir haben den Film ___.','gesehen','geseht','sehen','The past participle of sehen is gesehen.'],
 ['Er hat die Tür ___.','geöffnet','geöffnen','öffnen','Geöffnet is the past participle of öffnen.'],
 ['Gestern bin ich früh ___.','aufgestanden','geaufstanden','aufstehen','In aufgestanden, ge appears after the separable prefix auf.'],
 ['Habt ihr die Aufgabe ___?','verstanden','geverstanden','verstehen','Verstanden is the participle of verstehen; the inseparable prefix ver- does not take ge-.'],
 ]);
sentences('A2','Build a past-tense message','Form the target Perfekt sentence with its participle at the end.',
 'Keep the finite auxiliary in second position in these statements and place the past participle at the end. In the yes/no question, the auxiliary comes first.',
 [['Heute habe ich viel gelernt.','Today I learned a lot.'],['Seid ihr angekommen?','Have you arrived?']], [
 ['I cooked yesterday.','Ich habe gestern gekocht.','Ich','Habe is the finite auxiliary; gekocht ends the target sentence.'],
 ['She travelled home.','Sie ist nach Hause gefahren.','Sie','The movement example uses ist; gefahren is the participle.'],
 ['We watched the film.','Wir haben den Film gesehen.','Wir','Haben and gesehen form the verb bracket around den Film.'],
 ['He opened the door.','Er hat die Tür geöffnet.','Er','Hat follows er; geöffnet completes the Perfekt.'],
 ['Yesterday I got up early.','Gestern bin ich früh aufgestanden.','Gestern','After Gestern, place bin before ich; aufgestanden remains at the end.'],
 ['Did you understand the task?','Habt ihr die Aufgabe verstanden?','Habt','The yes/no question begins with Habt and ends with verstanden.'],
 ]);
grammar('B1','Connect your ideas','Learn standard written clause order with connectors.',
 'For these standard written examples, weil, dass, obwohl, wenn and ob introduce clauses with the finite verb at the end. If a subordinate clause comes first, the following main clause begins with its finite verb.',
 [['Ich komme, wenn ich Zeit habe.','I will come if I have time.'],['Wenn ich Zeit habe, komme ich.','If I have time, I will come.']], [
 ['Choose the standard written continuation: Ich bleibe zu Hause, ___.','weil ich krank bin','weil bin ich krank','weil ich bin krank','In this written weil clause, bin closes the clause.'],
 ['Choose the standard written continuation: Sie sagt, ___.','dass der Kurs morgen beginnt','dass beginnt morgen der Kurs','dass der Kurs beginnt morgen','The finite verb beginnt belongs at the end of this dass clause.'],
 ['Choose the standard written opening: ___, gehen wir spazieren.','Obwohl es regnet','Obwohl regnet es','Obwohl es regnen','Obwohl introduces the subordinate clause; its finite verb is regnet.'],
 ['Wenn ich Zeit habe, ___.','rufe ich dich an','ich rufe dich an','ich dich anrufe','The fronted wenn clause fills the first main-clause position; rufe comes next.'],
 ['Choose the relative clause: Das ist die Frau, ___.','die neben uns wohnt','die wohnt neben uns','neben uns die wohnt','In the relative clause, wohnt comes at the end.'],
 ['Choose the indirect question: Ich weiß nicht, ___.','ob der Laden offen ist','ob ist der Laden offen','ob der Laden ist offen','The ob clause is an indirect yes/no question with ist at the end.'],
 ]);
sentences('B1','Join two ideas naturally','Build the target sentence with a subordinate or relative clause.',
 'Use a comma between the clauses. Keep the finite verb at the end of the subordinate clause. A fronted subordinate clause is followed immediately by the main clause finite verb.',
 [['Obwohl ich müde bin, lerne ich.','Although I am tired, I study.'],['Das ist die Frau, die hier arbeitet.','That is the woman who works here.']], [
 ['I am staying home because I am ill.','Ich bleibe zu Hause, weil ich krank bin.','Ich','The weil clause ends with bin.'],
 ['Although it is raining, we are going for a walk.','Obwohl es regnet, gehen wir spazieren.','Obwohl','After the fronted clause, place gehen before wir.'],
 ['She says that the course starts tomorrow.','Sie sagt, dass der Kurs morgen beginnt.','Sie sagt,','Beginnt ends the dass clause.',['Sie sagt, dass morgen der Kurs beginnt.']],
 ['If I have time, I will call you.','Wenn ich Zeit habe, rufe ich dich an.','Wenn','The main clause begins with rufe; the separable prefix an closes it.'],
 ['That is the man who lives next to us.','Das ist der Mann, der neben uns wohnt.','Das ist','The relative clause follows Mann and ends with wohnt.'],
 ['I do not know whether the shop is open.','Ich weiß nicht, ob der Laden offen ist.','Ich weiß nicht,','The indirect question has verb-final order: offen ist.'],
 ]);
grammar('B2','Focus on the action','Explore the process passive in different tenses and modal constructions.',
 'The process passive uses werden plus a past participle. Its past auxiliary is wurde/wurden. The passive Perfekt uses ist/sind + participle + worden. With a modal verb, the passive infinitive ends in werden.',
 [['Der Brief wird verschickt.','The letter is being sent.'],['Der Brief ist verschickt worden.','The letter has been sent.']], [
 ['Present process passive: Die Tür ___ jeden Abend geschlossen.','wird','wurde','ist','For the present process passive with singular Tür, use wird.'],
 ['Past process passive: Die Briefe ___ gestern verschickt.','wurden','werden','wird','Use the plural past form wurden with Briefe.'],
 ['Passive Perfekt: Der Text ist bereits übersetzt ___.','worden','geworden','werden','The passive Perfekt ends with worden, not geworden.'],
 ['Der Antrag muss heute eingereicht ___.','werden','worden','wurde','After muss, the passive infinitive is eingereicht werden.'],
 ['Present process passive: Das Fenster ___ jetzt geöffnet.','wird','wurde','werden','The present finite form for das Fenster is wird.'],
 ['Die Regeln sollen klar erklärt ___.','werden','worden','wird','Sollen combines with the passive infinitive erklärt werden.'],
 ]);
sentences('B2','Write a passive update','Build a passive sentence while keeping the verb bracket intact.',
 'Put the finite auxiliary or modal in the finite-verb position. Keep the participle and any passive infinitive at the end of these target sentences.',
 [['Die Aufgabe muss geprüft werden.','The task must be checked.'],['Der Bericht wurde verschickt.','The report was sent.']], [
 ['The report is being published today.','Der Bericht wird heute veröffentlicht.','Der Bericht','Wird and veröffentlicht form the present passive.'],
 ['The documents have already been checked (past process passive).','Die Unterlagen wurden bereits geprüft.','Die Unterlagen','Wurden is plural and marks the past process passive.'],
 ['The house has been renovated.','Das Haus ist renoviert worden.','Das Haus','The passive Perfekt ends with renoviert worden.'],
 ['The application must be submitted today.','Der Antrag muss heute eingereicht werden.','Der Antrag','The modal muss is followed later by eingereicht werden.'],
 ['After the meeting, the minutes were sent.','Nach der Sitzung wurde das Protokoll verschickt.','Nach der Sitzung','The fronted phrase is followed by wurde, then the subject.'],
 ['The results are to be announced tomorrow.','Die Ergebnisse sollen morgen bekannt gegeben werden.','Die Ergebnisse','The modal passive ends with bekannt gegeben werden.'],
 ]);
grammar('C1','Report what someone said','Understand Konjunktiv I in formal reported speech.',
 'Formal reported speech often uses Konjunktiv I to attribute a statement to someone else. This lesson targets distinct forms such as sei, habe, gebe and müsse; it does not treat indicative everyday speech as universally incorrect.',
 [['Sie sagt, sie sei bereit.','She says she is ready.'],['Er erklärt, er habe keine Zeit.','He explains that he has no time.']], [
 ['Konjunktiv I: Sie sagt, sie ___ heute keine Zeit.','habe','hatte','haben','The targeted Konjunktiv I form for sie is habe.'],
 ['Konjunktiv I: Der Zeuge berichtet, er ___ alles gesehen.','habe','hätte','hat','Use habe gesehen for the targeted reported past event.'],
 ['Konjunktiv I: Die Sprecherin erklärt, der Vertrag ___ gültig.','sei','ist','wäre','Sei is the distinct Konjunktiv I form of sein here.'],
 ['Konjunktiv I: Der Leiter betont, jeder ___ die Regeln beachten.','müsse','muss','müsste','Müsse is Konjunktiv I; müsste would be Konjunktiv II.'],
 ['Konjunktiv I: Im Bericht steht, die Firma ___ einen neuen Standort.','eröffne','eröffnen','eröffnet','The targeted third-person singular Konjunktiv I form is eröffne.'],
 ['Konjunktiv I: Der Arzt sagt, es ___ keinen Grund zur Sorge.','gebe','gibt','gäbe','Gebe is Konjunktiv I; gäbe is Konjunktiv II.'],
 ]);
sentences('C1','Make formal sentences flow','Use infinitive constructions to express purpose and formal intentions.',
 'Um ... zu introduces a purpose when the understood subject fits the main clause. Ohne ... zu and anstatt ... zu describe an omitted or alternative action. Other expressions can introduce a zu-infinitive clause. Follow the specified target wording.',
 [['Um Zeit zu sparen, planen wir voraus.','We plan ahead to save time.'],['Sie bat darum, informiert zu werden.','She asked to be informed.']], [
 ['To save time, we group the tasks.','Um Zeit zu sparen, bündeln wir die Aufgaben.','Um Zeit','The purpose clause ends with zu sparen; bündeln begins the following main clause.'],
 ['Without giving further details, he left the room.','Ohne weitere Angaben zu machen, verließ er den Raum.','Ohne weitere','The infinitive clause closes with zu machen; verließ follows its comma.'],
 ['Instead of discussing at length, we checked the facts.','Anstatt lange zu diskutieren, prüften wir die Fakten.','Anstatt lange','Anstatt introduces the alternative action, followed by zu diskutieren.'],
 ['It is sensible to check the results carefully.','Es ist sinnvoll, die Ergebnisse sorgfältig zu prüfen.','Es ist','The infinitive clause ends in zu prüfen.',['Es ist sinnvoll, sorgfältig die Ergebnisse zu prüfen.']],
 ['We decided to postpone the appointment.','Wir haben beschlossen, den Termin zu verschieben.','Wir haben','Beschlossen introduces the infinitive clause den Termin zu verschieben.'],
 ['She asked to be informed in good time.','Sie bat darum, rechtzeitig informiert zu werden.','Sie','The passive infinitive is informiert zu werden.'],
 ]);
grammar('C2','Link a precise argument','Explore connectors for precise written arguments.',
 'Precise written arguments can combine paired connectors and concessive or conditional clauses. Je pairs with desto; weder can pair with noch; zwar can introduce a contrast; sofern expresses a condition. The examples practise selected structures rather than assessing an entire CEFR level.',
 [['Je genauer wir prüfen, desto besser wird das Ergebnis.','The more carefully we check, the better the result becomes.'],['Wenngleich es spät ist, arbeiten wir weiter.','Although it is late, we continue working.']], [
 ['Je genauer die Planung ist, ___ geringer ist das Risiko.','desto','obwohl','damit','The comparative pattern pairs je with desto.'],
 ['___ war der Antrag vollständig, noch wurde er fristgerecht eingereicht.','Weder','Obwohl','Sobald','Weder ... noch links the two negative statements.'],
 ['Die Ergebnisse sind ___ vorläufig, aber bereits aufschlussreich.','zwar','weil','anstatt','Zwar introduces the concession that is contrasted by aber.'],
 ['___ intensiver Prüfung blieben einzelne Fragen offen.','Trotz','Obwohl','Obgleich','Trotz introduces the nominal phrase intensiver Prüfung; the alternatives would need a clause.'],
 ['Die Maßnahme soll umgesetzt werden, ___ die Finanzierung gesichert ist.','sofern','denn','ungeachtet','Sofern introduces the condition with its finite verb ist at the end.'],
 ['___ die Daten lückenhaft sind, lässt sich ein Trend erkennen.','Wenngleich','Infolge','Ungeachtet','Wenngleich introduces a concessive clause; sind closes that clause.'],
 ]);
sentences('C2','Shape a nuanced argument','Build the target formal statement using paired and concessive connectors.',
 'Keep paired connectors together in their intended roles and preserve the clause boundaries. A fronted subordinate clause or prepositional phrase is followed by the main clause finite verb. These are focused writing exercises, not a proficiency certificate.',
 [['Zwar ist die Aufgabe schwierig, doch sie ist lösbar.','The task is difficult, but it can be solved.'],['Trotz der Einwände wurde weitergearbeitet.','Work continued despite the objections.']], [
 ['The more carefully we check, the more reliable the results are.','Je sorgfältiger wir prüfen, desto zuverlässiger sind die Ergebnisse.','Je sorgfältiger','Je introduces the subordinate comparative clause; the desto phrase is followed by sind.'],
 ['Not only the costs but also the risks were underestimated.','Nicht nur die Kosten, sondern auch die Risiken wurden unterschätzt.','Nicht nur','Nicht nur ... sondern auch joins the two plural subject phrases.'],
 ['Admittedly, data are still missing, but the tendency is clear.','Zwar fehlen noch Daten, doch die Tendenz ist eindeutig.','Zwar fehlen','Zwar introduces a concession; doch links the contrasting main clause.'],
 ['Although the effort is considerable, the benefit outweighs it.','Wenngleich der Aufwand hoch ist, überwiegt der Nutzen.','Wenngleich','The concessive clause ends in ist; überwiegt starts the main clause.'],
 ['The decision stands provided no new evidence emerges.','Die Entscheidung bleibt bestehen, sofern keine neuen Belege vorliegen.','Die Entscheidung','Sofern introduces the condition; vorliegen is the finite verb at its end.'],
 ['Despite the concerns expressed initially, the proposal was accepted.','Trotz der zunächst geäußerten Bedenken wurde der Vorschlag angenommen.','Trotz der','The fronted trotz phrase is followed by wurde; angenommen closes the passive.'],
 ]);
lessons.splice(0,lessons.length,...require('./verb-grammar-pack.cjs').buildVerbLessons(),...lessons.filter(l=>!(l.area==='grammar'&&['A1','A2'].includes(l.level))));
const data={schemaVersion:1,provenance:{source:'Original project exercises',externalTextCopied:false,editorialApproval:'pending',cefrCertification:false},lessons};
const reviewedDigest=crypto.createHash('sha256').update(JSON.stringify(data,null,2)+'\n').digest('hex');
const approvalPath=path.join(root,'tools/learning-activities-approval.json');
const approval=fs.existsSync(approvalPath)?JSON.parse(fs.readFileSync(approvalPath,'utf8')):null;
if(approval?.schemaVersion===1 && approval.reviewedCatalogSha256===reviewedDigest){
 for(const lesson of lessons)lesson.status='published';
 data.provenance.editorialApproval='owner-approved';
 data.provenance.approvedOn=approval.approvedOn;
 data.provenance.reviewedCatalogSha256=reviewedDigest;
}
// Preserve the approved starter and verb curriculum. Only expanded sections
// lose their prior publication status; their own review covers the new content.
const expanded=require('./pattern-practice-expansion.cjs').expandPatternLessons(lessons);
for(const lesson of expanded)lesson.status='preview';
data.provenance.editorialApproval=approval?.reviewedCatalogSha256===reviewedDigest?'owner-approved-base-expansion-pending':'pending';
const expansionDigest=crypto.createHash('sha256').update(JSON.stringify(expanded)).digest('hex');
const expansionReviewPath=path.join(root,'tools/pattern-practice-review.json');
const expansionReview=fs.existsSync(expansionReviewPath)?JSON.parse(fs.readFileSync(expansionReviewPath,'utf8')):null;
if(approval?.reviewedCatalogSha256===reviewedDigest && expansionReview?.expandedLessonsSha256===expansionDigest){
 for(const lesson of expanded)lesson.status='published';
 data.provenance.editorialApproval='project-reviewed-expansion';
 data.provenance.expansionReview={reviewer:expansionReview.reviewer,reviewedAt:expansionReview.reviewedAt,digest:expansionDigest};
}
const target=path.join(root,'assets/learning_activities_v1.json');fs.writeFileSync(target,JSON.stringify(data,null,2)+'\n');
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const html=`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Grammar and sentence formation content review</title><style>body{font:17px system-ui;max-width:960px;margin:32px auto;padding:16px;background:#faf8ff;color:#29213d}article{background:white;border:1px solid #ddd0ef;border-radius:20px;padding:24px;margin:24px 0}li{margin:16px 0}.answer{color:#236445}small{color:#655776}</style><h1>Grammar and sentence formation content review</h1><p>Grammar is the learning section: rules and guided fill-in practice without a score. Sentence formation is the separate word-chip test with corrections and results. All six levels now have 20 distinct verbs each: 120 verbs with conjugation tables and guided typing practice. B2 adds the würde mood, C1 reported-speech forms, and C2 future-perfect forms. Existing grammar patterns and separate sentence tests remain available. ${data.provenance.editorialApproval==='owner-approved'?`Owner-approved for release on ${esc(data.provenance.approvedOn)}.`:data.provenance.editorialApproval==='project-reviewed-expansion'?'New 25-step sections: AI-assisted project editorial review. Existing verb curriculum retains its prior owner approval.':'Preview content; owner/editorial approval pending.'} Level grouping is not a claim of full CEFR coverage or certification.</p>${lessons.map(l=>`<article><small>${l.level} · ${l.area==='grammar'?'Grammar — Learn':'Sentence formation — Test'} · ${l.id}</small><h2>${esc(l.title)}</h2><p>${esc(l.objective)}</p><p>${esc(l.rule)}</p>${l.conjugation?`<h3>${esc(l.conjugation.infinitive)} — ${esc(l.conjugation.meaning)}</h3><p>${esc(l.conjugation.label)}${l.conjugation.extension?' · Optional extension':''}</p><table>${l.conjugation.forms.map(f=>`<tr><td>${esc(f.person)}</td><td><b>${esc(f.form)}</b></td></tr>`).join('')}</table>`:''}${l.examples.map(e=>`<p><b>${esc(e.de)}</b> — ${esc(e.en)}</p>`).join('')}<ol>${l.questions.map(q=>`<li>${esc(l.area==='grammar'?q.prompt.replace(/^.*?:\s*/,'').replaceAll('___',q.choices[q.correctOption]):q.prompt)}<br><small>${esc(q.hint)}</small><p class="answer"><b>Target:</b> ${esc(q.choices?q.choices[q.correctOption]:q.solutions.join(' / '))}</p><p>${esc(q.explanation)}</p></li>`).join('')}</ol></article>`).join('')}</html>`;
fs.mkdirSync(path.join(root,'.local-tools'),{recursive:true});fs.writeFileSync(path.join(root,'.local-tools/grammar-sentence-review.html'),html);
console.log(JSON.stringify({lessons:lessons.length,tasks:lessons.reduce((n,l)=>n+l.questions.length,0),bytes:fs.statSync(target).size,sha256:crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex'),editorialApproval:data.provenance.editorialApproval,expansionDigest}));
