import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_mate/features/profile/data/profile_photo_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Photo persistence is isolated by account and survives repository recreation',
    () async {
      SharedPreferences.setMockInitialValues({
        'profile_photo_alice': base64Encode([1, 2, 3]),
      });
      final repository = ProfilePhotoRepository(ImagePicker());
      expect(await repository.load('bob'), isNull);
      expect(await ProfilePhotoRepository(ImagePicker()).load('alice'), [
        1,
        2,
        3,
      ]);
      await repository.remove('alice');
      expect(await repository.load('alice'), isNull);
    },
  );
  test('Corrupt local photo falls back safely', () async {
    SharedPreferences.setMockInitialValues({'profile_photo_alice': 'invalid%'});
    expect(await ProfilePhotoRepository(ImagePicker()).load('alice'), isNull);
  });
}
