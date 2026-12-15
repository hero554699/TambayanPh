import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tambayan_ph/features/reviews/data/review_repository.dart';
import 'package:tambayan_ph/features/spots/data/spot_repository.dart';
import 'package:tambayan_ph/features/spots/domain/spot.dart';

const _address = '12 Katipunan Ave, Quezon City';
const _newAddress = '88 Banawe St, Quezon City';
const _photo = 'https://res.cloudinary.com/demo/image/upload/spot-one.jpg';
const _newPhoto = 'https://res.cloudinary.com/demo/image/upload/spot-two.jpg';

Spot buildSpot({
  String address = _address,
  List<String> photoUrls = const [_photo],
  String visibility = 'public',
}) => Spot(
  id: '',
  name: 'Kape sa Kanto',
  category: 'Cafe',
  description: 'A quiet corner cafe.',
  address: address,
  hours: '24 hours',
  priceRange: 'Under ₱150',
  ownerId: '',
  status: 'active',
  visibility: visibility,
  tags: const ['Fast Wi-Fi'],
  photoUrls: photoUrls,
  latitude: 14.6,
  longitude: 121.0,
);

const _timeout = Duration(seconds: 5);

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late SpotRepository spots;
  late ReviewRepository reviews;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user-1', email: 'hero@example.com'),
    );
    spots = SpotRepository(firestore, auth);
    reviews = ReviewRepository(firestore, auth);
  });

  group('spots CRUD', () {
    test('create stores the address and the photo URL', () async {
      final id = await spots.save(buildSpot());
      final saved = (await spots.watchPublicSpots().first).single;

      expect(saved.id, id);
      expect(saved.address, _address);
      expect(saved.photoUrls, [_photo]);
      expect(saved.latitude, 14.6);
      expect(saved.ownerId, 'user-1');
    });

    test('update replaces the address and the photo in place', () async {
      final id = await spots.save(buildSpot());

      await spots.save(
        buildSpot(address: _newAddress, photoUrls: const [_newPhoto]),
        id: id,
      );

      final all = await spots.watchPublicSpots().first;
      expect(all, hasLength(1));
      expect(all.single.address, _newAddress);
      expect(all.single.photoUrls, [_newPhoto]);
    });

    test('update can remove the photo', () async {
      final id = await spots.save(buildSpot());

      await spots.save(
        buildSpot(address: _newAddress, photoUrls: const []),
        id: id,
      );

      final saved = (await spots.watchPublicSpots().first).single;
      expect(saved.photoUrls, isEmpty);
      expect(saved.address, _newAddress);
    });

    test('delete removes the spot and its reviews', () async {
      final id = await spots.save(buildSpot());
      await reviews.save(
        spotId: id,
        rating: 5,
        comment: 'Great coffee.',
        userName: 'Hero',
        photoUrl: _photo,
      );

      await spots.delete(id);

      expect((await firestore.collection('spots').doc(id).get()).exists, isFalse);
      expect(
        (await firestore
                .collection('spots')
                .doc(id)
                .collection('reviews')
                .get())
            .docs,
        isEmpty,
      );
      expect(await spots.watchPublicSpots().first, isEmpty);
    });

    test('a secret hideout stays out of the public list', () async {
      await spots.save(buildSpot(visibility: 'secret'));

      expect(await spots.watchPublicSpots().first, isEmpty);
    });

    test('saving without a signed-in user fails', () async {
      final signedOut = SpotRepository(
        firestore,
        MockFirebaseAuth(signedIn: false),
      );

      await expectLater(signedOut.save(buildSpot()), throwsA(isA<StateError>()));
      expect((await firestore.collection('spots').get()).docs, isEmpty);
    });
  });

  group('reviews CRUD', () {
    test('create, update and delete a review with a photo', () async {
      final spotId = await spots.save(buildSpot());

      await reviews.save(
        spotId: spotId,
        rating: 4,
        comment: 'Good wifi.',
        userName: 'Hero',
        photoUrl: _photo,
      );

      var own = await reviews
          .watchMyReview(spotId)
          .firstWhere((review) => review?.rating == 4)
          .timeout(_timeout);
      expect(own?.comment, 'Good wifi.');
      expect(own?.photoUrl, _photo);
      expect(await reviews.watchReviews(spotId).first, hasLength(1));

      await reviews.save(
        spotId: spotId,
        rating: 5,
        comment: '  Great wifi.  ',
        userName: 'Hero',
        photoUrl: _newPhoto,
      );

      own = await reviews
          .watchMyReview(spotId)
          .firstWhere((review) => review?.rating == 5)
          .timeout(_timeout);
      expect(own?.comment, 'Great wifi.');
      expect(own?.photoUrl, _newPhoto);
      expect(await reviews.watchReviews(spotId).first, hasLength(1));

      await reviews.delete(spotId);

      expect(
        await reviews
            .watchMyReview(spotId)
            .firstWhere((review) => review == null)
            .timeout(_timeout),
        isNull,
      );
      expect(
        await reviews
            .watchReviews(spotId)
            .firstWhere((list) => list.isEmpty)
            .timeout(_timeout),
        isEmpty,
      );
    });

    test('rejects a rating outside 1 to 5 stars', () async {
      final spotId = await spots.save(buildSpot());

      await expectLater(
        reviews.save(
          spotId: spotId,
          rating: 6,
          comment: 'Too high.',
          userName: 'Hero',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(await reviews.watchReviews(spotId).first, isEmpty);
    });

    test('rejects a comment longer than 300 characters', () async {
      final spotId = await spots.save(buildSpot());

      await expectLater(
        reviews.save(
          spotId: spotId,
          rating: 5,
          comment: 'x' * 301,
          userName: 'Hero',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('falls back to a default reviewer name', () async {
      final spotId = await spots.save(buildSpot());

      await reviews.save(
        spotId: spotId,
        rating: 5,
        comment: 'Nice.',
        userName: '   ',
      );

      expect(
        (await reviews.watchReviews(spotId).first).single.userName,
        'Tambayan member',
      );
    });

    test('saving a review without a signed-in user fails', () async {
      final spotId = await spots.save(buildSpot());
      final signedOut = ReviewRepository(
        firestore,
        MockFirebaseAuth(signedIn: false),
      );

      await expectLater(
        signedOut.save(
          spotId: spotId,
          rating: 5,
          comment: 'Hello.',
          userName: 'Hero',
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
