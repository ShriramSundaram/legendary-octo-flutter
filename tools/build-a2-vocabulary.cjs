const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const root = path.resolve(__dirname, '..');
const source = 'tools/content/a2-vocabulary-v1.txt';
const asset = 'assets/a2_vocabulary_v1.json';
const normalize = text => text.normalize('NFD').replace(/[\u0323\u0331]/g, '')
  .normalize('NFC').toLocaleLowerCase('de').replace(/^(der|die|das)\s+/, '').replace(/\s+/g, ' ').trim();
const read = file => JSON.parse(fs.readFileSync(path.join(root, file), 'utf8').replace(/^\uFEFF/, ''));
const known = new Set();
for (const file of ['content_catalog', 'legacy_vocabulary', 'mission_vocabulary', 'advanced_vocabulary']) {
  for (const word of read(`assets/${file}_v1.json`).items) known.add(normalize(word.lemma || word.german));
}
const previous = fs.existsSync(path.join(root, asset)) ? read(asset) : null;
const review = read('tools/a2-vocabulary-review.json');
const reviewed = crypto.createHash('sha256').update(fs.readFileSync(path.join(root, source))).digest('hex') === review.sourceSha256;
const items = fs.readFileSync(path.join(root, source), 'utf8').trim().split(/\r?\n/).map((line, index) => {
  const fields = line.split('|');
  if (fields.length !== 8) throw Error(`Invalid field count at row ${index + 1}`);
  const [lemma, partOfSpeech, article, plural, meaning, topic, example, exampleTranslation] = fields;
  if (![lemma, meaning, topic, example, exampleTranslation].every(s => s.trim()) ||
      !['noun', 'verb', 'adjective'].includes(partOfSpeech)) throw Error(`Incomplete row: ${lemma}`);
  if (partOfSpeech === 'noun' ? !['der', 'die', 'das'].includes(article) || !plural : article || plural)
    throw Error(`Invalid noun forms: ${lemma}`);
  const key = normalize(lemma);
  if (known.has(key)) throw Error(`Existing or repeated word: ${lemma}`);
  known.add(key);
  const id = 'a2_extra_' + crypto.createHash('sha256').update(key).digest('hex').slice(0, 16);
  const row = {schemaVersion: 1, id, lemma, partOfSpeech, article, plural, meaning, topic,
    level: 'A2', example, exampleTranslation, usageNotes: '',
    source: `Original AI-assisted project vocabulary; ${source}`,
    rights: 'Original project wording. A2 practice placement; not independent CEFR certification.',
    editorialStatus: reviewed ? 'published' : 'draft',
    reviewer: reviewed ? review.reviewer : '',
    reviewedAt: reviewed ? review.reviewedAt : '', version: 1};
  const old = previous?.items.find(item => item.id === id);
  if (old) row.version = JSON.stringify({...old, version: 1}) === JSON.stringify(row) ? old.version : old.version + 1;
  return row;
});
if (items.length !== 60) throw Error('Expected 60 A2 entries');
const version = previous ? previous.version + (JSON.stringify(previous.items) === JSON.stringify(items) ? 0 : 1) : 1;
const text = JSON.stringify({schemaVersion: 1, version, items}, null, 2) + '\n';
fs.writeFileSync(path.join(root, asset), text);
console.log(JSON.stringify({items: items.length, bytes: Buffer.byteLength(text),
  kinds: Object.fromEntries(['noun', 'verb', 'adjective'].map(kind => [kind, items.filter(i => i.partOfSpeech === kind).length])),
  topics: [...new Set(items.map(i => i.topic))]}, null, 2));
