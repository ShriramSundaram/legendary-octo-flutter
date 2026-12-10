# Word-first reminders and My Words guidance

The **A moment for German** panel now highlights the German word in large,
bold type, followed by its English meaning. The countdown is a smaller line
with a thin progress bar. Timer controls, notification scheduling and existing
pause/resume/cancel behaviour remain available. Pronunciation reads the German
word rather than the combined German/English display string.

The Words card under Choose your practice has a **Word reminder** action.
It opens a focused, offline word picker with level filters and German/English
search. During word practice, **Remind me** is also available beside the current
word, before or after revealing its meaning.

The reminder dialog shows the chosen word and meaning and offers 5/10/30/60-minute
delays plus the existing custom-duration picker. Nothing is scheduled until the
user confirms. If a word timer already exists, the dialog states that it will be
replaced; Cancel preserves it. There is one active word timer. Existing recurring
study settings are retained by the existing controller.

The selected stable word ID and its own level are passed to the account-scoped
reminder controller. Notification taps already resolve that ID from the shared
offline deck. Home listens for external timer changes so the highlighted word
matches the scheduled word, even when the original Home preview differs.

My Words now includes this short visible instruction:

> Tap + to save your own German words or phrases. Use the speaker to hear them.

No AI, additional paid service, new persistence schema or backend deployment is
introduced. Notification permission, account-switch protection and existing
Android reminder timing limitations continue to apply.

Coverage includes chosen-word identity/level, explicit confirmation, cancellation,
replacement, denied permission, account changes, offline filtering, external Home
word updates, text hierarchy and small-screen layouts. The existing reminder
control and four Home action tests are retained.

Validation on 1 December 2026: all 267 Flutter tests passed; static analysis of
the 11 changed files was clean. A phone-width test checks that Listen and Remind
me share a row and the recall-rating controls remain visible. Large text uses
stacked actions. The verified German Reminder Test APK was installed over
wireless without clearing data; cold launch and App Check validation succeeded.
Physical notification delivery and owner acceptance remain to be checked on the
phone. No new production bundle or Play rollout was made.
