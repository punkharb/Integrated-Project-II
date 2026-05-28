import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/post.dart';
import '../domain/post_repository.dart';
import '../domain/post_status.dart';
import 'post_providers.dart';

const _categoryOptions = <_Cat>[
  _Cat('phone', 'Phone'),
  _Cat('tablet', 'Tablet'),
  _Cat('laptop', 'Laptop'),
  _Cat('computer', 'Computer'),
  _Cat('audio', 'Audio'),
  _Cat('gaming', 'Gaming'),
  _Cat('bicycle', 'Bicycle'),
  _Cat('scooter', 'Scooter'),
  _Cat('motorcycle', 'Motorcycle'),
  _Cat('car', 'Car'),
  _Cat('truck', 'Truck'),
  _Cat('kitchen_major', 'Major Kitchen'),
  _Cat('kitchen_small', 'Small Kitchen'),
  _Cat('laundry', 'Laundry'),
  _Cat('plumbing', 'Plumbing'),
  _Cat('electrical', 'Electrical'),
  _Cat('hvac', 'HVAC'),
  _Cat('roofing', 'Roofing'),
  _Cat('alterations', 'Alterations'),
  _Cat('bag', 'Bag'),
  _Cat('shoe', 'Shoe'),
];

class _Cat {
  final String id;
  final String label;
  const _Cat(this.id, this.label);
}

class EditPostScreen extends ConsumerStatefulWidget {
  const EditPostScreen({super.key, required this.postId});
  final String postId;

  @override
  ConsumerState<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends ConsumerState<EditPostScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _city = TextEditingController();
  final _price = TextEditingController();
  PostCategory _category = PostCategory.repair;
  String _tagId = '';
  bool _busy = false;
  bool _seeded = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _city.dispose();
    _price.dispose();
    super.dispose();
  }

  void _seed(Post p) {
    if (_seeded) return;
    _seeded = true;
    _title.text = p.title;
    _desc.text = p.description;
    _city.text = p.city;
    final priceMid = p.priceMin == p.priceMax
        ? p.priceMax
        : ((p.priceMin + p.priceMax) / 2).roundToDouble();
    if (priceMid > 0) _price.text = priceMid.toStringAsFixed(0);
    _category = p.category;
    _tagId = p.tagId;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final price = double.tryParse(_price.text) ?? 0;
    if (_title.text.trim().isEmpty ||
        _desc.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        price <= 0) {
      setState(() {
        _busy = false;
        _error = 'Fill in every field';
      });
      return;
    }
    final res = await ref
        .read(postRepositoryProvider)
        .updatePost(
          widget.postId,
          NewPostDraft(
            title: _title.text.trim(),
            description: _desc.text.trim(),
            category: _category,
            tagId: _tagId,
            photos: const [],
            priceMin: price,
            priceMax: price,
            city: _city.text.trim(),
          ),
        );
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => context.pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = ref.watch(postByIdProvider(widget.postId));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: NewPostAppBar(onBack: () => context.pop()),
      bottomNavigationBar: StepFooter(
        primaryLabel: 'Save changes',
        busy: _busy,
        onPrimary: _save,
        onBack: () => context.pop(),
      ),
      body: stream.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyError(e))),
        data: (p) {
          if (p == null) return const Center(child: Text('Post not found'));
          _seed(p);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit post',
                  style: GoogleFonts.instrumentSerif(
                    fontSize: 36,
                    height: 38 / 36,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Changes go live immediately. Photos cannot be changed here yet.',
                  style: AppTypography.bodyM,
                ),
                const SizedBox(height: 24),
                const SectionLabel('Tag'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _TagButton(
                        label: 'I want to sell',
                        selected: _category == PostCategory.sell,
                        onTap: () =>
                            setState(() => _category = PostCategory.sell),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TagButton(
                        label: 'I need it fixed',
                        selected: _category == PostCategory.repair,
                        onTap: () =>
                            setState(() => _category = PostCategory.repair),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionLabel('Category'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: _categoryOptions
                      .map(
                        (c) => _Chip(
                          label: c.label,
                          selected: _tagId == c.id,
                          onTap: () => setState(() => _tagId = c.id),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 24),
                LabeledTextField(label: 'Title', controller: _title),
                const SizedBox(height: 16),
                LabeledTextField(
                  label: 'Description',
                  controller: _desc,
                  maxLines: 5,
                  minLines: 3,
                ),
                const SizedBox(height: 16),
                LabeledTextField(label: 'City', controller: _city),
                const SizedBox(height: 16),
                LabeledTextField(
                  label: 'Price (\$)',
                  controller: _price,
                  keyboardType: TextInputType.number,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AppTypography.bodyM.copyWith(color: AppColors.error),
                  ),
                ],
              ],
            ),
          );
        },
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

class _Chip extends StatelessWidget {
  const _Chip({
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
