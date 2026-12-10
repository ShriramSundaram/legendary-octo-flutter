const fs = require('node:fs');
const path = require('node:path');
const source = path.join(__dirname, 'content/pattern-practice-expansion.txt');

function expandPatternLessons(lessons) {
  const groups = new Map();
  let group;
  for (const line of fs.readFileSync(source, 'utf8').trim().split(/\r?\n/)) {
    if (line.startsWith('@')) {
      group = line.slice(1);
      if (groups.has(group)) throw Error(`Repeated group: ${group}`);
      groups.set(group, []);
    } else {
      if (!group) throw Error('Missing section');
      groups.get(group).push(line.split('|'));
    }
  }
  for (const [name, rows] of groups) {
    if (rows.length !== 19) throw Error(`Expected 19 additions: ${name}`);
    for (const fields of rows) {
      if (name.startsWith('sentences-')) {
        if (fields.length !== 5 || ![0, 1, 2, 4].every(i => fields[i].trim())) throw Error(`Incomplete row: ${name}`);
        if (!fields[1].startsWith(fields[2])) throw Error(`Incorrect start hint: ${fields[1]}`);
      } else if (fields.length !== 3 || !fields.every(s => s.trim()) || !fields[0].includes('___')) {
        throw Error(`Invalid grammar row: ${name}`);
      }
    }
  }
  const expanded = [];
  for (const lesson of lessons.filter(l => !l.conjugation)) {
    const rows = groups.get(`${lesson.area}-${lesson.level}`) ??
      (lesson.area === 'grammar' ? groups.get(`sentences-${lesson.level}`) : null);
    if (!rows) throw Error(`Missing expansion: ${lesson.id}`);
    lesson.version = 2;
    for (const [index, row] of rows.entries()) {
      const id = `${lesson.id}_${index + 7}`;
      if (lesson.area === 'sentences') {
        const [english, sentence, start, , explanation] = row;
        lesson.questions.push({id, prompt: english,
          hint: `Build the target sentence. Start with: ${start}`,
          tokens: sentence.split(' '), solutions: [sentence], explanation});
      } else {
        const dedicated = lesson.level === 'C1';
        const answer = dedicated ? row[1] : row[3];
        const full = dedicated ? null : row[1];
        if (!answer || (full && full.split(answer).length !== 2)) throw Error(`Ambiguous blank: ${lesson.id} ${index}`);
        lesson.questions.push({id, prompt: dedicated ? row[0] : full.replace(answer, '___'),
          hint: lesson.objective, choices: [answer], correctOption: 0,
          explanation: dedicated ? row[2] : row[4]});
      }
    }
    if (lesson.questions.length !== 25 || new Set(lesson.questions.map(q => q.prompt)).size !== 25)
      throw Error(`Expected 25 varied steps: ${lesson.id}`);
    expanded.push(lesson);
  }
  if (expanded.length !== 10) throw Error('Expected ten expanded pattern/test sections');
  const meanings = JSON.parse(fs.readFileSync(path.join(__dirname, 'content/grammar-target-meanings.json'), 'utf8'));
  for (const lesson of expanded.filter(l => l.area === 'grammar')) {
    lesson.version = 3;
    const sentenceRows = groups.get(`sentences-${lesson.level}`);
    for (const [index, question] of lesson.questions.entries()) {
      const meaning = lesson.level === 'C1' || index < 6
        ? meanings[lesson.level]?.[index]
        : sentenceRows[index - 6]?.[0];
      if (!meaning?.trim()) throw Error(`Missing intended meaning: ${question.id}`);
      question.hint = `Complete the sentence to mean: “${meaning}”`;
    }
  }
  return expanded;
}
module.exports = {expandPatternLessons};
