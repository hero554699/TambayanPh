import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

@immutable
class MapFilterOptions {
  const MapFilterOptions({
    this.categories = const {},
    this.tags = const {},
    this.vibes = const {},
    this.maximumDistanceMeters = 5000,
    this.openNowOnly = false,
    this.under150Only = false,
  });

  final Set<String> categories;
  final Set<String> tags;
  final Set<String> vibes;
  final double maximumDistanceMeters;
  final bool openNowOnly;
  final bool under150Only;

  bool get isDefault =>
      categories.isEmpty &&
      tags.isEmpty &&
      vibes.isEmpty &&
      maximumDistanceMeters >= 4999 &&
      !openNowOnly &&
      !under150Only;

  MapFilterOptions copyWith({
    Set<String>? categories,
    Set<String>? tags,
    Set<String>? vibes,
    double? maximumDistanceMeters,
    bool? openNowOnly,
    bool? under150Only,
  }) => MapFilterOptions(
    categories: categories ?? this.categories,
    tags: tags ?? this.tags,
    vibes: vibes ?? this.vibes,
    maximumDistanceMeters: maximumDistanceMeters ?? this.maximumDistanceMeters,
    openNowOnly: openNowOnly ?? this.openNowOnly,
    under150Only: under150Only ?? this.under150Only,
  );
}

class MapFiltersScreen extends StatefulWidget {
  const MapFiltersScreen({
    super.key,
    required this.initialFilters,
    required this.countMatching,
  });

  final MapFilterOptions initialFilters;
  final int Function(MapFilterOptions) countMatching;

  @override
  State<MapFiltersScreen> createState() => _MapFiltersScreenState();
}

class _MapFiltersScreenState extends State<MapFiltersScreen> {
  late MapFilterOptions _filters = widget.initialFilters;

  void _toggle(
    Set<String> values,
    String value,
    void Function(Set<String>) set,
  ) {
    final next = {...values};
    if (!next.add(value)) next.remove(value);
    set(next);
  }

  void _reset() => setState(() => _filters = const MapFilterOptions());

