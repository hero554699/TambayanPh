import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tambayan_ph/features/reports/data/spot_report_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late SpotReportRepository reports;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user-1', email: 'hero@example.com'),
    );
    reports = SpotReportRepository(firestore, auth);
  });

  test('submit stores the report for the signed-in user', () async {
    await reports.submit(
      spotId: 'spot-1',
      reason: 'Wrong location',
      details: '  The pin is two streets away.  ',
    );

    final saved = (await firestore.collection('reports').get()).docs.single;
    expect(saved.get('targetType'), 'spot');
    expect(saved.get('targetId'), 'spot-1');
    expect(saved.get('reporterId'), 'user-1');
    expect(saved.get('reason'), 'Wrong location');
    expect(saved.get('details'), 'The pin is two streets away.');
    expect(saved.get('status'), 'pending');
    expect(saved.get('createdAt'), isNotNull);
  });

  test('submit accepts an empty details string', () async {
    await reports.submit(spotId: 'spot-1', reason: 'Fake or spam', details: '  ');

    final saved = (await firestore.collection('reports').get()).docs.single;
    expect(saved.get('details'), '');
  });

  test('submit rejects a reason that is not in the list', () async {
    await expectLater(
      reports.submit(spotId: 'spot-1', reason: 'Too far', details: ''),
      throwsArgumentError,
    );
    expect((await firestore.collection('reports').get()).docs, isEmpty);
  });

  test('submit rejects details longer than 300 characters', () async {
    await expectLater(
      reports.submit(spotId: 'spot-1', reason: 'Something else', details: 'a' * 301),
      throwsArgumentError,
    );
    expect((await firestore.collection('reports').get()).docs, isEmpty);
  });

  test('submit fails when the user is signed out', () async {
    reports = SpotReportRepository(
      firestore,
      MockFirebaseAuth(signedIn: false),
    );

    await expectLater(
      reports.submit(spotId: 'spot-1', reason: 'Inappropriate', details: ''),
      throwsA(isA<StateError>()),
    );
    expect((await firestore.collection('reports').get()).docs, isEmpty);
  });
}
