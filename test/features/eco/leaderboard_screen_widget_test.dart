// Widget tests for LeaderboardScreen.
//
// Blocked: this screen is being refactored on a parallel stream
// (Stream B owns lib/features/eco/**).

@Tags(['skip-parallel-stream'])
@Skip('blocked on parallel stream — leaderboard_screen.dart is mid-refactor')
library;

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TODO: pump LeaderboardScreen with eco overrides', (
    tester,
  ) async {
    fail('enable when parallel stream merges');
  });
}