  Widget _categoryChip(String category) => _FilterChip(
    label: category,
    selected: _filters.categories.contains(category),
    onTap: () => setState(
      () => _toggle(
        _filters.categories,
        category,
        (value) => _filters = _filters.copyWith(categories: value),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final count = widget.countMatching(_filters);
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 18, 4),
              child: Row(
                children: [
                  _RoundIconButton(
                    icon: Icons.close,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your kind of spot',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppColors.mapText,
                      ),
                    ),
                  ),
                  TextButton(onPressed: _reset, child: const Text('Reset')),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
                children: [
                  _SectionTitle('Category'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'Study Hub',
                        selected: _filters.categories.contains('Study Hub'),
                        onTap: () => setState(
                          () => _toggle(
                            _filters.categories,
                            'Study Hub',
                            (value) =>
                                _filters = _filters.copyWith(categories: value),
                          ),
                        ),
                      ),
                      _FilterChip(
                        label: 'Kanto Eats',
                        selected: _filters.categories.contains('Kanto Eats'),
                        onTap: () => setState(
                          () => _toggle(
                            _filters.categories,
                            'Kanto Eats',
                            (value) =>
                                _filters = _filters.copyWith(categories: value),
                          ),
                        ),
                      ),
                      _categoryChip('Park'),
                      _categoryChip('Cafe'),
                      _categoryChip('Other'),
                      _FilterChip(
                        label: 'Live music',
                        selected: _filters.tags.contains('Live music'),
                        onTap: () => setState(
                          () => _toggle(
                            _filters.tags,
                            'Live music',
                            (value) =>
                                _filters = _filters.copyWith(tags: value),
                          ),
                        ),
                      ),
                      _FilterChip(
                        label: 'Scenic views',
                        selected: _filters.tags.contains('Scenic views'),
                        onTap: () => setState(
                          () => _toggle(
                            _filters.tags,
                            'Scenic views',
                            (value) =>
                                _filters = _filters.copyWith(tags: value),
                          ),
                        ),
                      ),
                      const _FilterChip(
                        label: '🔒 Secret hideout',
                        selected: false,
                        onTap: null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Secret hideouts are for you and invited friends.',
                    style: TextStyle(fontSize: 12, color: AppColors.mapSubtext),
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle('Must-haves'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in const [
                        'Has outlets',
                        'Fast Wi-Fi',
                        'Pet-friendly',
                        'Chill & quiet',
                        'Other',
                      ])
                        _FilterChip(
                          label: tag,
                          selected: _filters.tags.contains(tag),
                          onTap: () => setState(
                            () => _toggle(
                              _filters.tags,
                              tag,
                              (value) =>
                                  _filters = _filters.copyWith(tags: value),
                            ),
                          ),
                        ),
                      _FilterChip(
                        label: 'Under ₱150',
                        selected: _filters.under150Only,
                        onTap: () => setState(
                          () => _filters = _filters.copyWith(
                            under150Only: !_filters.under150Only,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _SectionTitle('Vibe right now'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final vibe in const [
                        'Chill',
                        'Moderate',
                        'Packed',
                      ]) ...[
                        Expanded(
                          child: _VibeChoice(
                            vibe: vibe,
                            selected: _filters.vibes.contains(
                              vibe.toLowerCase(),
                            ),
                            onTap: () => setState(
                              () => _toggle(
                                _filters.vibes,
                                vibe.toLowerCase(),
                                (value) =>
                                    _filters = _filters.copyWith(vibes: value),
                              ),
                            ),
                          ),
                        ),
                        if (vibe != 'Packed') const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: _SectionTitle('Distance')),
                      Text(
                        _distanceLabel(_filters.maximumDistanceMeters),
                        style: const TextStyle(
                          color: AppColors.mapPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    min: 250,
                    max: 5000,
                    divisions: 19,
                    value: _filters.maximumDistanceMeters.clamp(250, 5000),
                    activeColor: AppColors.mapPrimaryTint,
                    thumbColor: AppColors.mapPrimary,
                    onChanged: (value) => setState(
                      () => _filters = _filters.copyWith(
                        maximumDistanceMeters: value,
                      ),
                    ),
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '250 m',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.mapSubtext,
                        ),
                      ),
                      Text(
                        '5 km',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.mapSubtext,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.mapPrimary,
                    title: const Text(
                      'Open now only',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'Find places that are open right now.',
                    ),
                    value: _filters.openNowOnly,
                    onChanged: (value) => setState(
                      () => _filters = _filters.copyWith(openNowOnly: value),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(_filters),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward),
                label: Text('Show $count spots'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mapPrimary,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _distanceLabel(double meters) => meters >= 1000
      ? 'Within ${(meters / 1000).toStringAsFixed(meters % 1000 == 0 ? 0 : 1)} km'
      : 'Within ${meters.round()} m';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: AppColors.mapText, fontWeight: FontWeight.w900),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: AppColors.mapText,
        side: const BorderSide(color: AppColors.mapPrimaryTint),
        shape: const CircleBorder(),
      ),
      child: Icon(icon, size: 20),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: onTap == null ? null : (_) => onTap!(),
    showCheckmark: selected,
    checkmarkColor: AppColors.mapPrimary,
    side: BorderSide(
      color: selected ? AppColors.mapPrimary : AppColors.mapPrimaryTint,
    ),
    backgroundColor: AppColors.mapCard,
    selectedColor: AppColors.mapPrimaryTint,
    labelStyle: TextStyle(
      color: selected ? AppColors.mapPrimary : AppColors.mapText,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _VibeChoice extends StatelessWidget {
  const _VibeChoice({
    required this.vibe,
    required this.selected,
    required this.onTap,
  });
  final String vibe;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final (background, foreground, dot) = switch (vibe) {
      'Chill' => (
        AppColors.vibeChillBackground,
        AppColors.vibeChillText,
        AppColors.vibeChillDot,
      ),
      'Moderate' => (
        AppColors.vibeModerateBackground,
        AppColors.vibeModerateText,
        AppColors.vibeModerateDot,
      ),
      _ => (
        AppColors.vibePackedBackground,
        AppColors.vibePackedText,
        AppColors.vibePackedDot,
      ),
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.mapCard,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
        side: BorderSide(
          color: selected ? AppColors.mapPrimary : AppColors.mapPrimaryTint,
          width: selected ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                vibe,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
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
