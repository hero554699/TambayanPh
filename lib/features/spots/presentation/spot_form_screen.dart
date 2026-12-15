import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import '../../map/presentation/spot_location_picker_screen.dart';
import '../../reviews/data/cloudinary_image_uploader.dart';
import 'spot_success_screen.dart';

const _categories = ['Cafe', 'Study Hub', 'Food', 'Park', 'Other'];
const _prices = ['Free', 'Under ₱150', '₱150–₱300', '₱300+'];
const _spotTags = [
  'Has outlets',
  'Fast Wi-Fi',
  'Open 24/7',
  'Pet-friendly',
  'Under ₱150',
  'Chill & quiet',
  'Other',
];

class SpotFormScreen extends ConsumerStatefulWidget {
  const SpotFormScreen({
    super.key,
    this.spot,
    this.initialVisibility = 'public',
  });
  final Spot? spot;
  final String initialVisibility;

  @override
  ConsumerState<SpotFormScreen> createState() => _SpotFormScreenState();
}

class _SpotFormScreenState extends ConsumerState<SpotFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late String? _category;
  late String _price;
  late String _visibility;
  String? _inviteToken;
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;
  bool _open24Hours = false;
  final Set<String> _tags = {};
  bool _saving = false;
  bool _choosingLocation = false;
  double? _latitude;
  double? _longitude;
  final _picker = ImagePicker();
  XFile? _photo;
  bool _removeExistingPhoto = false;
  bool _moreDetailsExpanded = false;

  @override
  void initState() {
    super.initState();
    final spot = widget.spot;
    _name = TextEditingController(text: spot?.name);
    _description = TextEditingController(text: spot?.description);
    _address = TextEditingController(text: spot?.address);
    _restoreHours(spot?.hours);
    _visibility = spot?.visibility ?? widget.initialVisibility;
    _inviteToken = spot?.inviteToken;
    _category = _categories.contains(spot?.category) ? spot?.category : null;
    _latitude = spot?.latitude;
    _longitude = spot?.longitude;
    _price = _prices.contains(spot?.priceRange)
        ? spot!.priceRange
        : _prices.first;
    _tags.addAll(spot?.tags ?? const []);
    final hadChill = _tags.remove('Chill');
    final hadQuiet = _tags.remove('Quiet');
    if (hadChill || hadQuiet) {
      _tags.add('Chill & quiet');
    }
    if (spot?.hours.toLowerCase().contains('24 hour') == true ||
        spot?.hours.toLowerCase().contains('24/7') == true) {
      _tags.add('Open 24/7');
    }
    if (spot?.priceRange == 'Under ₱150') _tags.add('Under ₱150');
    _moreDetailsExpanded = spot?.description.isNotEmpty ?? false;
    if (spot == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickSpotLocation();
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  void _restoreHours(String? value) {
    final hours = value?.trim() ?? '';
    final normalized = hours.toLowerCase();
    if (normalized.contains('24 hour') || normalized.contains('24/7')) {
      _open24Hours = true;
      return;
    }
    final matches = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)',
      caseSensitive: false,
    ).allMatches(hours).toList();
    if (matches.length < 2) return;
    _openingTime = _parseTime(matches.first);
    _closingTime = _parseTime(matches.last);
  }

  TimeOfDay? _parseTime(RegExpMatch match) {
    final parsedHour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '0');
    final period = match.group(3)?.toLowerCase();
    if (parsedHour == null ||
        minute == null ||
        parsedHour < 1 ||
        parsedHour > 12 ||
        minute > 59 ||
        (period != 'am' && period != 'pm')) {
      return null;
    }
    var hour = parsedHour % 12;
    if (period == 'pm') hour += 12;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String? _hoursValue() {
    if (_open24Hours) return '24 hours';
    final opening = _openingTime;
    final closing = _closingTime;
    if (opening == null || closing == null) return null;
    return 'Daily, ${opening.format(context)}–${closing.format(context)}';
  }

  Future<void> _chooseTime({required bool opening}) async {
    final current = opening ? _openingTime : _closingTime;
    final selected = await showTimePicker(
      context: context,
      initialTime: current ?? TimeOfDay(hour: opening ? 9 : 22, minute: 0),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (opening) {
        _openingTime = selected;
      } else {
        _closingTime = selected;
      }
    });
  }

  String? _nameRule(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter a spot name.';
    if (text.length < 3 || text.length > 40) return 'Use 3 to 40 characters.';
    return null;
  }

  String? _descriptionRule(String? value) => (value?.trim().length ?? 0) > 300
      ? 'Keep it under 300 characters.'
      : null;
  Future<void> _pickSpotLocation() async {
    setState(() => _choosingLocation = true);
    try {
      final selection = await Navigator.of(context).push<SpotLocationSelection>(
        MaterialPageRoute(
          builder: (_) => SpotLocationPickerScreen(
            initialPoint: _latitude == null || _longitude == null
                ? null
                : LatLng(_latitude!, _longitude!),
            initialQuery: _address.text.trim(),
          ),
        ),
      );
      if (!mounted || selection == null) return;
      setState(() {
        _latitude = selection.point.latitude;
        _longitude = selection.point.longitude;
        if (selection.address.isNotEmpty &&
            selection.address != 'Pinned location' &&
            selection.address != 'Current device location') {
          final address = selection.address.trim();
          _address.text = address.length > 100
              ? '${address.substring(0, 97)}…'
              : address;
        }
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // freebuff fixed this
            content: Text(
              'Could not choose a map location. ${friendlyErrorMessage(error)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _choosingLocation = false);
    }
  }

  Future<void> _pickSpotPhoto(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (photo != null && mounted) {
        setState(() {
          _photo = photo;
          _removeExistingPhoto = false;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // freebuff fixed this
            content: Text(
              'Could not select a photo. ${friendlyErrorMessage(error)}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _chooseSpotPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.mapBackground,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take photo'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null && mounted) await _pickSpotPhoto(source);
  }

  String? get _selectedCategoryChoice {
    if (_category == 'Study Hub') return 'Study Hub';
    if (_category == 'Food') return 'Kanto Eats';
    if (_category == 'Cafe') return 'Cafe';
    if (_category == 'Other' && _tags.contains('Live music')) {
      return 'Live music';
    }
    if (_category == 'Other') return 'Other';
    if (_category == 'Park' && _tags.contains('Scenic views')) {
      return 'Scenic view';
    }
    if (_category == 'Park') return 'Park';
    return null;
  }

  void _selectCategory(String label, FormFieldState<String> field) {
    setState(() {
      _tags.remove('Scenic views');
      _tags.remove('Live music');
      switch (label) {
        case 'Study Hub':
          _category = 'Study Hub';
          break;
        case 'Kanto Eats':
          _category = 'Food';
          break;
        case 'Cafe':
          _category = 'Cafe';
          break;
        case 'Live music':
          _category = 'Other';
          _tags.add('Live music');
          break;
        case 'Scenic view':
          _category = 'Park';
          _tags.add('Scenic views');
          break;
        case 'Park':
          _category = 'Park';
          break;
        case 'Other':
          _category = 'Other';
          break;
      }
    });
    field.didChange(_category);
  }

  void _toggleSpotTag(String tag, bool selected) {
    setState(() {
      if (selected) {
        _tags.add(tag);
      } else {
        _tags.remove(tag);
      }
      if (tag == 'Open 24/7') {
        _open24Hours = selected;
        if (!selected) {
          _openingTime ??= const TimeOfDay(hour: 8, minute: 0);
          _closingTime ??= const TimeOfDay(hour: 22, minute: 0);
        }
      }
      if (tag == 'Under ₱150') {
        _price = selected ? 'Under ₱150' : 'Free';
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pin your spot location on the map first.'),
        ),
      );
      await _pickSpotLocation();
      return;
    }
    if (_category == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Choose a spot category.')));
      return;
    }
    if (!_open24Hours && (_openingTime == null || _closingTime == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose the opening and closing times.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final previous = widget.spot;
      var photoUrls = _removeExistingPhoto
          ? <String>[]
          : [...?previous?.photoUrls];
      if (_photo != null) {
        try {
          final photoUrl = await const CloudinaryImageUploader().upload(
            File(_photo!.path),
            folder: 'tambayan_ph/spots',
          );
          photoUrls = [photoUrl];
        } catch (error) {
          // freebuff fixed this
          final saveWithoutPhoto = await _confirmSaveWithoutPhoto(
            friendlyErrorMessage(
              error,
              fallback: 'The photo could not be uploaded. Please try again.',
            ),
          );
          if (!saveWithoutPhoto) return;
        }
      }
      final spot = Spot(
        id: previous?.id ?? '',
        name: _name.text.trim(),
        category: _category!,
        description: _description.text.trim(),
        address: _address.text.trim(),
        hours: _hoursValue()!,
        priceRange: _price,
        ownerId: previous?.ownerId ?? '',
        status: previous?.status ?? 'active',
        visibility: _visibility,
        inviteToken: _visibility == 'secret'
            ? (_inviteToken ?? _newInviteToken())
            : null,
        tags: _tags.toList(),
        vibeStatus: previous?.vibeStatus,
        photoUrls: photoUrls,
        latitude: _latitude,
        longitude: _longitude,
      );
      final savedId = await ref
          .read(spotRepositoryProvider)
          .save(spot, id: previous?.id);
      if (!mounted) return;
      if (previous == null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => SpotSuccessScreen(spot: spot.copyWith(id: savedId)),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: const Text('Spot updated.')));
      Navigator.of(context).pop(true);
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not save spot. ${friendlyErrorMessage(error, fallback: 'Please try again.')}',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmSaveWithoutPhoto(String reason) async {
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Photo could not be uploaded'),
            content: Text(
              '$reason\n\nYou can still save the spot without the photo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Go back'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save without photo'),
              ),
            ],
          ),
        ) ??
        false;
  }

  String _newInviteToken() => base64Url
      .encode(List<int>.generate(32, (_) => Random.secure().nextInt(256)))
      .replaceAll('=', '');

  @override
  Widget build(BuildContext context) {
    const categories = [
      ('Study Hub', 'Study Hub'),
      ('Kanto Eats', 'Cafe'),
      ('Live music', 'Other'),
      ('Scenic view', 'Park'),
      ('Cafe', 'Cafe'),
      ('Park', 'Park'),
      ('Other', 'Other'),
    ];
    final hasSpotPhoto =
        _photo != null ||
        (!_removeExistingPhoto && (widget.spot?.photoUrls.isNotEmpty ?? false));
    final locationText = _latitude == null || _longitude == null
        ? 'No location pinned yet'
        : _address.text.trim().isEmpty
        ? '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
        : _address.text.trim();

    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: AppColors.mapText,
                        backgroundColor: AppColors.mapCard,
                        side: const BorderSide(color: AppColors.mapPrimaryTint),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.arrow_back, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.spot == null
                              ? 'Tell us about your spot'
                              : 'Edit spot',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mapText,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.spot == null
                              ? '2 of 2 · $locationText'
                              : locationText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.mapSubtext,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _choosingLocation ? null : _pickSpotLocation,
                        icon: const Icon(Icons.map_outlined, size: 17),
                        label: Text(
                          _latitude == null
                              ? 'Pin location'
                              : 'Change location',
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.mapPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 34),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const _FieldHeading('Spot name *'),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _name,
                      maxLength: 40,
                      // freebuff fixed this
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'e.g. Kape sa Kanto',
                        counterText: '',
                      ),
                      validator: _nameRule,
                      textCapitalization: TextCapitalization.words,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 11),
                      child: Text(
                        '${_name.text.length}/40 · Keep it short — max 40 characters.',
                        style: const TextStyle(
                          color: AppColors.mapSubtext,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    FormField<String>(
                      initialValue: _category,
                      // freebuff fixed this
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) =>
                          value == null ? 'Choose a category.' : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldHeading('Category · choose one'),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final chipWidth = (constraints.maxWidth - 16) / 3;
                              return Wrap(
                                alignment: WrapAlignment.start,
                                spacing: 8,
                                runSpacing: 7,
                                children: categories.map((choice) {
                                  final selected =
                                      _selectedCategoryChoice == choice.$1;
                                  return SizedBox(
                                    width: chipWidth,
                                    height: 40,
                                    child: ChoiceChip(
                                      label: SizedBox(
                                        width: chipWidth - 20,
                                        child: Text(
                                          choice.$1,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      selected: selected,
                                      onSelected: _saving
                                          ? null
                                          : (_) => _selectCategory(
                                              choice.$1,
                                              field,
                                            ),
                                      showCheckmark: false,
                                      padding: EdgeInsets.zero,
                                      backgroundColor: AppColors.mapCard,
                                      selectedColor: AppColors.mapSecondaryTint,
                                      side: BorderSide(
                                        color: selected
                                            ? AppColors.mapPrimary
                                            : AppColors.mapPrimaryTint,
                                      ),
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? AppColors.mapPrimary
                                            : AppColors.mapText,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          if (field.errorText != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 5, left: 8),
                              child: Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 19),
                    const _FieldHeading('Tags · choose what fits'),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final chipWidth = (constraints.maxWidth - 16) / 3;
                        return Wrap(
                          alignment: WrapAlignment.start,
                          spacing: 8,
                          runSpacing: 7,
                          children: _spotTags.map((tag) {
                            final selected = _tags.contains(tag);
                            return SizedBox(
                              width: chipWidth,
                              height: 40,
                              child: FilterChip(
                                label: SizedBox(
                                  width: chipWidth - 20,
                                  child: Text(
                                    tag,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                selected: selected,
                                onSelected: _saving
                                    ? null
                                    : (value) => _toggleSpotTag(tag, value),
                                showCheckmark: false,
                                padding: EdgeInsets.zero,
                                backgroundColor: AppColors.mapCard,
                                selectedColor: AppColors.mapPrimaryTint,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.mapPrimary
                                      : AppColors.mapPrimaryTint,
                                ),
                                labelStyle: TextStyle(
                                  color: selected
                                      ? AppColors.mapPrimary
                                      : AppColors.mapText,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 19),
                    FormField<String>(
                      // freebuff fixed this
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (_) =>
                          !_open24Hours &&
                              (_openingTime == null || _closingTime == null)
                          ? 'Choose opening and closing times.'
                          : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldHeading('Opening hours · daily'),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _saving || _open24Hours
                                ? null
                                : () async {
                                    await _chooseTime(opening: true);
                                    if (_openingTime != null && mounted) {
                                      await _chooseTime(opening: false);
                                    }
                                    field.didChange(_hoursValue());
                                  },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.mapCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.mapPrimaryTint,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _open24Hours
                                          ? 'Open 24 hours'
                                          : _openingTime == null ||
                                                _closingTime == null
                                          ? 'Choose opening hours'
                                          : '${_openingTime!.format(context)}–${_closingTime!.format(context)}',
                                      style: TextStyle(
                                        color:
                                            _openingTime == null &&
                                                !_open24Hours
                                            ? AppColors.mapSubtext
                                            : AppColors.mapText,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.schedule_outlined,
                                    size: 19,
                                    color: AppColors.mapPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (field.errorText != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 5, left: 8),
                              child: Text(
                                field.errorText!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    Row(
                      children: [
                        const _FieldHeading('Photo · optional'),
                        const Spacer(),
                        Text(
                          hasSpotPhoto ? '1/1' : '0/1',
                          style: const TextStyle(
                            color: AppColors.mapSubtext,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (hasSpotPhoto) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image(
                          image: _photo != null
                              ? FileImage(File(_photo!.path))
                              : NetworkImage(widget.spot!.photoUrls.first),
                          width: double.infinity,
                          height: 170,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 80,
                            color: AppColors.mapPrimaryTint,
                            alignment: Alignment.center,
                            child: const Text('Photo preview unavailable'),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton.icon(
                              onPressed: _saving ? null : _chooseSpotPhoto,
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Replace photo'),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                    _photo = null;
                                    _removeExistingPhoto = true;
                                  }),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove'),
                          ),
                        ],
                      ),
                    ] else
                      InkWell(
                        onTap: _saving ? null : _chooseSpotPhoto,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.mapCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.mapPrimaryTint,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 19,
                                color: AppColors.mapPrimary,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Add one photo',
                                style: TextStyle(
                                  color: AppColors.mapPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    ExpansionTile(
                      initiallyExpanded: _moreDetailsExpanded,
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: const Text(
                        'More details',
                        style: TextStyle(
                          color: AppColors.mapText,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      onExpansionChanged: (value) =>
                          setState(() => _moreDetailsExpanded = value),
                      children: [
                        TextFormField(
                          controller: _description,
                          maxLength: 300,
                          maxLines: 3,
                          // freebuff fixed this
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            labelText: 'Description (optional)',
                            hintText: 'What makes this place special?',
                          ),
                          validator: _descriptionRule,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _price,
                          decoration: const InputDecoration(
                            labelText: 'Price range',
                          ),
                          items: _prices
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _price = value;
                              if (value == 'Under ₱150') {
                                _tags.add('Under ₱150');
                              } else {
                                _tags.remove('Under ₱150');
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _FieldHeading('Who can see this spot?'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _VisibilityChoice(
                            selected: _visibility == 'public',
                            icon: Icons.public,
                            label: 'Public',
                            onTap: _saving
                                ? null
                                : () => setState(() => _visibility = 'public'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _VisibilityChoice(
                            selected: _visibility == 'secret',
                            icon: Icons.lock_outline,
                            label: 'Secret hideout',
                            secret: true,
                            onTap: _saving
                                ? null
                                : () => setState(() => _visibility = 'secret'),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        _visibility == 'secret'
                            ? 'Only people with your invite link can see this spot.'
                            : 'Visible to everyone. Share your favorite spots!',
                        style: TextStyle(
                          color: _visibility == 'secret'
                              ? const Color(0xFF7359B8)
                              : AppColors.mapSubtext,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    iconAlignment: IconAlignment.end,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_forward, size: 19),
                    label: Text(
                      _saving
                          ? 'Saving…'
                          : widget.spot == null
                          ? _visibility == 'secret'
                                ? 'Save private hideout'
                                : 'Share public spot'
                          : 'Save changes',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldHeading extends StatelessWidget {
  const _FieldHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: AppColors.mapText,
      fontSize: 13,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _VisibilityChoice extends StatelessWidget {
  const _VisibilityChoice({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
    this.secret = false,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool secret;

  @override
  Widget build(BuildContext context) {
    final accent = secret ? const Color(0xFF7359B8) : AppColors.mapPrimary;
    final tint = secret ? AppColors.mapTertiaryTint : AppColors.mapPrimaryTint;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: selected ? tint : AppColors.mapCard,
          border: Border.all(
            color: selected ? accent : AppColors.mapPrimaryTint,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? accent : AppColors.mapText,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
