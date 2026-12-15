import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../reviews/data/cloudinary_image_uploader.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _name = TextEditingController();
  final _picker = ImagePicker();
  XFile? _photo;
  String? _photoUrl;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _name.text = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : user?.email?.split('@').first ?? '';
    _photoUrl = user?.photoURL;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final selected = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 84,
        maxWidth: 1200,
      );
      if (selected != null && mounted) setState(() => _photo = selected);
    } catch (error) {
      if (mounted)
        _message('Could not select a photo. ${friendlyErrorMessage(error)}');
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2 || name.length > 40) {
      _message('Enter a name between 2 and 40 characters.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      var photoUrl = _photoUrl;
      if (_photo != null) {
        photoUrl = await const CloudinaryImageUploader().upload(
          File(_photo!.path),
          folder: 'tambayan_ph/profiles/${user.uid}',
        );
      }
      await user.updateDisplayName(name);
      if (photoUrl != user.photoURL) await user.updatePhotoURL(photoUrl);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'displayName': name,
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final ownedSpots = await FirebaseFirestore.instance
          .collection('spots')
          .where('ownerId', isEqualTo: user.uid)
          .get();
      for (var start = 0; start < ownedSpots.docs.length; start += 400) {
        final batch = FirebaseFirestore.instance.batch();
        for (final spot in ownedSpots.docs.skip(start).take(400)) {
          batch.update(spot.reference, {'ownerName': name});
        }
        await batch.commit();
      }
      await user.reload();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted)
        _message('Could not save profile. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(
      title: const Text('Edit profile'),
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 19,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: AppColors.mapPrimaryTint),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 47,
                        backgroundColor: AppColors.mapPrimaryTint,
                        backgroundImage: _photo != null
                            ? FileImage(File(_photo!.path))
                            : (_photoUrl == null
                                  ? null
                                  : NetworkImage(_photoUrl!)),
                        child: _photo == null && _photoUrl == null
                            ? const Icon(
                                Icons.person_outline,
                                size: 48,
                                color: AppColors.mapPrimary,
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _busy ? null : _choosePhoto,
                        icon: const Icon(Icons.camera_alt_outlined, size: 19),
                        label: const Text('Change photo'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.mapPrimaryTint,
                          foregroundColor: AppColors.mapText,
                          elevation: 0,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Name',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: _name,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: 'Your name',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 17,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This is the name people see on your spots and reviews.',
                  style: TextStyle(color: AppColors.mapSubtext, fontSize: 13),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 9, 24, 14),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_forward, size: 20),
                label: Text(_busy ? 'Saving…' : 'Save'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mapPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
