import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../spots/domain/spot.dart';
import '../data/cloudinary_image_uploader.dart';
import '../domain/spot_review.dart';
import '../providers/review_providers.dart';

class ReviewFormScreen extends ConsumerWidget {
  const ReviewFormScreen({super.key, required this.spot});
  final Spot spot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(mySpotReviewProvider(spot.id));
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        child: review.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your review.'),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(mySpotReviewProvider(spot.id)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (existing) => _ReviewEditor(
            key: ValueKey(existing?.updatedAt?.millisecondsSinceEpoch ?? 'new'),
            spot: spot,
            existing: existing,
          ),
        ),
      ),
    );
  }
}

class _ReviewEditor extends ConsumerStatefulWidget {
  const _ReviewEditor({super.key, required this.spot, this.existing});
  final Spot spot;
  final SpotReview? existing;

  @override
  ConsumerState<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends ConsumerState<_ReviewEditor> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  final _picker = ImagePicker();
  int _rating = 0;
  XFile? _photo;
  bool _removePhoto = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.existing?.rating ?? 0;
    _comment.text = widget.existing?.comment ?? '';
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (photo != null && mounted) {
        setState(() {
          _photo = photo;
          _removePhoto = false;
        });
      }
    } catch (error) {
      if (mounted) _message('Could not select a photo: $error');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      _message('Tap a star to rate this spot.');
      return;
    }
    setState(() => _busy = true);
    try {
      var photoUrl = _removePhoto ? null : widget.existing?.photoUrl;
      if (_photo != null) {
        photoUrl = await const CloudinaryImageUploader().upload(
          File(_photo!.path),
          folder: 'tambayan_ph/reviews/${widget.spot.id}',
        );
      }
      final user = FirebaseAuth.instance.currentUser;
      final name = user?.displayName?.trim().isNotEmpty == true
          ? user!.displayName!.trim()
          : (user?.email?.split('@').first ?? 'Tambayan member');
      await ref
          .read(reviewRepositoryProvider)
          .save(
            spotId: widget.spot.id,
            rating: _rating,
            comment: _comment.text,
            userName: name,
            photoUrl: photoUrl,
          );
      ref.invalidate(spotReviewsProvider(widget.spot.id));
      if (!mounted) return;
      _message(widget.existing == null ? 'Review posted!' : 'Review updated.');
      Navigator.of(context).pop(true);
    } on FirebaseException catch (error) {
      if (mounted)
        _message('Could not save review: ${error.message ?? error.code}');
    } catch (error) {
      if (mounted) _message('Could not save review: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your review?'),
        content: const Text(
          'This removes your rating and comment from this spot.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(reviewRepositoryProvider).delete(widget.spot.id);
      ref.invalidate(spotReviewsProvider(widget.spot.id));
      if (!mounted) return;
      _message('Review deleted.');
      Navigator.of(context).pop(true);
    } on FirebaseException catch (error) {
      if (mounted)
        _message('Could not delete review: ${error.message ?? error.code}');
    } catch (error) {
      if (mounted) _message('Could not delete review: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object>? existingPhoto = _photo != null
        ? FileImage(File(_photo!.path))
        : widget.existing?.photoUrl != null && !_removePhoto
        ? NetworkImage(widget.existing!.photoUrl!)
        : null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
          child: Row(
            children: [
              _BackButton(onTap: () => Navigator.of(context).pop()),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.existing == null ? 'Write a review' : 'Edit review',
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: AppColors.mapText,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              children: [
                if (widget.existing == null) const SizedBox(height: 12),
                if (widget.existing == null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.mapPrimaryTint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REVIEWING',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.spot.name,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 22),
                const Text(
                  'Your rating',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(
                    5,
                    (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 4 ? 0 : 8),
                        child: OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _rating = index + 1),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: index < _rating
                                ? AppColors.mapSecondaryTint
                                : AppColors.mapCard,
                            side: const BorderSide(
                              color: AppColors.mapPrimaryTint,
                            ),
                            minimumSize: const Size(0, 52),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: Icon(
                            index < _rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: index < _rating
                                ? const Color(0xFF9A6B0A)
                                : AppColors.mapSubtext,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _rating == 0
                      ? 'Tap a star to rate this spot.'
                      : '$_rating out of 5 stars',
                  style: const TextStyle(
                    color: AppColors.mapSubtext,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Comment',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: TextFormField(
                        controller: _comment,
                        enabled: !_busy,
                        maxLength: 300,
                        maxLines: 5,
                        minLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'What was your visit like?',
                          counterText: '',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) > 300
                            ? 'Keep your comment under 300 characters.'
                            : null,
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 0,
                      child: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _comment,
                        builder: (context, value, _) => Text(
                          '${value.text.length}/300',
                          style: const TextStyle(
                            color: AppColors.mapSubtext,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text(
                      'Photos',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Optional',
                      style: TextStyle(
                        color: AppColors.mapSubtext,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (existingPhoto != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image(
                      image: existingPhoto,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(height: 24),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _pick(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Replace photo'),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _photo = null;
                                _removePhoto = true;
                              }),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove'),
                      ),
                    ],
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: _PhotoAction(
                          icon: Icons.camera_alt_outlined,
                          label: 'Take photo',
                          onTap: _busy ? null : () => _pick(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PhotoAction(
                          icon: Icons.photo_library_outlined,
                          label: 'From gallery',
                          onTap: _busy
                              ? null
                              : () => _pick(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy || _rating == 0 ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: _rating == 0
                          ? AppColors.mapPrimaryTint
                          : AppColors.mapPrimary,
                      foregroundColor: _rating == 0
                          ? AppColors.mapSubtext
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            widget.existing == null
                                ? 'Post review'
                                : 'Save changes',
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                if (widget.existing != null)
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      onPressed: _busy ? null : _delete,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.vibePackedText,
                      ),
                      child: const Text('Delete review'),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        side: const BorderSide(color: AppColors.mapPrimaryTint),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Icon(Icons.arrow_back, size: 19),
    ),
  );
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 19),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      foregroundColor: AppColors.mapPrimary,
      side: const BorderSide(color: AppColors.mapPrimaryTint),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
