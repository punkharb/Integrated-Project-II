import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

// Figma 35:546-580 profile icon selection palette.
const _kAvatarSelectedBg = Color(0xFFD9E6D5);
const _kAvatarSelectedBorder = Color(0xFF244535);
const _kAvatarUnselectedBorder = Color(0xFFE5E7EB);
const _kPreviewShadow = [
  BoxShadow(
    color: Color(0x1A000000), // rgba(0,0,0,0.1)
    offset: Offset(0, 10),
    blurRadius: 15,
    spreadRadius: -3,
  ),
  BoxShadow(
    color: Color(0x1A000000),
    offset: Offset(0, 4),
    blurRadius: 6,
    spreadRadius: -4,
  ),
];

class AvatarIcon {
  const AvatarIcon({required this.id, required this.icon, required this.label});
  final String id;
  final IconData icon;
  final String label;
}

const kAvatarIcons = <AvatarIcon>[
  AvatarIcon(id: 'food', icon: Icons.restaurant, label: 'Food'),
  AvatarIcon(id: 'sun', icon: Icons.wb_sunny_outlined, label: 'Sunflower'),
  AvatarIcon(id: 'tree', icon: Icons.park_outlined, label: 'Evergreen'),
  AvatarIcon(id: 'pot', icon: Icons.local_florist_outlined, label: 'Plant'),
  AvatarIcon(id: 'clover', icon: Icons.spa_outlined, label: 'Clover'),
  AvatarIcon(id: 'rose', icon: Icons.filter_vintage_outlined, label: 'Rose'),
  AvatarIcon(id: 'cotton', icon: Icons.cloud_outlined, label: 'Cotton'),
  AvatarIcon(id: 'orchid', icon: Icons.eco_outlined, label: 'Orchid'),
  AvatarIcon(id: 'butterfly', icon: Icons.flutter_dash, label: 'Butterfly'),
  AvatarIcon(id: 'bee', icon: Icons.bug_report_outlined, label: 'Bumblebee'),
  AvatarIcon(id: 'cat', icon: Icons.pets, label: 'Cat'),
  AvatarIcon(id: 'dog', icon: Icons.cruelty_free_outlined, label: 'Dog'),
  AvatarIcon(id: 'tools', icon: Icons.build_outlined, label: 'Tools'),
  AvatarIcon(id: 'hammer', icon: Icons.handyman_outlined, label: 'Hammer'),
  AvatarIcon(id: 'music', icon: Icons.music_note_outlined, label: 'Music'),
  AvatarIcon(id: 'bike', icon: Icons.pedal_bike_outlined, label: 'Bicycle'),
];

class AvatarIconPicker extends StatelessWidget {
  const AvatarIconPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
  });

  final String selectedId;
  final ValueChanged<String> onSelected;

  AvatarIcon get _selected => kAvatarIcons.firstWhere(
    (a) => a.id == selectedId,
    orElse: () => kAvatarIcons.first,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              color: _kAvatarSelectedBg,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: _kAvatarSelectedBorder, width: 2),
              boxShadow: _kPreviewShadow,
            ),
            child: Center(
              child: Icon(
                _selected.icon,
                size: 64,
                color: _kAvatarSelectedBorder,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kAvatarIcons.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemBuilder: (_, i) {
            final a = kAvatarIcons[i];
            final on = a.id == selectedId;
            return Semantics(
              button: true,
              label: a.label,
              selected: on,
              child: Material(
                color: on ? _kAvatarSelectedBg : AppColors.surface,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: on ? _kAvatarSelectedBorder : _kAvatarUnselectedBorder,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.s),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.s),
                  onTap: () => onSelected(a.id),
                  child: Icon(
                    a.icon,
                    size: 22,
                    color: _kAvatarSelectedBorder,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
