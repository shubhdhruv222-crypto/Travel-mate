import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/backend/backend_widgets.dart';
import 'profile_photo.dart';
import '../../data/profile_photo_repository.dart';

class EditableProfileAvatar extends ConsumerStatefulWidget {
  const EditableProfileAvatar({
    super.key,
    required this.uid,
    required this.initial,
    this.photoUrl,
  });
  final String uid, initial;
  final String? photoUrl;
  @override
  ConsumerState<EditableProfileAvatar> createState() =>
      _EditableProfileAvatarState();
}

class _EditableProfileAvatarState extends ConsumerState<EditableProfileAvatar> {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recover());
  }

  Future<void> _recover() async {
    if (!mounted) return;
    try {
      if (await ref.read(profilePhotoRepositoryProvider).recover(widget.uid) &&
          mounted) {
        ref.invalidate(profilePhotoProvider(widget.uid));
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Could not restore your selected photo. Please choose it again.',
        );
      }
    }
  }

  Future<void> _change() async {
    if (_busy) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Choose profile photo'),
              leading: const Icon(Icons.photo_library_outlined),
              onTap: () => Navigator.pop(c, 'choose'),
            ),
            if (ref.read(profilePhotoProvider(widget.uid)).valueOrNull != null)
              ListTile(
                title: const Text('Remove selected photo'),
                leading: const Icon(Icons.delete_outline),
                onTap: () => Navigator.pop(c, 'remove'),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Text('Your selected photo is saved on this device.'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(profilePhotoRepositoryProvider);
      if (action == 'remove') {
        await repository.remove(widget.uid);
      } else {
        if (!await repository.choose(widget.uid)) return;
      }
      if (mounted) ref.invalidate(profilePhotoProvider(widget.uid));
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Could not change your photo. Check photo access and choose an image under 10 MB.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Change profile photo',
      child: Tooltip(
        message: 'Change profile photo',
        child: SizedBox(
          width: 88,
          height: 88,
          child: Stack(
            children: [
              Material(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _busy ? null : _change,
                  customBorder: const CircleBorder(),
                  child: SizedBox.expand(
                    child: Center(
                      child: _busy
                          ? const CircularProgressIndicator()
                          : ProfilePhoto(
                              uid: widget.uid,
                              initial: widget.initial,
                              photoUrl: widget.photoUrl,
                            ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Icon(
                      Icons.edit,
                      size: 15,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
