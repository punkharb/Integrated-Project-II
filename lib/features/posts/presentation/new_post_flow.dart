import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../ai_estimator/presentation/estimate_button.dart';
import '../../eco/domain/eco_impact.dart';
import '../domain/post_status.dart';
import 'market_insight_provider.dart';
import 'new_post_controller.dart';
import 'post_providers.dart';

const _categoryOptions = <_Cat>[
  _Cat('plumbing', 'Plumbing'),
  _Cat('roofing', 'Roofing & Masonry'),
  _Cat('hvac', 'HVAC'),
  _Cat('alterations', 'Alterations & Tailoring'),
  _Cat('electrical', 'Electrical'),
  _Cat('tablet', 'Tablet'),
  _Cat('laptop', 'Laptop'),
  _Cat('computer', 'Computer'),
  _Cat('bicycle', 'Bicycle'),
  _Cat('kitchen_major', 'Major Kitchen Appliances'),
  _Cat('truck', 'Truck'),
  _Cat('laundry', 'Laundry Appliances'),
  _Cat('scooter', 'Scooter'),
  _Cat('audio', 'Audio'),
  _Cat('phone', 'Phone'),
  _Cat('motorcycle', 'Motorcycle'),
  _Cat('car', 'Car'),
  _Cat('bag', 'Bag'),
  _Cat('shoe', 'Shoe'),
  _Cat('gaming', 'Gaming Consoles'),
  _Cat('kitchen_small', 'Small Kitchen Appliances'),
];

class _Cat {
  final String id;
  final String label;
  const _Cat(this.id, this.label);
}

class NewPostFlow extends ConsumerStatefulWidget {
  const NewPostFlow({super.key});

  @override
  ConsumerState<NewPostFlow> createState() => _NewPostFlowState();
}

class _NewPostFlowState extends ConsumerState<NewPostFlow> {
  int _step = 1;

  void _go(int next) {
    if (next < 1) {
      context.pop();
      return;
    }
    if (next > 4) return;
    setState(() => _step = next);
  }

  Future<void> _publish() async {
    final biometric = ref.read(biometricServiceProvider);
    final available = await biometric.isAvailable();
    if (available) {
      final res = await biometric.confirm(reason: 'Confirm to publish');
      if (!res.ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(res.message ?? 'Cancelled')));
        return;
      }
    }
    final err = await ref.read(newPostControllerProvider.notifier).submit();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(newPostControllerProvider);
    final stepLabel = switch (_step) {
      1 => 'Photos',
      2 => 'Details',
      3 => 'Price',
      _ => 'Review',
    };

    Widget body;
    Widget footer;
    switch (_step) {
      case 1:
        body = _PhotosStep();
        footer = StepFooter(
          primaryLabel: 'Continue',
          onPrimary: s.hasPhotos ? () => _go(2) : null,
        );
      case 2:
        body = _DetailsStep();
        footer = StepFooter(
          primaryLabel: 'Continue',
          onPrimary: s.detailsValid && s.city.trim().isNotEmpty
              ? () => _go(3)
              : null,
          onBack: () => _go(1),
        );
      case 3:
        body = _PriceStep();
        footer = StepFooter(
          primaryLabel: 'Continue',
          onPrimary: s.priceValid ? () => _go(4) : null,
          onBack: () => _go(2),
        );
      case 4:
      default:
        body = _ReviewStep();
        footer = StepFooter(
          primaryLabel: s.submitting ? 'Publishing…' : 'Publish post',
          primaryColor: AppColors.accent,
          busy: s.submitting,
          onPrimary: s.readyToSubmit ? _publish : null,
          onBack: () => _go(3),
        );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: NewPostAppBar(onBack: () => _go(_step - 1)),
      bottomNavigationBar: footer,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            StepProgressHeader(step: _step, total: 4, label: stepLabel),
            Expanded(child: SingleChildScrollView(child: body)),
          ],
        ),
      ),
    );
  }
}

