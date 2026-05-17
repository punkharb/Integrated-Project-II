import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

const double _phoneWidth = 390;
const double _phoneHeight = 844;
const double _bezel = 14;
const double _radius = 44;
const double _outerRadius = _radius + 6;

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
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        if (!_shouldFrame(size)) return child;

        final outerW = _phoneWidth + _bezel * 2;
        final outerH = _phoneHeight + _bezel * 2;
        final scaleH = (size.height - 16) / outerH;
        final scaleW = (size.width - 16) / outerW;
        final raw = scaleH < scaleW ? scaleH : scaleW;
        final s = raw.clamp(0.5, 3.0);
        final w = outerW * s;
        final h = outerH * s;

        return ColoredBox(
          color: const Color(0xFF1F1F1F),
          child: Center(
            child: SizedBox(
              width: w,
              height: h,
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: outerW,
                  height: outerH,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(_outerRadius),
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
                          viewPadding: EdgeInsets.zero,
                          viewInsets: EdgeInsets.zero,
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
          ),
        );
      },
    );
  }
}
