import 'learning_activities.dart';

// One explicit English sense for each bundled verb. Irregular forms and
// multiword phrases are authored here, not guessed from German spelling.
// Values: base | third-person present | simple past | past participle.
const _forms = <String, String>{
  'verstehen': 'understand|understands|understood|understood',
  'lernen': 'learn|learns|learned|learned',
  'machen': 'do|does|did|done',
  'wohnen': 'live|lives|lived|lived',
  'spielen': 'play|plays|played|played',
  'kaufen': 'buy|buys|bought|bought',
  'hören': 'hear|hears|heard|heard',
  'trinken': 'drink|drinks|drank|drunk',
  'gehen': 'go|goes|went|gone',
  'kommen': 'come|comes|came|come',
  'haben': 'have|has|had|had',
  'sein': 'be|is|was|been',
  'sagen': 'say|says|said|said',
  'fragen': 'ask|asks|asked|asked',
  'suchen': 'look for|looks for|looked for|looked for',
  'brauchen': 'need|needs|needed|needed',
  'lieben': 'love|loves|loved|loved',
  'kochen': 'cook|cooks|cooked|cooked',
  'leben': 'live|lives|lived|lived',
  'essen': 'eat|eats|ate|eaten',
  'arbeiten': 'work|works|worked|worked',
  'warten': 'wait|waits|waited|waited',
  'antworten': 'answer|answers|answered|answered',
  'bezahlen': 'pay|pays|paid|paid',
  'besuchen': 'visit|visits|visited|visited',
  'aufstehen': 'get up|gets up|got up|got up',
  'nehmen': 'take|takes|took|taken',
  'fahren': 'travel|travels|travelled|travelled',
  'geben': 'give|gives|gave|given',
  'helfen': 'help|helps|helped|helped',
  'lesen': 'read|reads|read|read',
  'sprechen': 'speak|speaks|spoke|spoken',
  'zahlen': 'pay an amount|pays an amount|paid an amount|paid an amount',
  'öffnen': 'open|opens|opened|opened',
  'bestellen': 'order|orders|ordered|ordered',
  'kosten': 'cost|costs|cost|cost',
  'zeigen': 'show|shows|showed|shown',
  'hoffen': 'hope|hopes|hoped|hoped',
  'schreiben': 'write|writes|wrote|written',
  'sehen': 'see|sees|saw|seen',
  'finden': 'find|finds|found|found',
  'bleiben': 'stay|stays|stayed|stayed',
  'bringen': 'bring|brings|brought|brought',
  'denken': 'think|thinks|thought|thought',
  'wissen': 'know a fact|knows a fact|knew a fact|known a fact',
  'werden': 'become|becomes|became|become',
  'anrufen': 'call by phone|calls by phone|called by phone|called by phone',
  'anfangen': 'begin|begins|began|begun',
  'treffen': 'meet|meets|met|met',
  'schlafen': 'sleep|sleeps|slept|slept',
  'laufen': 'run|runs|ran|run',
  'tragen': 'carry|carries|carried|carried',
  'verlieren': 'lose|loses|lost|lost',
  'gewinnen': 'win|wins|won|won',
  'entscheiden':
      'decide an issue|decides an issue|decided an issue|decided an issue',
  'erklären': 'explain|explains|explained|explained',
  'erzählen': 'tell|tells|told|told',
  'planen': 'plan|plans|planned|planned',
  'reisen': 'travel|travels|travelled|travelled',
  'üben': 'practise|practises|practised|practised',
  'empfehlen': 'recommend|recommends|recommended|recommended',
  'erlauben': 'allow|allows|allowed|allowed',
  'vermeiden': 'avoid|avoids|avoided|avoided',
  'vergleichen': 'compare|compares|compared|compared',
  'beschreiben': 'describe|describes|described|described',
  'begründen': 'give reasons|gives reasons|gave reasons|given reasons',
  'behaupten': 'claim|claims|claimed|claimed',
  'erwarten': 'expect|expects|expected|expected',
  'fordern': 'demand|demands|demanded|demanded',
  'fördern': 'support|supports|supported|supported',
  'unterstützen': 'support|supports|supported|supported',
  'entwickeln':
      'develop something|develops something|developed something|developed something',
  'anbieten': 'offer|offers|offered|offered',
  'vorschlagen': 'propose|proposes|proposed|proposed',
  'teilnehmen': 'participate|participates|participated|participated',
  'organisieren': 'organize|organizes|organized|organized',
  'diskutieren': 'discuss|discusses|discussed|discussed',
  'analysieren': 'analyse|analyses|analysed|analysed',
  'prüfen': 'check|checks|checked|checked',
  'beeinflussen': 'influence|influences|influenced|influenced',
  'berücksichtigen': 'consider|considers|considered|considered',
  'gewährleisten': 'ensure|ensures|ensured|ensured',
  'erläutern':
      'explain in detail|explains in detail|explained in detail|explained in detail',
  'veranschaulichen': 'illustrate|illustrates|illustrated|illustrated',
  'beurteilen': 'assess|assesses|assessed|assessed',
  'bewerten': 'evaluate|evaluates|evaluated|evaluated',
  'beabsichtigen': 'intend|intends|intended|intended',
  'befürworten': 'advocate|advocates|advocated|advocated',
  'rechtfertigen': 'justify|justifies|justified|justified',
  'differenzieren':
      'differentiate|differentiates|differentiated|differentiated',
  'interpretieren': 'interpret|interprets|interpreted|interpreted',
  'argumentieren': 'argue|argues|argued|argued',
  'überprüfen': 'verify|verifies|verified|verified',
  'widerlegen': 'refute|refutes|refuted|refuted',
  'darstellen': 'present|presents|presented|presented',
  'einbeziehen': 'include|includes|included|included',
  'hervorheben': 'highlight|highlights|highlighted|highlighted',
  'nachweisen': 'demonstrate|demonstrates|demonstrated|demonstrated',
  'ermitteln': 'determine|determines|determined|determined',
  'präzisieren':
      'specify precisely|specifies precisely|specified precisely|specified precisely',
  'abwägen':
      'weigh alternatives|weighs alternatives|weighed alternatives|weighed alternatives',
  'widersprechen': 'contradict|contradicts|contradicted|contradicted',
  'unterstreichen': 'emphasize|emphasizes|emphasized|emphasized',
  'erschließen': 'infer|infers|inferred|inferred',
  'erwägen': 'consider|considers|considered|considered',
  'verwerfen': 'reject|rejects|rejected|rejected',
  'unterbinden': 'prevent|prevents|prevented|prevented',
  'vorwegnehmen': 'anticipate|anticipates|anticipated|anticipated',
  'implizieren': 'imply|implies|implied|implied',
  'relativieren': 'qualify|qualifies|qualified|qualified',
  'nuancieren': 'add nuance|adds nuance|added nuance|added nuance',
  'konkretisieren':
      'make something concrete|makes something concrete|made something concrete|made something concrete',
  'problematisieren':
      'examine critically|examines critically|examined critically|examined critically',
  'konstatieren': 'state|states|stated|stated',
  'postulieren': 'postulate|postulates|postulated|postulated',
  'antizipieren': 'anticipate|anticipates|anticipated|anticipated',
  'plausibilisieren':
      'make something plausible|makes something plausible|made something plausible|made something plausible',
  'verifizieren': 'verify|verifies|verified|verified',
  'falsifizieren': 'falsify|falsifies|falsified|falsified',
  'operationalisieren':
      'operationalize|operationalizes|operationalized|operationalized',
};

