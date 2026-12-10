import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:germanreminder/data/content_catalog.dart';
import 'package:germanreminder/data/learning_catalog_loader.dart';
import 'package:germanreminder/data/offline_vocabulary_loader.dart';
import 'package:germanreminder/data/review_controller.dart';
import 'package:germanreminder/data/review_scheduler.dart';
import 'review_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pack = ContentCatalog.decode(
      File('assets/a2_vocabulary_v1.json').readAsStringSync());

  test('60 complete A2 entries match the reviewed source', () {
    final review =
        jsonDecode(File('tools/a2-vocabulary-review.json').readAsStringSync());
    expect(sha256.convert(File(review['source']).readAsBytesSync()).toString(),
        review['sourceSha256']);
    expect(pack.words.length, 60);
    expect(pack.words.where((w) => w.partOfSpeech == 'noun').length, 40);
    expect(pack.words.where((w) => w.partOfSpeech == 'verb').length, 12);
    expect(pack.words.where((w) => w.partOfSpeech == 'adjective').length, 8);
    for (final word in pack.words) {
      expect(word.item.level, 'A2');
      expect(word.item.editorialStatus, 'published');
      expect(word.reviewer, review['reviewer']);
      expect(word.reviewedAt, review['reviewedAt']);
      expect(word.item.example, isNotEmpty);
      expect(word.exampleTranslation, isNotEmpty);
      if (word.partOfSpeech == 'noun') {
        expect(['der', 'die', 'das'], contains(word.item.article));
        expect(word.item.plural, isNotEmpty);
      }
    }
  });

  test('production cold loads every new entry in both offline destinations',
      () async {
    final library = await loadLearningCatalog();
    final offline = await loadOfflineVocabulary();
    expect(library.published('A2').length, 105);
    expect(offline.atLevel('A2').length, 233);
    for (final word in pack.words) {
      expect(library.words.where((w) => w.item.id == word.item.id).length, 1);
      expect(offline.words.where((w) => w.id == word.item.id).length, 1);
    }
  });

  test('new A2 review retains its next word after reopening', () async {
    final catalog = await loadLearningCatalog();
    final storage = MemoryReviewStorage();
    final ids = pack.words.take(3).map((w) => w.item.id).toSet();
    final controller = ReviewController(catalog, storage,
        onlyItemIds: ids, clock: () => reviewNow);
    await controller.start('A2', null);
    final first = controller.current!.item.id;
    await controller.answer(RecallAnswer.remembered,
        expectedPosition: 0, expectedItemId: first);
    final reopened = ReviewController(catalog, storage, clock: () => reviewNow);
    expect(reopened.canResume, isTrue);
    expect(reopened.session!.position, 1);
    expect(reopened.session!.ids.toSet(), ids);
    expect(reopened.current!.item.id, isNot(first));
    expect(reopened.states[first]!.intervalSeconds, 86400);
  });
}
