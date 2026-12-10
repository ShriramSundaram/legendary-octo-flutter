# Grammar and sentence formation inside Learn

**Historical implementation notes:** the A1/A2 six-example approach below was superseded on 30 November by [verb-based Grammar learning](verb-grammar-learning.md). That document describes the current content counts, conjugation tables, guided typing practice and tense progression. Sentence formation remains the separate test.

Implemented 29 November 2026 as the first structured learning pack under L03. The existing Words and Missions destinations remain within the same Learn screen and share its A1–C2 level selector. Grammar learning and Sentence formation testing use separate progress and daily goals in the existing Home learning-goals card.

## Learner experience

- Grammar → Learn: read a rule, then explore six complete worked examples with pronunciation and explanations. Next example / Finish learning saves reading progress. There are no answer choices, right/wrong judgments or quiz scores in this section.
- Sentence formation → Test: arrange word chips, remove a chip, undo or clear the sentence, then check it. Tasks specify a target construction and starting phrase; accepted alternatives are listed in the content rather than claiming to grade arbitrary German sentences.
- In Sentence formation, each submitted answer shows a tick/cross, the learner's response, the target answer when needed and an explanation. Existing sound preferences apply to feedback sounds.
- Grammar completion shows examples reviewed and directs learners to Sentence formation. Sentence test completion shows the first-answer score and corrections to review. Repeating a lesson creates a new attempt but gives no additional daily-goal credit for the same lesson on the same local calendar day.
- A saved lesson resumes at the next unanswered task, both from Learn and Profile → Saved learning sessions. Home shows separate Grammar and Sentences goals; each can be set to 1–5 different lessons per day, across all levels.

## Starter content and rights

12 original lessons: 36 guided Grammar examples and 36 Sentence formation test tasks, six per lesson. One Grammar and one Sentence formation lesson at each level. The JSON is 44,918 bytes before packaging/compression; no image or audio files are added. Pronunciation uses the existing device TTS service and needs a suitable installed German voice for offline use.

| Level | Grammar focus | Sentence formation focus |
| --- | --- | --- |
| A1 | Present-tense agreement | Statements and questions |
| A2 | Perfekt | Past-tense messages |
| B1 | Written subordinate and relative clauses | Joining ideas |
| B2 | Process passive | Passive updates |
| C1 | Formal reported speech, Konjunktiv I | Infinitive constructions |
| C2 | Precise written connectors | Formal arguments |

All exercises were authored for this project. No third-party text, images or recordings are copied. This is a focused starter pack, **not complete CEFR coverage or a level certificate**. All lessons are explicitly labelled **Starter preview**; owner/editorial approval is still pending. Preview lessons are accessible in the new build, without claiming approval.

Content source: `assets/learning_activities_v1.json`. Rebuild and generate the readable review sheet with `node tools/build-structure-starter.cjs`. The review sheet is ignored scratch output at `.local-tools/grammar-sentence-review.html`; it contains all prompts, options, targets and explanations. The generator preserves preview status and never implies publication approval.

Grammar references used to check the principles (exercise text is original): [IDS verb positions](https://grammis.ids-mannheim.de/vggf/2289?termini=term), [IDS written/spoken weil variation](https://grammis.ids-mannheim.de/fragen/133), [IDS reported speech](https://grammis.ids-mannheim.de/progr%40mm/6851), [IDS verb bracket](https://grammis.ids-mannheim.de/kontrastive-grammatik/4415), [Goethe A1 Perfekt overview](https://lernen.goethe.de/deutschonline/A1/PDF/EN/deutschonline_phrases_grammar_15.pdf).

## Recovery and cloud writes

Account-scoped local data is `learningActivitiesV1`: versioned attempts and two goals. An attempt freezes its lesson version, questions, randomized grammar options, answers and timestamps, so a later content update cannot silently alter a saved exercise.

Cloud records live under `User/{uid}/cloudRecordsV1`:

- `kind: learningAttempt`, `key: <attempt ID>`: frozen lesson, submitted answers, completion and local completion day.
- `kind: learningGoal`, `key: grammar` or `sentences`: the corresponding daily goal.

The client queues a checkpoint when starting a lesson and after checking each answer; it does not wait for app exit or logout. Word-chip taps and unsubmitted choices save only in account-scoped `learningActivityDraftsV1` on the current device. That key is deliberately excluded from cloud sync. An uninstall can lose an unsubmitted selection, while acknowledged answers recover through the existing cloud flow. The furthest answer count wins if two devices update the same attempt; attempts are not summed into duplicate goal credits.

The existing Firestore envelope keeps owner-only access, a 200,000-character payload limit, bounded list queries, immutable identity, increasing revisions and deletion-marker checks. Two additional kind values were added; no public access, new Firebase service, paid plan or backend deployment was introduced. Existing verified manual account deletion removes these records with the rest of the user's descendants.

## Validation and remaining release steps

Before the 30 November learning/test separation, the full Flutter regression suite passed **227/227**. The updated flows have additional focused verification; see the update below. Automated tests cover catalog structure, accepted sentence targets, frozen saved answers, account isolation, failed-write retry, duplicate-credit prevention, cloud restore/stale-device reconciliation, grammar correction/resume, word-chip undo, sentence completion at 320px/200% text, content-load retry, shared levels and narrow-screen layouts. Static analysis of the changed learning/cloud files and new tests found no issues. Firebase remote Rules API: **124/124 passed**, no compiler issues; the updated rules were deployed successfully.

Pending before production release: owner content review, wireless phone acceptance, and a new app bundle/release notes. Existing 1.0.17 (32) bundle was built earlier and does **not** contain this work. No new bundle was produced and no source commit/push was requested for this task.

Suggested phone check: Learn → Grammar · Learn → A1 → Learn grammar, review examples, leave/reopen, finish and confirm there is no score. Open Sentence formation · Test, including correct/wrong answers, Undo and removal of a selected chip. Confirm Home goal credit and Profile saved-session access. After cloud status says synced, reinstall the test build or sign into a second test installation and confirm submitted answers and both goals recover.

## 30 November: separate learning and testing

Grammar is guided learning only. Sentence formation is the separate scored test. Reading acknowledgements reuse the versioned attempt checkpoint for cloud recovery; the stored correct-choice value identifies the worked example reviewed and is not a learner assessment. Grammar screens do not display accuracy, percentages or correctness feedback. Existing attempt IDs, account isolation and goals remain compatible; no rules change is needed. The content review HTML was regenerated to show these distinct roles.

Verification after this change: **20/20 focused Flutter tests passed**, including guided learning/resume, completion without a score, sentence test results, account recovery, goals and mission navigation. Static analysis of the six changed source/test files found no issues. Phone installation and a new release bundle remain pending.