/// A tense-equivalent English gloss, not an assessment of the learner's text.
/// Unknown saved verbs return null rather than a fabricated conjugation.
String? englishVerbForm(VerbConjugation verb, String person) {
  final entry = _forms[verb.infinitive];
  if (entry == null) return null;
  final forms = entry.split('|');
  final subject = switch (person) {
    'ich' => 'I',
    'du' => 'you (informal)',
    'er' => 'he',
    'er / sie / es' => 'he / she / it',
    'es' => 'it',
    'wir' => 'we',
    'ihr' => 'you (plural)',
    'sie' => 'they',
    'Sie' => 'you (formal)',
    _ => null,
  };
  if (subject == null) return null;
  final third = ['er', 'er / sie / es', 'es'].contains(person);
  final be = verb.infinitive == 'sein';
  final present = be
      ? (person == 'ich'
          ? 'am'
          : third
              ? 'is'
              : 'are')
      : third
          ? forms[1]
          : forms[0];
  final past = be ? (person == 'ich' || third ? 'was' : 'were') : forms[2];
  final phrase = switch (verb.tense) {
    'present' => present,
    'perfect' => '${third ? 'has' : 'have'} ${forms[3]}',
    'preterite' => past,
    'pluperfect' => 'had ${forms[3]}',
    'future' => 'will ${forms[0]}',
    'conditional' => 'would ${forms[0]}',
    'reported' => '$present (reported speech)',
    'futurePerfect' => 'will have ${forms[3]}',
    _ => null,
  };
  return phrase == null ? null : '$subject $phrase';
}
