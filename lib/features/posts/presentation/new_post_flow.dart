import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../ai_estimator/presentation/estimate_button.dart';
import '../domain/post_status.dart';
import 'new_post_controller.dart';
import 'post_providers.dart';

class NewPostFlow extends ConsumerStatefulWidget {
  const NewPostFlow({super.key});

  @override
  ConsumerState<NewPostFlow> createState() => _NewPostFlowState();
}

class _NewPostFlowState extends ConsumerState<NewPostFlow> {
  final _pc = PageController();
  int _step = 0;

  void _go(int step) {
    setState(() => _step = step);
    _pc.animateToPage(
      step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _confirmAndSubmit() async {
    final biometric = ref.read(biometricServiceProvider);
    final available = await biometric.isAvailable();
    if (available) {
      final res = await biometric.confirm(
        reason: 'Confirm to publish this post',
      );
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: ['Photos', 'Details', 'Price', 'Review'][_step],
        onBack: () {
          if (_step > 0) {
            _go(_step - 1);
          } else {
            context.pop();
          }
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.s,
              ),
              child: ProgressStepper(total: 4, current: _step),
            ),
            Expanded(
              child: PageView(
                controller: _pc,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _PhotosStep(onNext: () => _go(1)),
                  _DetailsStep(onNext: () => _go(2)),
                  _PriceStep(onNext: () => _go(3)),
                  _ReviewStep(onSubmit: _confirmAndSubmit),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotosStep extends ConsumerWidget {
  const _PhotosStep({required this.onNext});
  final VoidCallback onNext;

  Future<void> _pick(WidgetRef ref) async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 75);
    for (final f in files.take(
      5 - ref.read(newPostControllerProvider).photoBytes.length,
    )) {
      final bytes = await f.readAsBytes();
      ref.read(newPostControllerProvider.notifier).addPhoto(bytes);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(newPostControllerProvider);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add up to 5 photos', style: AppTypography.headingL),
          const SizedBox(height: AppSpacing.s),
          Text(
            'A good first photo doubles the chance of a quick match.',
            style: AppTypography.bodyM,
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount:
                  s.photoBytes.length + (s.photoBytes.length < 5 ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == s.photoBytes.length) {
                  return Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.m),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.m),
                      onTap: () => _pick(ref),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppColors.border,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.m),
                        ),
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  );
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.m),
                      child: Image.memory(s.photoBytes[i], fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => ref
                              .read(newPostControllerProvider.notifier)
                              .removePhoto(i),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          PrimaryButton(label: 'Next', onPressed: s.hasPhotos ? onNext : null),
        ],
      ),
    );
  }
}

class _DetailsStep extends ConsumerStatefulWidget {
  const _DetailsStep({required this.onNext});
  final VoidCallback onNext;

  @override
  ConsumerState<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends ConsumerState<_DetailsStep> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _city = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = ref.read(newPostControllerProvider);
    _title.text = s.title;
    _desc.text = s.description;
    _city.text = s.city;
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<PostCategory>(
            segments: const [
              ButtonSegment(value: PostCategory.repair, label: Text('Repair')),
              ButtonSegment(value: PostCategory.sell, label: Text('Sell')),
            ],
            selected: {s.category},
            onSelectionChanged: (set) => ctrl.setCategory(set.first),
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledTextField(
            label: 'Title',
            controller: _title,
            hint: 'Broken vacuum cleaner',
            onChanged: ctrl.setTitle,
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledTextField(
            label: 'Description',
            controller: _desc,
            maxLines: 5,
            minLines: 4,
            hint: 'What is wrong? Brand, age, what you tried…',
            onChanged: ctrl.setDescription,
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledTextField(
            label: 'City',
            controller: _city,
            hint: 'London',
            onChanged: ctrl.setCity,
          ),
          const SizedBox(height: AppSpacing.xxl),
          PrimaryButton(
            label: 'Next',
            onPressed: s.detailsValid && s.city.trim().isNotEmpty
                ? widget.onNext
                : null,
          ),
        ],
      ),
    );
  }
}

class _PriceStep extends ConsumerStatefulWidget {
  const _PriceStep({required this.onNext});
  final VoidCallback onNext;

  @override
  ConsumerState<_PriceStep> createState() => _PriceStepState();
}

class _PriceStepState extends ConsumerState<_PriceStep> {
  final _min = TextEditingController();
  final _max = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = ref.read(newPostControllerProvider);
    if (s.priceMin > 0) _min.text = s.priceMin.toStringAsFixed(0);
    if (s.priceMax > 0) _max.text = s.priceMax.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(newPostControllerProvider);
    final ctrl = ref.read(newPostControllerProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Set a price range', style: AppTypography.headingL),
          const SizedBox(height: AppSpacing.s),
          Text(
            'Or get an instant AI estimate from a photo.',
            style: AppTypography.bodyM,
          ),
          const SizedBox(height: AppSpacing.xl),
          EstimateButton(
            firstPhoto: s.photoBytes.isEmpty ? null : s.photoBytes.first,
            onEstimate: (min, max) {
              ctrl.setPriceMin(min);
              ctrl.setPriceMax(max);
              _min.text = min.toStringAsFixed(0);
              _max.text = max.toStringAsFixed(0);
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: LabeledTextField(
                  label: 'Min',
                  controller: _min,
                  keyboardType: TextInputType.number,
                  onChanged: (v) => ctrl.setPriceMin(double.tryParse(v) ?? 0),
                ),
              ),
              const SizedBox(width: AppSpacing.l),
              Expanded(
                child: LabeledTextField(
                  label: 'Max',
                  controller: _max,
                  keyboardType: TextInputType.number,
                  onChanged: (v) => ctrl.setPriceMax(double.tryParse(v) ?? 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          PrimaryButton(
            label: 'Next',
            onPressed: s.priceValid ? widget.onNext : null,
          ),
        ],
      ),
    );
  }
}

class _ReviewStep extends ConsumerWidget {
  const _ReviewStep({required this.onSubmit});
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(newPostControllerProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Review and publish', style: AppTypography.headingL),
          const SizedBox(height: AppSpacing.l),
          if (s.photoBytes.isNotEmpty)
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: s.photoBytes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.m),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.memory(s.photoBytes[i], fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.l),
          _kv('Type', s.category == PostCategory.sell ? 'Sell' : 'Repair'),
          _kv('Title', s.title),
          _kv('City', s.city),
          _kv(
            'Price',
            '\$${s.priceMin.toStringAsFixed(0)} – '
                '\$${s.priceMax.toStringAsFixed(0)}',
          ),
          const SizedBox(height: AppSpacing.l),
          Text(s.description, style: AppTypography.bodyM),
          const SizedBox(height: AppSpacing.xxl),
          if (kIsWeb)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.m),
              child: Text(
                'On web we skip biometric — your password protects this action.',
                style: AppTypography.bodyS,
              ),
            ),
          PrimaryButton(
            label: s.submitting ? 'Publishing…' : 'Confirm & Publish',
            loading: s.submitting,
            onPressed: s.readyToSubmit ? onSubmit : null,
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(width: 80, child: Text(k, style: AppTypography.label)),
        Expanded(child: Text(v, style: AppTypography.bodyL)),
      ],
    ),
  );
}
