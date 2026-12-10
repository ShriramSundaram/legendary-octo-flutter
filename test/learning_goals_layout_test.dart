import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:germanreminder/data/account_store.dart';
import 'package:germanreminder/data/cloud_runtime.dart';
import 'package:germanreminder/data/cloud_sync.dart';
import 'package:germanreminder/learning_progress_panel.dart';
import 'package:germanreminder/mission_goals_panel.dart';
import 'package:germanreminder/profile_widgets.dart';
import 'review_test_support.dart';
import 'missions_test.dart' show pilotMissions;
import 'cloud_sync_test.dart' show MemoryCloudLocal, MemoryCloudTransport;

class _MemoryBox extends Fake implements Box {
  final _entries = <dynamic, dynamic>{};
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) =>
      _entries[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, dynamic value) async {
    _entries[key] = value;
  }

  @override
  bool containsKey(dynamic key) => _entries.containsKey(key);
}

void main() {
  late Box box;
  setUp(() {
    AccountStore.activeUid = 'learner';
    box = _MemoryBox();
  });
  tearDown(() {
    AccountStore.activeUid = null;
    LearningCloudRuntime.enabled = false;
    LearningCloudRuntime.active.value = null;
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('shared goals switch and collapse at 320px, text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final account = AccountStore(box, 'learner');
      final review = MemoryReviewStorage();
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: LearningProgressPanel(
                      account: account,
                      storage: review,
                      loadMissions: () async => pilotMissions(),
                      loadCatalog: () async => reviewCatalog(count: 1))))));
      await tester.pumpAndSettle();
      expect(find.text('Learning goals'), findsOneWidget);
      expect(find.text('0 / 10 word reviews today'), findsOneWidget);
      expect(find.byType(MissionGoalsPanel), findsNothing);
      await tester.ensureVisible(find.text('Conversations'));
      await tester.tap(find.text('Conversations'));
      await tester.pumpAndSettle();
      expect(find.text('0 / 10 word reviews today'), findsNothing);
      expect(find.text('0 / 1 missions today'), findsOneWidget,
          reason: find
              .byType(Text)
              .evaluate()
              .map((e) => (e.widget as Text).data)
              .join(' | '));
      expect(find.text('Mission accuracy: no completed conversations yet.'),
          findsNothing);
      expect(find.text('Words from your missions'), findsNothing);
      final activity = find.text('Conversation activity');
      await tester.ensureVisible(activity);
      await tester.tap(activity);
      await tester.pumpAndSettle();
      expect(find.text('Mission accuracy: no completed conversations yet.'),
          findsOneWidget);
      final edit = find.text('Edit mission goal');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('2 missions per day'));
      await tester.tap(find.text('2 missions per day'));
      await tester.pumpAndSettle();
      expect(account.get('missionDailyGoalV1'), 2);
      await tester.ensureVisible(find.text('Words'));
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      expect(find.text('0 / 10 word reviews today'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Profile contains cloud status and saved-session access',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final engine = CloudSyncEngine(MemoryCloudLocal(), MemoryCloudTransport(),
        writer: 'a' * 32);
    await engine.sync();
    LearningCloudRuntime.enabled = true;
    LearningCloudRuntime.active.value = engine;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: ProfileView(
            name: 'Learner',
            email: 'learner@example.com',
            verified: true,
            level: 'A1',
            photo: const AssetImage('assets/app_logo.png'),
            onTest: () {},
            onDelete: () {},
            onBack: () {},
            onEdit: () {})));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cloud saving'));
    expect(find.text('Synced to your account'), findsOneWidget);
    expect(find.text('Saved learning sessions'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    engine.dispose();
  });

  testWidgets('app resume pulls cloud updates without opening Profile',
      (tester) async {
    final remote = MemoryCloudTransport();
    final engine =
        CloudSyncEngine(MemoryCloudLocal(), remote, writer: 'a' * 32);
    await engine.sync();
    LearningCloudRuntime.install();
    addTearDown(() => AccountStore.cloudWrite = null);
    LearningCloudRuntime.active.value = engine;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(remote.fetches, 2);
    LearningCloudRuntime.active.value = null;
    engine.dispose();
  });
}
