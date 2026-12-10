# Guided learning journey

The Home design below is superseded by [Home practice actions](home-practice-actions.md)
after phone feedback. Home now exposes all four activities through action cards.
The session completion and saved-progress behaviour remains applicable.

Implemented after first-user feedback that the content and appearance were good,
but the starting point and finish were unclear.

## Home

- Recommend one word-recall session with **Start today’s practice**. Show the
  actual selected review level and the maximum of ten words.
- Replace that action with **Continue your session** when the current word
  review is unfinished; keep its saved position and level.
- Offer **Other saved sessions** for grammar, sentence tests, vocabulary tests,
  mission attempts and other word reviews using the existing recovery screen.
- After a word session or another learning activity is completed today, acknowledge it
  and make further practice optional. This does not claim the daily word goal
  or goals in other learning areas were met.
- Collapse the existing activities/goals panel behind an explicit choice. Learn
  remains available through the bottom navigation for independent exploration.

## Activities and completion

- Explain Learn versus Test, the task count, the interaction and the finish.
- Keep per-answer saving and the existing progress indicators.
- Show **Done for today** on word, grammar, sentence, mission and vocabulary-test
  results. Return to the authenticated Home route, unwinding intermediate screens
  and selecting the Home tab. Never return to the login screen on this action.
- Keep corrections, additional practice and repeat actions available; completing
  an activity does not force the learner to begin another one.
- Bring the next word, next mission step and final summaries back into view;
  long instructions must not leave a new screen scrolled past its heading.

## Acceptance checks

Automated coverage includes the recommended Home action, optional goal panel,
leave/resume/finish of a two-word session, preservation of its ten-review goal,
320px layout at 200% text size and returning Home through nested routes.

Phone acceptance is still required: ask a new learner to start and finish one
activity without coaching, then locate grammar, missions and saved sessions.
Success means they can explain what to do next and recognise when they can stop.

These source changes follow the signed 1.0.18 (33) release bundle. That existing
bundle does not include this journey; no new bundle or Play deployment has been
made as part of this change.
