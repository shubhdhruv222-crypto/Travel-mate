import 'package:flutter_test/flutter_test.dart';
import '../tool/check_domain.dart';

void main() {
  test(
    'planner, discovery and every catalogue package remain consistent',
    checkPlannerAndDiscovery,
  );
}
