# Grammar questions: state the intended meaning

All 100 grammar-pattern questions across B1–C2 now show the requested English
meaning before the German sentence with a blank. For example:

> Complete the sentence to mean: “I'm staying home because I'm ill.”
>
> Ich bleibe zu Hause, ___.

This makes **weil ich krank bin** an answer to a defined exercise rather than the
only possible grammatical continuation of an open sentence. **Weil ich müde bin**
is still valid German, but expresses a different meaning.

The app continues to compare with its stored example. It does not evaluate
arbitrary German grammar or semantic equivalence. A match says **Matches this
exercise**. A different answer shows **Example for the requested meaning** and
explains that the learner's wording may still be valid German. Pattern mismatches
use a neutral tap cue; they do not play the wrong-answer sound. Verb-form practice
retains its existing form checks.

Grammar lessons advance to version 3; the six sentence-formation tests remain
version 2 with 25 tasks each. Unchanged questions retain their IDs and answers.
Existing attempts and drafts are preserved. When an older frozen exercise lacks
the new instruction, the page can display a compatible current meaning hint
without rewriting its snapshot. Compatibility requires the same question ID,
complete German example and answer. If a clear hint is unavailable, only reveal
and review are offered; the open-ended answer cannot be rejected.

The 43 original/reported-speech translations are authored in
`tools/content/grammar-target-meanings.json`; the other 57 meanings reuse the
bilingual expansion source. The content review digest is updated after review.
No AI service, API key, billing change, new SDK or network grammar-checking
service was added. Hints load from the app's bundled assets.

Validated with 43 related Flutter tests and clean static analysis. The corrected
German Reminder Test APK was built, its bundled content and UI markers verified,
and installed over wireless on 1 December 2026 without clearing test-app data.
Startup was confirmed. Production still requires a new release bundle.
