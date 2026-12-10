# Grammar verb packs A1–C2 — 30 November 2026

Supersedes the 12-verbs-per-level A1/A2 starter pack. All six levels now use the same verb explorer, personal-form table, pronunciation and guided typing practice. Sentence formation remains a separate scored test. The grouping is an original teaching progression, not an official CEFR word list or proficiency certificate.

| Level | Distinct verbs | Included forms | Guided steps |
| --- | --- | --- | --- |
| A1 | 20 | Präsens, Perfekt, optional Futur I introduction | 420 |
| A2 | 20 | Präsens, Perfekt, Präteritum, Futur I, optional Plusquamperfekt | 700 |
| B1 | 20 | Präsens, Perfekt, Präteritum, Futur I, Plusquamperfekt | 700 |
| B2 | 20 | B1 forms plus Konjunktiv II using würde | 840 |
| C1 | 20 | B2 forms plus Konjunktiv I for reported speech | 980 |
| C2 | 20 | C1 forms plus Futur II | 1,120 |

Each level has a different set of verbs: **120 distinct verbs** overall. Each verb repeats across its level's included forms, with all seven personal rows (ich, du, er/sie/es, wir, ihr, sie, Sie). Konjunktiv I/II are labelled moods rather than additional past tenses. The lessons explain overlapping indicative/Konjunktiv forms, the targeted würde construction, and future-perfect formation. Listed targets are a teaching paradigm; legitimate alternative German forms may exist.

Sample progression:

- A1: verstehen, lernen, essen, fragen, suchen, haben, sein.
- A2: arbeiten, schreiben, sehen, nehmen, aufstehen, sprechen.
- B1: finden, wissen, entscheiden, anrufen, gewinnen, verlieren.
- B2: empfehlen, vermeiden, vergleichen, begründen, vorschlagen, unterstützen.
- C1: berücksichtigen, gewährleisten, erläutern, rechtfertigen, einbeziehen, nachweisen.
- C2: abwägen, widersprechen, erschließen, erwägen, vorwegnehmen, operationalisieren.

The complete catalog contains **690 lessons and 4,820 guided steps/test tasks**: 680 verb/form lessons (4,760 steps), four retained B1–C2 grammar-pattern lessons (24 examples), and six separate Sentence formation tests (36 tasks). Older grammar patterns remain accessible below the selected verb in Learn. The compact Home goal card shows only the selected verb lesson.

The local JSON is **3,575,426 bytes** (~3.4 MiB) before packaging/compression. It adds no recordings, image files, backend service or paid API. The decoder's bounded catalog capacity increased from 200 to 1,000 lessons; per-attempt limits, account isolation, draft behavior and cloud write frequency are unchanged. Each saved attempt freezes only its own lesson, not the entire catalog.

## Source and content review

Original project content is authored in `tools/verb-grammar-pack.cjs` and `tools/verb-grammar-expansion.cjs`; `tools/build-structure-starter.cjs` regenerates the offline catalog and ignored HTML review page. Existing A1/A2 lesson IDs remain stable, and saved snapshots retain their original forms. There are no data resets, deletion operations or Firebase rules changes in this expansion.

The owner confirmed the installed expansion works and requested the final release on 30 November. The exact reviewed preview digest is pinned in tools/learning-activities-approval.json; matching generated lessons are published for release. Changed content returns to preview until separately approved. This is owner release approval, not independent language certification. Grammar principles were checked against [IDS Konjunktiv I](https://grammis.ids-mannheim.de/terms/view/400), [IDS Konjunktiv II](https://grammis.ids-mannheim.de/terms/view/401), [IDS würde constructions](https://grammis.ids-mannheim.de/systematische-grammatik/312), and [IDS future perfect](https://grammis.ids-mannheim.de/progr%40mm/5269). Selected lexical checks: [Duden abwägen](https://www.duden.de/rechtschreibung/abwaegen), [Duden rechtfertigen](https://www.duden.de/rechtschreibung/rechtfertigen), [PONS widersprechen](https://de.pons.com/%C3%BCbersetzung/deutsche-rechtschreibung/widersprechen). No third-party exercise text or media was copied.

## Validation

**34/34 focused Flutter checks passed**: complete/disjoint 20-verb sets at all six levels; seven-person tables; representative irregular, separable and advanced mood forms; frozen snapshots; typing/retry and draft recovery; cloud recovery; goals; shared level navigation; A2 and C2 at 320px/200% text. Static analysis of the changed model, board and tests found no issues.

Owner content approval and phone acceptance were confirmed on 30 November; production packaging is recorded in the 1.0.18 release report. The prior production bundle does not contain this expansion. No source commit or push was requested.

Wireless test update: the expanded German Reminder Test 1.0.17 (32) was installed and opened on 30 November. The bundled catalog was verified byte-for-byte against the latest source; startup App Check validation was accepted. Existing test-app data was retained and the Play Store package was not replaced. See `all-level-verbs-wireless-candidate.json` for the exact APK identity.

For release 1.0.18, publication metadata changes the catalog to 3,576,942 bytes, SHA-256 `4cfb326909222dee579934cec0a22b7ac19563340a17d67717f8c9b1b19b630d`. The lesson IDs, questions and form targets are unchanged from the accepted phone build.
