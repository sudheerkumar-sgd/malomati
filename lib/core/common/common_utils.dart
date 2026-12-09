import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:app_version_update/app_version_update.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:malomati/config/constant_config.dart';
import 'package:malomati/config/flavor_config.dart';
import 'package:malomati/core/common/common.dart';
import 'package:malomati/core/common/log.dart';
import 'package:malomati/domain/entities/name_id_entity.dart';
import 'package:malomati/presentation/ui/widgets/update_dialog_widget.dart';
import 'package:malomati/res/drawables/drawable_assets.dart';
import 'package:map_launcher/map_launcher.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mime/mime.dart';

import '../../data/model/leave_type_list_model.dart';

Future<void> openMapsSheet(
    BuildContext context, String title, double lat, double lang) async {
  try {
    final availableMaps = await MapLauncher.installedMaps;
    if (availableMaps.length > 1) {
      if (context.mounted) {
        showModalBottomSheet(
          context: context,
          builder: (BuildContext context) {
            return SafeArea(
              child: SingleChildScrollView(
                child: Wrap(
                  children: <Widget>[
                    for (var map in availableMaps)
                      Container(
                        padding: const EdgeInsets.only(top: 15),
                        child: ListTile(
                          onTap: () => map.showMarker(
                            coords: Coords(lat, lang),
                            title: title,
                          ),
                          title: Text(map.mapName),
                          leading: SvgPicture.asset(
                            map.icon,
                            height: 30.0,
                            width: 30.0,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      }
    } else {
      await availableMaps.first.showMarker(
        coords: Coords(lat, lang),
        title: title,
      );
    }
  } catch (e) {
    printLog(message: e.toString());
  }
}

Future<void> launchMapUrl(
    BuildContext context, String title, double lat, double long) async {
  final availableMaps = await MapLauncher.installedMaps;
  await availableMaps.first.showMarker(
    coords: Coords(lat, long),
    title: title,
  );
}

callNumber(BuildContext context, String number) async {
  final result = await launchUrl(Uri.parse("tel://$number"));
  if (result == false && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Center(child: Text('could_not_launch_this_app')),
    ));
  }
}

sendEmail(BuildContext context, String email) async {
  final result =
      await launchUrl(Uri.parse("mailto:${Uri.encodeComponent(email)}"));
  if (result == false && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Center(child: Text('could_not_launch_this_app')),
    ));
  }
}

launchAppUrl(String appId) {
  if (Platform.isAndroid || Platform.isIOS) {
    final url = Uri.parse(
      Platform.isAndroid
          ? "market://details?id=$appId"
          : "https://apps.apple.com/app/id$appId",
    );
    launchUrl(
      url,
      mode: LaunchMode.externalApplication,
    );
  }
}

double distance(double lat1, double lon1, double lat2, double lon2) {
  const R = 6371;
  final dLat = deg2rad(lat2 - lat1);
  final dLon = deg2rad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(deg2rad(lat1)) * cos(deg2rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  final d = R * c;
  return d;
}

double deg2rad(deg) {
  return deg * (pi / 180);
}

Map<String, dynamic> getDepartmentByLocation(double lat, double long) {
  Map<String, dynamic> departmentsLocation = {};
  for (var departments in departmentsLocations) {
    var departmentDistance = distance(
            double.parse(departments['latitude'] as String),
            double.parse(departments['longitude'] as String),
            lat,
            long) *
        1000;
    if (departmentDistance <= (departments['radius'] as int)) {
      departmentsLocation = departments;
      break;
    }
  }
  return departmentsLocation;
}

String getCurrentDateByformat(String format) {
  return DateFormat(format).format(DateTime.now());
}

String getDateByformat(String format, DateTime dateTime) {
  try {
    return dateTime.year == 0 ? '' : DateFormat(format).format(dateTime);
  } catch (error) {
    return '';
  }
}

DateTime getDateTimeByString(String format, String date) {
  try {
    return DateFormat(format).parse(date);
  } catch (error) {
    return DateTime(0);
  }
}

/// Returns the periodic timer so callers can cancel it in [dispose].
Timer startTimer(
    {required Duration duration, required void Function() callback}) {
  return Timer.periodic(duration, (Timer t) => callback());
}

int daysBetween(DateTime from, DateTime to) {
  return (to.difference(from).inSeconds);
}

int getDays(DateTime from, DateTime to) {
  return getHours(from, to) ~/ 24;
}

int getHours(DateTime from, DateTime to) {
  return daysBetween(from, to) ~/ (60 * 60);
}

int getMinutes(DateTime from, DateTime to) {
  return daysBetween(from, to) ~/ (60);
}

String getHoursMinutesFormat(DateTime from, DateTime to) {
  var minutes = getMinutes(from, to);
  return '${minutes ~/ 60}.${minutes % 60} hrs';
}

String getRemainingHoursMinutesFormat(DateTime from, DateTime to) {
  var minutes = 480 - getMinutes(from, to);
  if (minutes < 1) {
    return '0';
  }
  return '${(minutes ~/ 60)}.${minutes % 60} hrs';
}

List<NameIdEntity> getDropDownYesNo(BuildContext context) {
  return [
    NameIdEntity('Y', context.string.yes),
    NameIdEntity('N', context.string.no)
  ];
}

List<NameIdEntity> getSalaryTypes(BuildContext context) {
  return [
    NameIdEntity('D', context.string.detailedSalary),
    NameIdEntity('N', context.string.noSalary),
    NameIdEntity('Y', context.string.totalSalary)
  ];
}

void logout(BuildContext context) {
  FirebaseMessaging.instance
      .unsubscribeFromTopic(context.userDB.get(userNameKey, defaultValue: 'a'));
  context.userDB.delete(isGuestKey);
  context.userDB.delete(oracleLoginIdKey);
  context.userDB.delete(userFullNameUsKey);
  context.userDB.delete(userFullNameArKey);
  context.userDB.delete(isMaangerKey);
  context.userDB.delete(favoriteKey);
  context.userDB.delete(locationAccessDepartments);
  context.userDB.delete(lastPermissionHours);
  Phoenix.rebirth(context);
}

bool isImage(String path) {
  final mimeType = lookupMimeType(path);

  return mimeType?.startsWith('image/') ?? false;
}

bool isPdf(String path) {
  final mimeType = lookupMimeType(path);

  return mimeType?.startsWith('application/pdf') ?? false;
}

double getTopSafeAreaHeight(BuildContext context) {
  printLog(message: '${MediaQuery.of(context).padding.top}');
  return MediaQuery.of(context).padding.top;
}

Size getScrrenSize(BuildContext context) {
  printLog(message: '${MediaQuery.of(context).size}');
  return MediaQuery.of(context).size;
}

Map<String, dynamic> getFCMMessageData(
    {required String to,
    required String title,
    required String body,
    String type = '',
    String imageUrl = '',
    String audioUrl = '',
    String notificationId = ''}) {
  return {
    "message": {
      "topic": to,
      "notification": {"title": title, "body": body, "image": imageUrl},
      "android": {
        "notification": {
          "sound": "default",
          "click_action": "FLUTTER_NOTIFICATION_CLICK"
        }
      },
      "data": {
        "type": type,
        "title": title,
        "body": body,
        "image": imageUrl,
        "audio_url": audioUrl,
        "click_action": "FLUTTER_NOTIFICATION_CLICK"
      }
    },
  };
}

String getLeavesApproverFCMBodyText(
    String prefix, String leaveName, String fromDate, String toDate) {
  return '$prefix has applied for $leaveName Request from $fromDate to $toDate';
}

String getWeatherIcon(int weatherCode) {
  switch (weatherCode) {
    case 2 || 3:
      return DrawableAssets.icCloudy; //Cloudy
    //case 45&&48: return DrawableAssets.bgWeather;//Foggy
    case 61 || 63 || 65 || 66 || 67:
      return DrawableAssets.icRain; //Rain
    case 95 || 96 || 99:
      return DrawableAssets.icStorm; //Thunderstorm
    default:
      return DrawableAssets.icSun;
  }
}

String getArabicName(String name) {
  if (isLocalEn) return name;
  String arabicName = name;
  switch (name.toLowerCase()) {
    case 'confirmed':
      {
        arabicName = 'مؤكد';
      }
    case 'planned':
      {
        arabicName = 'مخطط';
      }
    case 'annual leave':
      {
        arabicName = 'الاجازة الدوريه';
      }
    case 'paid leave':
      {
        arabicName = 'اجازه مدفوعه';
      }
    case 'submitted date':
      {
        arabicName = 'تاريخ التقديم';
      }
    case 'absence status':
      {
        arabicName = 'حالة الغياب';
      }
    case 'absence type':
      {
        arabicName = 'نوع الغياب';
      }
    case 'absence category':
      {
        arabicName = 'فئة الغياب';
      }
    case 'date start':
      {
        arabicName = 'تاريخ البدء';
      }
    case 'date end':
      {
        arabicName = 'تاريخ الانتهاء';
      }
    case 'days':
      {
        arabicName = 'الايام';
      }
    case 'start time':
      {
        arabicName = 'وقت البدء';
      }
    case 'end time':
      {
        arabicName = 'وقت الإنتهاء';
      }
    case 'time start':
      {
        arabicName = 'وقت البدء';
      }
    case 'time end':
      {
        arabicName = 'وقت الانتهاء';
      }
    case 'hours':
      {
        arabicName = 'ساعات';
      }
    case 'attachement':
      {
        arabicName = 'المرفقات';
      }
    default:
      {
        final leaveTypeJson = ConstantConfig().leaveTypes;
        final list =
            LeaveTypeListModel.fromJson(leaveTypeJson).toleaveTypeList();
        final leaveType = list.leaveTypeList
            .where((element) => element.name == name)
            .toList();
        if (leaveType.isNotEmpty) arabicName = leaveType[0].nameAr ?? name;
      }
  }
  return arabicName;
}

bool isStringArabic(String text) {
  final RegExp arabic = RegExp(r'[\u0621-\u064A]+');
  if (arabic.hasMatch(text.trim())) return true;
  return false;
}

String getFontNameByString(String text) {
  return isStringArabic(text) ? fontFamilyAR : fontFamilyEN;
}

void checkIsUpdateAvailabe(BuildContext context) {
  if (FlavorConfig.isDevelopment()) return;
  AppVersionUpdate.checkForUpdates().then((data) {
    if (data.canUpdate == true && context.mounted) {
      showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return const UpdateDialogWidget();
          });
    }
  }).catchError((Object e) {
    printLog(message: 'checkIsUpdateAvailabe: $e');
  });
}

String minutesToHHmm(int minutes) {
  final hours = minutes ~/ 60;
  final mins = minutes % 60;

  return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
}

bool isRamdanMonth() {
  var date = DateTime.now().day;
  var month = DateTime.now().month;
  return (date > 18 && month == 2) || (date < 21 && month == 3);
}

/// Summer window: all of July through 28 Aug (inclusive).
bool isSummerMonth([DateTime? at]) {
  final now = at ?? DateTime.now();
  return (now.month == 8 && now.year == 2026);
}

// void initWorkmanagerTask(Duration duration) {
//   Workmanager().registerOneOffTask(
//     'workhours-notification-task',
//     'workhoursNotification',
//     initialDelay: duration,
//   );
// }

Duration getWorkingHours([DateTime? at, String departmentId = '']) {
  final now = at ?? DateTime.now();
  if (now.weekday == DateTime.friday) {
    return const Duration(hours: 4, minutes: 30);
  }
  final useSummer = (departmentId == '63' && isSummerMonth(now));
  return Duration(hours: useSummer ? 7 : 8);
}

TimeOfDay getWorkingEndTime([DateTime? at, String departmentId = '']) {
  final now = at ?? DateTime.now();
  if (now.weekday == DateTime.friday) {
    return const TimeOfDay(hour: 12, minute: 30);
  }
  final useSummer = (departmentId == '63' && isSummerMonth(now));
  return TimeOfDay(hour: useSummer ? 15 : 16, minute: 0);
}
