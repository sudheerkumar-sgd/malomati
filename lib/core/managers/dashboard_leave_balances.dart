import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:malomati/core/constants/constants.dart';

/// Holds formatted dashboard leave balances for routes that cannot read [HomeBloc]
/// directly (e.g. [LeavesScreen]).
class DashboardLeaveBalances {
  static const double minShortLeaveHours = 0.5; // 30 minutes

  String annualLeaveBalance = '';
  String sickLeaveBalance = '';
  String permissionLeaveBalance = '';
  double permissionHours = 0;
  bool _permissionHoursFromApi = false;

  /// Short leave / permission punch requires at least 30 minutes balance.
  bool get canUseShortLeave => permissionHours >= minShortLeaveHours;

  /// Restores last known permission hours until dashboard API responds.
  void loadCached([Box? box]) {
    if (_permissionHoursFromApi) return;
    final store = box ?? Hive.box(appSettingsDb);
    permissionHours = parsePermissionHours(
      store.get(lastPermissionHours, defaultValue: 0),
    );
  }

  void update({
    required String annual,
    required String sick,
    required String permission,
    double? permissionHours,
    Box? box,
  }) {
    annualLeaveBalance = annual;
    sickLeaveBalance = sick;
    permissionLeaveBalance = permission;
    if (permissionHours != null) {
      this.permissionHours = permissionHours;
      _permissionHoursFromApi = true;
      final store = box ?? Hive.box(appSettingsDb);
      store.put(lastPermissionHours, permissionHours);
    }
  }

  static double parsePermissionHours(dynamic accrual) {
    if (accrual is num) return accrual.toDouble();
    return double.tryParse('$accrual') ?? 0;
  }
}