class _PhotosStep extends ConsumerWidget {
  Future<void> _pick(WidgetRef ref) async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 75);
    final remaining = 6 - ref.read(newPostControllerProvider).photoBytes.length;
    for (final f in files.take(remaining)) {
      final bytes = await f.readAsBytes();
      ref.read(newPostControllerProvider.notifier).addPhoto(bytes);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(newPostControllerProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "Show what you're selling",
            style: GoogleFonts.instrumentSerif(
              fontSize: 36,
              height: 38 / 36,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add 2-6 photos. Close-ups of the damage help mechanics quote accurately.',
            style: AppTypography.bodyM.copyWith(
              color: const Color(0xFF424843),
              height: 24 / 14,
            ),
          ),
          const SizedBox(height: 32),
          _PhotoSlot(
            index: 0,
            large: true,
            bytes: s.photoBytes.isEmpty ? null : s.photoBytes.first,
            onAdd: () => _pick(ref),
            onRemove: () =>
                ref.read(newPostControllerProvider.notifier).removePhoto(0),
          ),
          const SizedBox(height: 16),
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: List.generate(2, (col) {
                final idx = 1 + row * 2 + col;
                final bytes = idx < s.photoBytes.length
                    ? s.photoBytes[idx]
                    : null;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: col == 1 ? 16 : 0),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: _PhotoSlot(
                        index: idx,
                        large: false,
                        bytes: bytes,
                        onAdd: () => _pick(ref),
                        onRemove: () => ref
                            .read(newPostControllerProvider.notifier)
                            .removePhoto(idx),
                      ),
                    ),
                  ),
                );
              }),
            ),
            if (row == 0) const SizedBox(height: 16),
          ],
          const SizedBox(height: 32),
          _AiTipBox(),
        ],
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.index,
    required this.large,
    required this.bytes,
    required this.onAdd,
    required this.onRemove,
  });

  final int index;
  final bool large;
  final Uint8List? bytes;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (bytes != null) {
      return SizedBox(
        width: double.infinity,
        height: large ? 256.5 : double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(bytes!, fit: BoxFit.cover),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, color: Colors.white, size: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: onAdd,
      child: Container(
        width: double.infinity,
        height: large ? 256.5 : double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC1C8C2),
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: large
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add,
                      color: AppColors.primaryOn,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Main Photo',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              )
            : const Center(
                child: Icon(Icons.add, size: 18, color: Color(0xFFC1C8C2)),
              ),
      ),
    );
  }
}

