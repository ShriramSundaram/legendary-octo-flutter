# Verb-based Grammar learning — 30 November 2026

**Historical starter-pack notes:** the 12-verbs-per-level A1/A2 counts below have been superseded by [the A1–C2 expansion](all-level-verb-expansion.md), with 20 distinct verbs at every level. That document describes the current catalog and validation.

This supersedes the original A1/A2 grammar cards. Grammar now teaches conjugation through **choose a verb → choose a tense → compare all personal forms → listen → type a form → compare/correct → continue**. Sentence formation remains a separate scored word-chip test.

## Content and progression

| Pack | Verbs | Tenses | Guided form steps |
| --- | --- | --- | --- |
| A1 | 12, reused across every included tense | Präsens, Perfekt, optional Futur I introduction | 252 |
| A2 | 12 different verbs, reused across every included tense | Präsens, Perfekt, Präteritum, optional Futur I and Plusquamperfekt extensions | 420 |

Each verb/tense combination is one lesson with seven personal-form rows: **ich, du, er/sie/es, wir, ihr, sie, Sie**. Pronoun meanings, verb meanings, tense formation, regular endings, irregular changes, past auxiliaries and separable/inseparable prefixes are explained. The full table is available before practice and can be expanded again during practice.

A1 verbs: **verstehen, lernen, machen, wohnen, spielen, kaufen, hören, trinken, gehen, kommen, haben, sein**.

A2 verbs: **arbeiten, warten, antworten, bezahlen, besuchen, aufstehen, nehmen, fahren, geben, helfen, lesen, sprechen**.

Example comparison for verstehen:

| Subject | Präsens | Perfekt | Futur I |
| --- | --- | --- | --- |
| ich | verstehe | habe verstanden | werde verstehen |
| wir | verstehen | haben verstanden | werden verstehen |

Präsens with a future time expression is explained alongside Futur I. Plusquamperfekt is explicitly an optional stretch topic; this pack does not claim full CEFR coverage or certify proficiency. Präteritum explanations distinguish written narration from common conversational Perfekt use. Fahren examples specify movement from one place to another and explain why these examples use sein.

The complete bundled catalog now contains **106 lessons and 732 guided steps/test tasks**: 96 A1/A2 verb lessons (672 form steps), four existing B1–C2 Grammar lessons (24 worked examples) and six Sentence formation tests (36 tasks). Catalog size is **521,835 bytes**, about 0.5 MB before compression. Audio files and third-party text are not bundled. Existing device TTS provides pronunciation; a suitable installed German voice is needed for offline pronunciation.

Source: `tools/verb-grammar-pack.cjs`, integrated by `tools/build-structure-starter.cjs` into `assets/learning_activities_v1.json`. All forms are explicit, including irregular present/past forms. The generator validates presence of all seven rows and generates the readable `.local-tools/grammar-sentence-review.html`. The Dart loader verifies that each form matches its practice answer. Content remains **Starter preview / owner review pending**; generating the pack does not approve it.

Grammar references used to verify the teaching principles, without copying exercise text: [IDS tense forms](https://grammis.ids-mannheim.de/kontrastive-grammatik/4159), [IDS auxiliary paradigms](https://grammis.ids-mannheim.de/systematische-grammatik/1613), [IDS haben/sein selection](https://grammis.ids-mannheim.de/kontrastive-grammatik/4160), [Goethe grammar overview](https://www.goethe.de/ins/de/de/prf/grm.html). These references support grammatical principles, not a claim that every extension is required at the displayed starter level.

## Practice and persistence

Typing practice checks the **verb form only**, with whitespace and capitalization normalized. Learners can check their form or reveal it, listen, correct and retry without penalty. Feedback sounds respect the existing preferences. Grammar completion has no percentage or test score. Next form / Finish learning acknowledges that the learner reviewed the displayed form; it does not certify that they supplied it correctly unaided.

An unsubmitted typed draft saves locally to the same account-scoped draft store as word-chip selections. It does not trigger cloud writes. Continuing to the next form checkpoints the frozen lesson and reviewed-form position through the existing `learningAttempt` cloud record. Goals continue through `learningGoal`. No Firebase service, billing plan, rule change or extra permission was introduced.

Existing frozen sessions remain readable, including the original A1/A2 cards: unfinished older lessons can still be opened through Profile → Saved learning sessions. New content uses distinct stable verb/tense lesson IDs. Changing a selector does not reset an existing session. The goal credits each distinct verb/tense lesson once per local day, so repeats do not inflate progress.

## Release status

Validation: **32/32 focused Flutter tests passed**, covering all verb/tense groups, seven-person table/answer consistency, frozen content, guided typing and correction, local draft recovery, switching tenses, cloud recovery, account isolation, daily goals and the A2 flow at 320px/200% text. Static analysis of the four changed source/test files found no issues. Practice start and next-form actions reset the scroll position to the top.

Content review and wireless phone acceptance remain pending. German Reminder Test **1.0.17 (32)** was installed and opened over wireless on 30 November; startup App Check validation was accepted. The installed APK was verified to contain all 106 lessons and the 521,835-byte catalog. This work is not in the previously built production bundle and has not been committed or pushed. The test review page can be refreshed or reopened to inspect every verb table and practice target. No screenshots or emulator were used.

Phone acceptance: A1 → verstehen → compare Präsens/Perfekt/Futur I; start practice, type a wrong form and correct it, leave/reopen, finish and confirm no test score. Repeat with A2 → aufstehen or nehmen and an additional tense. Confirm a reviewed step restores after cloud synchronization on a fresh test installation.
