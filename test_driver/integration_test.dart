// Driver harness for running integration_test/ targets on a web browser via
// `flutter drive`. `flutter test -d chrome` does not support integration tests
// on web; the supported path is `flutter drive --driver test_driver/...
// --target integration_test/...` against a chromedriver on port 4444.
//
// This file is intentionally the canonical one-liner the Flutter team ships
// for web integration runs — it just forwards to integrationDriver().

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