class _AiTipBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final jakarta = GoogleFonts.plusJakartaSans;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEBE8DD)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D032416),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      padding: const EdgeInsets.all(17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFF984627), size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TIP FROM THE AI ESTIMATOR',
                  style: jakarta(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: const Color(0xFF984627),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'A photo of the damaged part (port, screen, mechanism) increases quote accuracy by ~35%.',
                  style: jakarta(
                    fontSize: 16,
                    height: 24 / 16,
                    color: const Color(0xFF1C1C15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsStep extends ConsumerStatefulWidget {
  @override
  ConsumerState<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends ConsumerState<_DetailsStep> {
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _city;

  @override
  void initState() {
    super.initState();
    final s = ref.read(newPostControllerProvider);
    _title = TextEditingController(text: s.title);
    _desc = TextEditingController(text: s.description);
    _city = TextEditingController(text: s.city);
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(newPostControllerProvider);
    final ctrl = ref.read(newPostControllerProvider.notifier);
    final jakarta = GoogleFonts.plusJakartaSans;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'The details',
            style: GoogleFonts.instrumentSerif(
              fontSize: 36,
              height: 38 / 36,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell the community and experts about your item to get accurate quotes.',
            style: jakarta(
              fontSize: 14,
              height: 24 / 14,
              color: const Color(0xFF424843),
            ),
          ),
          const SizedBox(height: 32),
          const SectionLabel('Tag'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _TagButton(
                  label: 'I want to sell',
                  selected: s.category == PostCategory.sell,
                  onTap: () => ctrl.setCategory(PostCategory.sell),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TagButton(
                  label: 'I need it fixed',
                  selected: s.category == PostCategory.repair,
                  onTap: () => ctrl.setCategory(PostCategory.repair),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const SectionLabel('Category'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: _categoryOptions
                .map(
                  (c) => _CategoryChip(
                    label: c.label,
                    selected: s.tagId == c.id,
                    onTap: () => ctrl.setTagId(c.id),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 32),
          const SectionLabel('Title'),
          const SizedBox(height: 8),
          _BigInput(
            controller: _title,
            hint: "iPhone 12 — cracked screen, touch still works",
            onChanged: ctrl.setTitle,
          ),
          const SizedBox(height: 32),
          const SectionLabel('Description'),
          const SizedBox(height: 8),
          _BigInput(
            controller: _desc,
            hint: 'Dropped it on tile…',
            onChanged: ctrl.setDescription,
            maxLines: 5,
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_desc.text.length} / 500 characters',
              style: jakarta(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF424843),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const SectionLabel('City'),
          const SizedBox(height: 8),
          _BigInput(controller: _city, hint: 'London', onChanged: ctrl.setCity),
        ],
      ),
    );
  }
}

class _TagButton extends StatelessWidget {
  const _TagButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFE5E7EB),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? AppColors.primaryOn : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFE5E7EB),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              color: selected ? AppColors.primaryOn : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _BigInput extends StatelessWidget {
  const _BigInput({
    required this.controller,
    required this.hint,
    this.onChanged,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final jakarta = GoogleFonts.plusJakartaSans;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: maxLines,
      minLines: maxLines > 1 ? 3 : 1,
      style: jakarta(
        fontSize: 16,
        height: 24 / 16,
        color: const Color(0xFF1C1C15),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: jakarta(fontSize: 16, color: const Color(0xFF424843)),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.all(17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFC1C8C2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFC1C8C2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _PriceStep extends ConsumerStatefulWidget {
  @override
  ConsumerState<_PriceStep> createState() => _PriceStepState();
}

class _PriceStepState extends ConsumerState<_PriceStep> {
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final s = ref.read(newPostControllerProvider);
    _price = TextEditingController(
      text: s.priceMax > 0 ? s.priceMax.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(newPostControllerProvider);
    final ctrl = ref.read(newPostControllerProvider.notifier);
    final jakarta = GoogleFonts.plusJakartaSans;
    final caslon = GoogleFonts.libreCaslonText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Set your asking price',
            style: GoogleFonts.instrumentSerif(
              fontSize: 36,
              height: 38 / 36,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Determine the value for your refurbished item based on community trends.',
            style: jakarta(
              fontSize: 16,
              height: 24 / 16,
              color: const Color(0xFF424843),
            ),
          ),
          const SizedBox(height: 32),
          const FieldLabel('Asking price'),
          const SizedBox(height: 15),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC1C8C2)),
              boxShadow: AppColors.cardShadow,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Text(
                  '\$',
                  style: caslon(
                    fontSize: 32,
                    height: 40 / 32,
                    color: const Color(0xFF032416),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final n = double.tryParse(v) ?? 0;
                      ctrl.setPriceMin(n);
                      ctrl.setPriceMax(n);
                    },
                    style: caslon(
                      fontSize: 32,
                      height: 40 / 32,
                      color: const Color(0xFF032416),
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                      hintText: '0',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _MarketInsightBox(tagId: s.tagId),
          const SizedBox(height: 32),
          EstimateButton(
            firstPhoto: s.photoBytes.isEmpty ? null : s.photoBytes.first,
            onEstimate: (min, max) {
              ctrl.setPriceMin(min);
              ctrl.setPriceMax(max);
              _price.text = max.toStringAsFixed(0);
            },
          ),
          const SizedBox(height: 24),
          _EcoImpactCard(tagId: s.tagId),
        ],
      ),
    );
  }
}

class _MarketInsightBox extends ConsumerWidget {
  const _MarketInsightBox({required this.tagId});
  final String tagId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jakarta = GoogleFonts.plusJakartaSans;
    final insight = ref.watch(marketInsightProvider(tagId));
    final data = insight.asData?.value ?? MarketInsight.empty;
    final hasData = data.sampleCount > 0;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFD4E7D7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1A28382D)),
      ),
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.insights, size: 18, color: Color(0xFF3A4B3F)),
          const SizedBox(width: 12),
          Expanded(
            child: hasData
                ? RichText(
                    text: TextSpan(
                      style: jakarta(
                        fontSize: 14,
                        height: 22.75 / 14,
                        color: const Color(0xFF3A4B3F),
                      ),
                      children: [
                        const TextSpan(
                          text: 'Comparable items sold recently for ',
                        ),
                        TextSpan(
                          text:
                              '\$${data.min.toStringAsFixed(0)}–\$${data.max.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF3A4B3F),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' (across ${data.sampleCount} completed posts).',
                        ),
                      ],
                    ),
                  )
                : Text(
                    tagId.isEmpty
                        ? 'Pick a category on step 2 to see comparable prices.'
                        : 'No comparable sales yet for this category.',
                    style: jakarta(
                      fontSize: 14,
                      height: 22.75 / 14,
                      color: const Color(0xFF3A4B3F),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EcoImpactCard extends StatelessWidget {
  const _EcoImpactCard({required this.tagId});
  final String tagId;

  @override
  Widget build(BuildContext context) {
    final jakarta = GoogleFonts.plusJakartaSans;
    final caslon = GoogleFonts.libreCaslonText;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC1C8C2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D032416),
            offset: Offset(0, 4),
            blurRadius: 20,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(25, 41, 25, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco, color: Color(0xFF244535), size: 33),
              const SizedBox(width: 12),
              Text(
                'Eco-Impact',
                style: caslon(
                  fontSize: 24,
                  height: 32 / 24,
                  color: const Color(0xFF032416),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          RichText(
            text: TextSpan(
              style: jakarta(
                fontSize: 18,
                height: 28 / 18,
                color: const Color(0xFF1C1C15),
              ),
              children: [
                const TextSpan(text: 'This saves about '),
                TextSpan(
                  text: '≈ ${ecoCo2For(tagId).toStringAsFixed(0)} kg CO₂e',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF984627),
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Counted as a "second life" — the buyer skips a new build. This transaction adds to your personal eco score after the sale completes.',
            style: jakarta(
              fontSize: 14,
              height: 22.75 / 14,
              color: const Color(0xFF424843),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewStep extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(newPostControllerProvider);
    final jakarta = GoogleFonts.plusJakartaSans;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Looks good?',
            style: GoogleFonts.instrumentSerif(
              fontSize: 36,
              height: 38 / 36,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Review your post details before listing it in the community market.',
            style: jakarta(
              fontSize: 16,
              height: 24 / 16,
              color: const Color(0xFF424843),
            ),
          ),
          const SizedBox(height: 32),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: const Color(0x4DC1C8C2)),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D032416),
                    offset: Offset(0, 4),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 1.05,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: const Color(0xFFF1EEE3),
                          child: s.photoBytes.isNotEmpty
                              ? Image.memory(
                                  s.photoBytes.first,
                                  fit: BoxFit.cover,
                                )
                              : (s.uploadedUrls.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: s.uploadedUrls.first,
                                        fit: BoxFit.cover,
                                      )
                                    : const SizedBox.shrink()),
                        ),
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tagOverlay,
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  s.category == PostCategory.sell
                                      ? Icons.sell
                                      : Icons.build,
                                  size: 10,
                                  color: s.category == PostCategory.sell
                                      ? AppColors.primary
                                      : AppColors.accent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  s.category == PostCategory.sell
                                      ? 'FOR SALE'
                                      : 'FOR REPAIR',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: s.category == PostCategory.sell
                                        ? AppColors.primary
                                        : AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                s.title,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  height: 24 / 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1C1C15),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.priceMax > 0
                                  ? '\$${s.priceMax.toStringAsFixed(0)}'
                                  : '',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(height: 1, color: const Color(0x4DC1C8C2)),
                        const SizedBox(height: 16),
                        Text(
                          'DESCRIPTION',
                          style: jakarta(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: const Color(0xFF424843),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.description,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            height: 24 / 16,
                            color: const Color(0xFF1C1C15),
                          ),
                        ),
                        if (s.city.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'CITY',
                            style: jakarta(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: const Color(0xFF424843),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.city,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              color: const Color(0xFF1C1C15),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (kIsWeb) ...[
            const SizedBox(height: 16),
            Text(
              'On web we skip biometric — your password protects this action.',
              style: AppTypography.bodyS,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
