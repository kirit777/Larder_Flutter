import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/recipe_models.dart';

class MealReminderPayload {
  final String entryId;
  final String recipeId;
  final String recipeTitle;
  final String mealType;
  final String dateIso;
  final int servings;
  final bool isDirectReminder;

  const MealReminderPayload({
    required this.entryId,
    required this.recipeId,
    required this.recipeTitle,
    required this.mealType,
    required this.dateIso,
    required this.servings,
    required this.isDirectReminder,
  });

  String encode() => jsonEncode({
        'entryId': entryId,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'mealType': mealType,
        'dateIso': dateIso,
        'servings': servings,
        'isDirectReminder': isDirectReminder,
      });

  static MealReminderPayload? tryDecode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return MealReminderPayload(
        entryId: (map['entryId'] ?? '').toString(),
        recipeId: (map['recipeId'] ?? '').toString(),
        recipeTitle: (map['recipeTitle'] ?? 'Planned Meal').toString(),
        mealType: (map['mealType'] ?? 'Dinner').toString(),
        dateIso: (map['dateIso'] ?? '').toString(),
        servings: (map['servings'] as num?)?.toInt() ?? 4,
        isDirectReminder: map['isDirectReminder'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}

class MealReminderService {
  MealReminderService._();
  static final MealReminderService instance = MealReminderService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  MealReminderPayload? _pendingLaunchPayload;
  void Function(MealReminderPayload payload)? _onOpenReminder;

  Future<void> initialize({
    void Function(MealReminderPayload payload)? onOpenReminder,
  }) async {
    if (onOpenReminder != null) {
      _onOpenReminder = onOpenReminder;
    }
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _pendingLaunchPayload = MealReminderPayload.tryDecode(
          launchDetails?.notificationResponse?.payload,
        );
      }

      _initialized = true;
    } catch (_) {}
  }

  void setReminderHandler(void Function(MealReminderPayload payload) handler) {
    _onOpenReminder = handler;
    final pending = _pendingLaunchPayload;
    if (pending != null) {
      _pendingLaunchPayload = null;
      handler(pending);
    }
  }

  MealReminderPayload? consumePendingPayload() {
    final p = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    return p;
  }

