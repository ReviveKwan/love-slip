import 'package:home_widget/home_widget.dart';
import 'package:flutter/foundation.dart';

import '../core/models/models.dart';

/// Syncs couple state into iOS/Android home widgets (~1/3 screen medium).
class WidgetSync {
  static const androidName = 'LoveSlipWidgetProvider';
  static const iosName = 'LoveSlipWidget';
  static const appGroupId = 'group.com.loveslip.shared';

  static Future<void> init() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (e) {
      debugPrint('HomeWidget setAppGroupId: $e');
    }
  }

  static Future<void> sync({
    required AppUser me,
    AppUser? partner,
    CoupleSpace? space,
    Letter? latestFromPartner,
  }) async {
    final days = space?.daysTogether ?? 0;
    final partnerName = partner?.nickname ?? '等待另一半';
    final moodEmoji = partner?.mood.emoji ?? '💌';
    final moodLabel = partner?.mood.label ?? '尚未配对';
    final snippet = latestFromPartner?.body ??
        (space == null ? '创建或加入你们的空间' : '还没有新信件，写一封吧');
    final preview = snippet.length > 48 ? '${snippet.substring(0, 48)}…' : snippet;

    try {
      await HomeWidget.saveWidgetData<String>('partnerName', partnerName);
      await HomeWidget.saveWidgetData<String>('moodEmoji', moodEmoji);
      await HomeWidget.saveWidgetData<String>('moodLabel', moodLabel);
      await HomeWidget.saveWidgetData<String>('letterPreview', preview);
      await HomeWidget.saveWidgetData<int>('daysTogether', days);
      await HomeWidget.saveWidgetData<String>('meName', me.nickname);
      await HomeWidget.updateWidget(
        name: androidName,
        androidName: androidName,
        iOSName: iosName,
        qualifiedAndroidName: 'com.loveslip.love_slip.$androidName',
      );
    } catch (e) {
      debugPrint('WidgetSync failed: $e');
    }
  }
}
