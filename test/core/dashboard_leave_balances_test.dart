import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:malomati/core/constants/constants.dart';
import 'package:malomati/core/managers/dashboard_leave_balances.dart';

void main() {
  late Box box;

  setUp(() async {
    Hive.init('./.dart_tool/test_hive_permission');
    box = await Hive.openBox(
        'permission_hours_test_${DateTime.now().microsecondsSinceEpoch}');
  });

  tearDown(() async {
    await box.clear();
    await box.close();
  });

  group('DashboardLeaveBalances.canUseShortLeave', () {
    test('disabled when permission hours are under 30 minutes', () {
      final balances = DashboardLeaveBalances()..permissionHours = 0.49;
      expect(balances.canUseShortLeave, isFalse);
    });

    test('enabled when permission hours are at least 30 minutes', () {
      final balances = DashboardLeaveBalances()..permissionHours = 0.5;
      expect(balances.canUseShortLeave, isTrue);
    });
  });

  group('DashboardLeaveBalances.parsePermissionHours', () {
    test('parses num and string accruals', () {
      expect(DashboardLeaveBalances.parsePermissionHours(1.5), 1.5);
      expect(DashboardLeaveBalances.parsePermissionHours(2), 2);
      expect(DashboardLeaveBalances.parsePermissionHours('0.5'), 0.5);
      expect(DashboardLeaveBalances.parsePermissionHours(null), 0);
    });
  });

  group('DashboardLeaveBalances cache', () {
    test('loadCached uses last persisted permission hours', () {
      box.put(lastPermissionHours, 1.5);
      final balances = DashboardLeaveBalances();
      balances.loadCached(box);
      expect(balances.permissionHours, 1.5);
      expect(balances.canUseShortLeave, isTrue);
    });

    test('update persists permission hours and ignores later cache load', () {
      final balances = DashboardLeaveBalances();
      balances.update(
        annual: '0 days',
        sick: '0 days',
        permission: '2 hours',
        permissionHours: 2,
        box: box,
      );
      expect(box.get(lastPermissionHours), 2);

      box.put(lastPermissionHours, 0.2);
      balances.loadCached(box);
      expect(balances.permissionHours, 2);
    });
  });
}
