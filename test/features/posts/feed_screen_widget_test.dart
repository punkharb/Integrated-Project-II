// Widget tests for FeedScreen.
//
// Blocked: this screen is being refactored on a parallel stream
// (see Stream-A constraint in the QA task). Tests will be enabled
// in a follow-up once the refactor lands.

@Tags(['skip-parallel-stream'])
@Skip('blocked on parallel stream — feed_screen.dart is mid-refactor')
library;

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TODO: pump FeedScreen with overridden feedStreamProvider', (
    tester,
  ) async {
    fail('enable when parallel stream merges');
  });
}