  void _onNotificationResponse(NotificationResponse response) {
    final payload = MealReminderPayload.tryDecode(response.payload);
    if (payload == null) return;
    if (_onOpenReminder != null) {
      _onOpenReminder!(payload);
    } else {
      _pendingLaunchPayload = payload;
    }
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    try {
      await initialize();
      if (Platform.isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
        await androidPlugin?.requestExactAlarmsPermission();
      } else if (Platform.isIOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      } else if (Platform.isMacOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } catch (_) {}
  }

  /// Returns the scheduled (heads-up alert time, direct prep reminder time) for a meal slot.
  ({DateTime headsUp, DateTime directReminder}) computeScheduleTimes(
    MealPlanEntry entry,
  ) {
    final baseDate = DateTime.tryParse(entry.dateIso) ?? DateTime.now();
    final y = baseDate.year;
    final m = baseDate.month;
    final d = baseDate.day;

    switch (entry.mealType.toLowerCase()) {
      case 'breakfast':
        final prevDay = DateTime(y, m, d).subtract(const Duration(days: 1));
        return (
          headsUp: DateTime(prevDay.year, prevDay.month, prevDay.day, 19, 0),
          directReminder: DateTime(y, m, d, 7, 0),
        );
      case 'brunch':
        return (
          headsUp: DateTime(y, m, d, 8, 0),
          directReminder: DateTime(y, m, d, 9, 45),
        );
      case 'lunch':
        return (
          headsUp: DateTime(y, m, d, 8, 30),
          directReminder: DateTime(y, m, d, 11, 45),
        );
      default: // Dinner
        return (
          headsUp: DateTime(y, m, d, 14, 0),
          directReminder: DateTime(y, m, d, 18, 30),
        );
    }
  }

  String reminderSummaryLabel(MealPlanEntry entry) {
    switch (entry.mealType.toLowerCase()) {
      case 'breakfast':
        return 'Prev eve 7:00 PM · Day 7:00 AM';
      case 'brunch':
        return '8:00 AM · Prep 9:45 AM';
      case 'lunch':
        return '8:30 AM · Prep 11:45 AM';
      default:
        return '2:00 PM · Prep 6:30 PM';
    }
  }

  Future<void> syncMealPlanReminders({
    required List<MealPlanEntry> entries,
    required Recipe? Function(String recipeId) resolveRecipe,
  }) async {
    if (kIsWeb) return;
    try {
      await initialize();
      await _plugin.cancelAll();

      final now = DateTime.now();
      for (final entry in entries) {
        final recipe = resolveRecipe(entry.recipeId);
        final title = recipe?.title ?? 'Planned Meal';
        final times = computeScheduleTimes(entry);
        final baseId = (entry.id.hashCode & 0x3FFFFFF) * 2;

        // 1. Early Heads-Up Notification
        if (times.headsUp.isAfter(now)) {
          final payload = MealReminderPayload(
            entryId: entry.id,
            recipeId: entry.recipeId,
            recipeTitle: title,
            mealType: entry.mealType,
            dateIso: entry.dateIso,
            servings: entry.servings,
            isDirectReminder: false,
          ).encode();

          final headsUpTitle = entry.mealType.toLowerCase() == 'breakfast'
              ? 'Tomorrow\'s Breakfast: $title'
              : 'Today\'s ${entry.mealType}: $title';
          final headsUpBody = entry.mealType.toLowerCase() == 'breakfast'
              ? 'Check your ingredients tonight so morning cooking stays effortless.'
              : 'Planned for ${entry.servings} servings. Tap to review ingredients.';

          await _scheduleOne(
            id: baseId + 1,
            title: headsUpTitle,
            body: headsUpBody,
            localTime: times.headsUp,
            fullScreen: false,
            payload: payload,
          );
        }

        // 2. Direct Prep Reminder (Full-Screen Intent on Android / Time-Sensitive on iOS)
        if (times.directReminder.isAfter(now)) {
          final payload = MealReminderPayload(
            entryId: entry.id,
            recipeId: entry.recipeId,
            recipeTitle: title,
            mealType: entry.mealType,
            dateIso: entry.dateIso,
            servings: entry.servings,
            isDirectReminder: true,
          ).encode();

          await _scheduleOne(
            id: baseId + 2,
            title: 'Time to prep ${entry.mealType}: $title',
            body: 'Open Larder to start Guided Cooking for ${entry.servings} servings.',
            localTime: times.directReminder,
            fullScreen: true,
            payload: payload,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> snoozeReminder(
    MealReminderPayload original, {
    Duration delay = const Duration(minutes: 15),
  }) async {
    if (kIsWeb) return;
    try {
      await initialize();
      final fireAt = DateTime.now().add(delay);
      final id = (DateTime.now().millisecondsSinceEpoch % 100000) + 500000;
      await _scheduleOne(
        id: id,
        title: 'Reminder: ${original.mealType} · ${original.recipeTitle}',
        body: 'Snoozed reminder — tap to start cooking.',
        localTime: fireAt,
        fullScreen: true,
        payload: original.encode(),
      );
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<void> _scheduleOne({
    required int id,
    required String title,
    required String body,
    required DateTime localTime,
    required bool fullScreen,
    required String payload,
  }) async {
    final utc = localTime.toUtc();
    final tzDate = tz.TZDateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
    );

    final androidDetails = AndroidNotificationDetails(
      fullScreen ? 'larder_meal_direct_reminder' : 'larder_meal_headsup',
      fullScreen ? 'Meal Prep Reminders' : 'Meal Plan Heads-Up',
      channelDescription: fullScreen
          ? 'Full-screen cooking reminders right before planned meals'
          : 'Advance heads-up notifications for upcoming planned meals',
      importance: fullScreen ? Importance.max : Importance.high,
      priority: fullScreen ? Priority.max : Priority.high,
      fullScreenIntent: fullScreen,
      category: fullScreen
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    for (final mode in [
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ]) {
      try {
        await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: payload,
      );
        return;
      } catch (_) {}
    }
  }
}
