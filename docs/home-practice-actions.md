# Home: four visible, actionable practice paths

Replaces the word-only Start here guide after phone feedback. Home no longer
asks the learner to recall a meaning before entering a word activity or hides
grammar, sentence formation and conversations behind a word-recall routine.

| Home card | Short instruction | New session | Saved session |
| --- | --- | --- | --- |
| Practise words | See a German word. Reveal its meaning. | Start words opens the actual first word card | Continue words opens the next saved card |
| Practise grammar | Fill in the missing word or verb. | Choose a lesson opens a focused grammar picker | Continue grammar opens the frozen saved practice step |
| Build sentences | Put the words in the right order. | Choose a test opens a focused sentence-test picker | Continue sentences opens the saved task |
| Try a conversation | Listen or read. Choose your reply. | Choose a mission opens a focused conversation picker | Continue conversation opens the saved mission step |

Each card has its own icon, colour, labelled action and level or saved-step
status. Words, grammar and sentence sessions show saved progress bars. Cards
form two columns when space and text size allow; otherwise they stack and scroll.
No fixed height or clipped instructions are used. On the 393px phone layout all
four activities take priority over the reminder panel and optional statistics.

Progress & goals are secondary and collapsed initially. Learn still offers free
browsing across all four areas. A focused Home destination retains the six level
choices but does not repeat the area selector. A word-loading failure leaves
grammar, sentence tests and conversations accessible.

Finishing any activity still returns to Home. A brief completion acknowledgement
makes further practice optional without claiming that every learning goal was
met. Account-scoped stores, frozen attempt content, drafts, cloud records and
daily goal counting are preserved; no new persistence schema is introduced.

Regression coverage includes all three non-word routes, direct saved-session
resume for grammar/sentences/conversations, direct word-card start and resume,
independent operation when word loading fails, and layout/action checks at
320/393/640px with normal and 200% text size.

Validation on 1 December 2026: 259 Flutter tests passed; static analysis of the
seven changed files was clean. The verified German Reminder Test APK was
installed over wireless without clearing app data. Cold launch succeeded and
Firebase App Check validation was accepted. Owner phone acceptance of the new
Home design is pending; no production bundle or Play rollout was made.
