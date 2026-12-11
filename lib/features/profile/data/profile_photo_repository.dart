import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-local photos, isolated by Firebase UID. Does not modify user records.
class ProfilePhotoRepository {
  ProfilePhotoRepository(this.picker);
  final ImagePicker picker;
  String _key(String uid) => 'profile_photo_$uid';

  Future<Uint8List?> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key(uid));
    if (encoded == null) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  Future<void> save(String uid, XFile file) async {
    if (await file.length() > 10 * 1024 * 1024) {
      throw StateError('Choose an image smaller than 10 MB.');
    }
    final codec = await ui.instantiateImageCodec(
      await file.readAsBytes(),
      targetWidth: 512,
    );
    Uint8List bytes;
    try {
      final frame = await codec.getNextFrame();
      try {
        final data = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (data == null || data.lengthInBytes > 2 * 1024 * 1024) {
          throw StateError('Choose a smaller profile photo.');
        }
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key(uid), base64Encode(bytes))) {
      throw StateError('Could not save your profile photo.');
    }
  }

  Future<void> remove(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_key(uid))) {
      throw StateError('Could not remove your photo.');
    }
  }

  Future<bool> choose(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString('profile_photo_pending_uid', uid)) {
      throw StateError('Could not open the photo picker.');
    }
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return false;
      await save(uid, file);
      return true;
    } finally {
      await prefs.remove('profile_photo_pending_uid');
    }
  }

  Future<bool> recover(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    // Never assign another account's interrupted selection to the current user.
    if (prefs.getString('profile_photo_pending_uid') != uid) return false;
    try {
      final response = await picker.retrieveLostData();
      if (response.exception != null) throw response.exception!;
      if (response.files?.isNotEmpty != true) return false;
      await save(uid, response.files!.first);
      return true;
    } finally {
      await prefs.remove('profile_photo_pending_uid');
    }
  }
}

final profilePhotoRepositoryProvider = Provider(
  (ref) => ProfilePhotoRepository(ImagePicker()),
);
final profilePhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, uid) => ref.watch(profilePhotoRepositoryProvider).load(uid),
    );
