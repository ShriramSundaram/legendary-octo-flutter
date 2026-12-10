import 'package:cloud_firestore/cloud_firestore.dart';
import 'cloud_sync.dart';
import 'cloud_records.dart';

class FirestoreCloudTransport implements CloudTransport {
  FirestoreCloudTransport(this.db, this.uid, this.isCurrent);
  final FirebaseFirestore db;
  final String uid;
  final bool Function() isCurrent;
  CollectionReference<Map<String, dynamic>> get collection =>
      db.collection('User').doc(uid).collection('cloudRecordsV1');
  void _check() {
    if (!isCurrent()) throw StateError('Account changed');
  }

  @override
  Future<List<CloudRecord>> fetch({int? since}) async {
    _check();
    final deletion = await db
        .collection('accountDeletionJobsV1')
        .doc(uid)
        .get(const GetOptions(source: Source.server));
    _check();
    if (deletion.exists) throw AccountDeletionPending();
    final rows = <CloudRecord>[];
    List<dynamic>? cursor;
    while (true) {
      _check();
      Query<Map<String, dynamic>> query = collection
          .orderBy('updatedAt')
          .orderBy(FieldPath.documentId)
          .limit(50);
      if (since != null)
        query = query.where('updatedAt',
            isGreaterThanOrEqualTo:
                Timestamp.fromMicrosecondsSinceEpoch(since));
      if (cursor != null) query = query.startAfter(cursor);
      final page = await query.get(const GetOptions(source: Source.server));
      _check();
      for (final doc in page.docs) {
        final data = doc.data();
        if (data['updatedAt'] is! Timestamp)
          throw const FormatException('Missing cloud timestamp');
        final record = CloudRecord.fromMap({
          ...data,
          'serverAt': (data['updatedAt'] as Timestamp).microsecondsSinceEpoch
        });
        if (doc.id != record.id)
          throw const FormatException('Cloud identity mismatch');
        rows.add(record);
      }
      if (rows.length > 40000) throw StateError('Cloud restore limit reached');
      if (page.docs.length < 50) break;
      cursor = [page.docs.last.data()['updatedAt'], page.docs.last.id];
    }
    return rows;
  }

  @override
  Future<void> upload(CloudRecord record) async {
    _check();
    await db.runTransaction((transaction) async {
      _check();
      final reference = collection.doc(record.id);
      final before = await transaction.get(reference);
      _check();
      if (before.exists &&
          (before.data()!['revision'] as int) >= record.revision) return;
      transaction.set(reference,
          {...record.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
    });
    _check();
  }
}
