import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/utils/validators.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';

void main() {
  test(
    'login accepts an existing password without applying signup strength rules',
    () {
      expect(Validators.loginPassword('oldpass'), isNull);
      expect(Validators.password('oldpass'), isNotNull);
      expect(Validators.loginPassword(''), isNotNull);
    },
  );
  test('signup name and email inputs are validated', () {
    expect(Validators.email(' tirth@example.com '), isNull);
    expect(Validators.email('invalid'), isNotNull);
    expect(Validators.displayName(List.filled(81, 'a').join()), isNotNull);
    expect(Validators.confirmPassword('Secret12')('Secret13'), isNotNull);
  });
  test('user equality observes profile changes and handles blank names', () {
    const user = UserModel(
      uid: 'u1',
      email: 'tirth@example.com',
      displayName: ' Tirth Nagar ',
    );
    expect(user.firstName, 'Tirth');
    expect(user == user.copyWith(displayName: 'Other Name'), isFalse);
    expect(
      const UserModel(uid: 'u2', email: '', displayName: ' ').firstName,
      'Traveller',
    );
  });
  test(
    'catalogue rejects malformed package prices, durations and currency',
    () {
      final data = <String, dynamic>{
        'title': 'Trip',
        'destination': 'Bali, Indonesia',
        'imageUrl': 'https://example.com/image',
        'pricePerPerson': 899,
        'durationDays': 10,
        'rating': 4.8,
        'includes': ['Hotel'],
        'isHot': false,
        'currency': 'USD',
      };
      expect(packageFromData('p1', data).pricePerPerson, 899);
      expect(
        () => packageFromData('p1', {...data, 'pricePerPerson': -1}),
        throwsFormatException,
      );
      expect(
        () => packageFromData('p1', {...data, 'durationDays': 0}),
        throwsFormatException,
      );
      expect(
        () => packageFromData('p1', {...data, 'currency': 'EUR'}),
        throwsFormatException,
      );
      expect(
        packageFromData('p1', {...data, 'currency': 'INR'}).currency,
        'INR',
      );
    },
  );
}
