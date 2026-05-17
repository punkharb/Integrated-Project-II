import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

const double _phoneWidth = 390;
const double _phoneHeight = 844;
const double _bezel = 14;
const double _radius = 44;

class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  bool _shouldFrame(Size size) {
    if (size.width < 700 || size.height < 600) return false;
    return kIsWeb || _isDesktop;
  }

  static bool get _isDesktop {
    if (kIsWeb) return false;
    return [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ].contains(defaultTargetPlatform);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (!_shouldFrame(size)) return child;

    final scaleH = (size.height - 32) / (_phoneHeight + _bezel * 2);
    final scaleW = (size.width - 32) / (_phoneWidth + _bezel * 2);
    final scale = scaleH < scaleW ? scaleH : scaleW;
    final s = scale.clamp(0.8, 2.4);

    return ColoredBox(
      color: const Color(0xFF1F1F1F),
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: Transform.scale(
            scale: s,
            child: Container(
              width: _phoneWidth + _bezel * 2,
              height: _phoneHeight + _bezel * 2,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(_radius + 6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x80000000),
                    blurRadius: 48,
                    spreadRadius: 6,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(_bezel),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_radius),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: const Size(_phoneWidth, _phoneHeight),
                    padding: EdgeInsets.zero,
                  ),
                  child: ColoredBox(
                    color: AppColors.background,
                    child: SizedBox(
                      width: _phoneWidth,
                      height: _phoneHeight,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
