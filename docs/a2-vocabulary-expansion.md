# A2 vocabulary expansion — 1 December 2026

Added 60 original entries: 40 nouns, 12 verbs and 8 adjectives. Topics include
home, travel, health, shopping, money, work, relationships and everyday planning.
Every entry has a German example and English translation; nouns include their
article and plural or a note that the everyday meaning has no plural.

The Learning library now has 105 structured A2 entries (previously 45).
The offline deck including retained legacy vocabulary has 233 A2 entries
(previously 173). Both loaders include the new pack without Firebase or network
access. Existing entries and stable IDs remain unchanged.

Source: `tools/content/a2-vocabulary-v1.txt`.
Generate with `node tools/build-a2-vocabulary.cjs`.
Output: `assets/a2_vocabulary_v1.json`, approximately 47 KB uncompressed.

The metadata identifies the AI-assisted project editorial review accurately;
it does not claim owner review of each entry or independent CEFR certification.
The exact source digest is recorded in `tools/a2-vocabulary-review.json`.
Future source changes lose published status until their changed content is
reviewed and the digest updated. Duplicate checking includes all previous packs
and strips legacy pronunciation dot marks without removing German umlauts.

These entries are wired into the production catalog for the next build. No new
APK/AAB has been built or installed, and the existing 1.0.18 (33) bundle and
its historical content approval hashes are unchanged.
