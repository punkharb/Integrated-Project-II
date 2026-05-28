// Shared helpers for screen widget tests.
//
// `setPhoneSurface` reshapes the test viewport to a phone-sized canvas so
// Figma-fidelity layouts don't trigger RenderFlex overflows on the default
// 800×600 test surface.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void setPhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.reset();
  });
}
