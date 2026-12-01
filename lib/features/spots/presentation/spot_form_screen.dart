import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';

const _categories = ['Cafe', 'Study Hub', 'Food', 'Park', 'Other'];
const _prices = ['Free', 'Under ₱150', '₱150–₱300', '₱300+'];

class SpotFormScreen extends ConsumerStatefulWidget {
  const SpotFormScreen({super.key, this.spot});
  final Spot? spot;

  @override
  ConsumerState<SpotFormScreen> createState() => _SpotFormScreenState();
}

class _SpotFormScreenState extends ConsumerState<SpotFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _hours;
  late String? _category;
  late String _price;
  bool _saving = false;
  bool _locating = false;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    final spot = widget.spot;
    _name = TextEditingController(text: spot?.name);
    _description = TextEditingController(text: spot?.description);
    _address = TextEditingController(text: spot?.address);
    _hours = TextEditingController(
      text: spot?.hours == 'Hours not set' ? '' : spot?.hours,
    );
    _category = _categories.contains(spot?.category) ? spot?.category : null;
    _latitude = spot?.latitude;
    _longitude = spot?.longitude;
    _price = _prices.contains(spot?.priceRange)
        ? spot!.priceRange
        : _prices.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _hours.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;
  String? _nameRule(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter a spot name.';
    if (text.length < 3 || text.length > 50) return 'Use 3 to 50 characters.';
    return null;
  }

  String? _descriptionRule(String? value) => (value?.trim().length ?? 0) > 300
      ? 'Keep it under 300 characters.'
      : null;
  String? _addressRule(String? value) => (value?.trim().length ?? 0) > 100
      ? 'Keep it under 100 characters.'
      : null;

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Allow location access to pin this spot.');
      }
      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Current location added to the spot.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not get location: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final previous = widget.spot;
      final spot = Spot(
        id: previous?.id ?? '',
        name: _name.text.trim(),
        category: _category!,
        description: _description.text.trim(),
        address: _address.text.trim(),
        hours: _hours.text.trim(),
        priceRange: _price,
        ownerId: previous?.ownerId ?? '',
        status: previous?.status ?? 'active',
        visibility: previous?.visibility ?? 'public',
        latitude: _latitude,
        longitude: _longitude,
      );
      await ref.read(spotRepositoryProvider).save(spot, id: previous?.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(previous == null ? 'Spot shared!' : 'Spot updated.'),
        ),
      );
      Navigator.of(context).pop(true);
    } on FirebaseException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not save spot: ${error.message ?? error.code}',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save spot: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.spot == null ? 'Add a spot' : 'Edit spot'),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Tell us about your spot',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text('Help your people find their next tambayan.'),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Spot name *',
              hintText: 'e.g. Kape sa Kanto',
            ),
            validator: _nameRule,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category *'),
            validator: (value) => value == null ? 'Choose a category.' : null,
            items: _categories
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            maxLength: 300,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'What makes this place special?',
            ),
            validator: _descriptionRule,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _address,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Address or landmark',
              hintText: 'Street, barangay, or nearby landmark',
            ),
            validator: _addressRule,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _locating ? null : _useCurrentLocation,
            icon: _locating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(
              _latitude == null
                  ? 'Add current location (optional)'
                  : 'Location pinned · ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _hours,
            decoration: const InputDecoration(
              labelText: 'Hours *',
              hintText: 'e.g. Daily, 9 AM–10 PM',
            ),
            validator: _required,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _price,
            decoration: const InputDecoration(labelText: 'Price range'),
            items: _prices
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _price = value);
            },
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            label: Text(
              _saving
                  ? 'Saving…'
                  : widget.spot == null
                  ? 'Share spot'
                  : 'Save changes',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              backgroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    ),
  );
}
