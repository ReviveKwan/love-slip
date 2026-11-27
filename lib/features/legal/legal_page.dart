import 'package:flutter/material.dart';

class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final doc = _docs[type] ?? _docs['privacy']!;
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Text(
            doc.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '更新日期：${doc.updatedAt}',
            style: TextStyle(color: Colors.brown.shade400, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ...doc.sections.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(s.$2, style: const TextStyle(height: 1.55)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Doc {
  const _Doc(this.title, this.updatedAt, this.sections);
  final String title;
  final String updatedAt;
  final List<(String, String)> sections;
}

const _docs = <String, _Doc>{
  'agreement': _Doc('用户协议', '2026-11-27', [
    (
      '一、服务说明',
      'Love Slip 为情侣提供配对空间、信件与心情同步、桌面小组件等功能。使用本应用即表示你同意本协议。'
    ),
    (
      '二、账号与配对',
      '请妥善保管邀请码。不得利用本服务骚扰他人或传播违法内容。演示模式下数据仅存本机。'
    ),
    (
      '三、知识产权',
      '应用界面、文案与品牌元素归运营方所有，未经许可不得用于商业用途。'
    ),
    (
      '四、免责声明',
      '因设备、系统小组件刷新策略或网络原因导致的同步延迟，我们会尽力优化但不保证实时。'
    ),
  ]),
  'privacy': _Doc('隐私政策', '2026-11-27', [
    (
      '一、我们收集的信息',
      '昵称、配对关系、信件内容、心情状态、以及设备上为刷新桌面组件所需的本地缓存。接 Firebase 后可能包含账号标识与推送令牌。'
    ),
    (
      '二、使用目的',
      '用于提供双人空间、信件同步、组件展示与服务改进。'
    ),
    (
      '三、存储与共享',
      'MVP 默认本地存储。接入云端后数据将存放于你配置的 Firebase/自建服务。我们不会出售个人信息。'
    ),
    (
      '四、你的权利',
      '可退出登录、解除配对。如需删除数据，可通过应用内联系方式申请。'
    ),
  ]),
  'store': _Doc('上架与内测清单', '2026-11-27', [
    (
      'App Store',
      '1) Apple Developer 账号\n2) 应用图标与截图（含桌面组件）\n3) 隐私营养标签\n4) 若使用第三方登录需 Sign in with Apple\n5) TestFlight 内测'
    ),
    (
      'Google Play',
      '1) Play Console 账号\n2) Data safety 表单\n3) 目标 API 级别\n4) 内部测试轨道\n5) 组件截图'
    ),
    (
      'Firebase 接入（推荐上架前完成）',
      '1) 创建 Firebase 项目并添加 iOS/Android App\n2) 配置 google-services.json / GoogleService-Info.plist\n3) 启用 Auth、Firestore、FCM\n4) 将 Local CoupleRepository 替换为云端实现'
    ),
    (
      '组件注意',
      'iOS 需配置 App Group：group.com.loveslip.shared；Android 已注册 LoveSlipWidgetProvider。真机添加「中号/4x2」组件以接近 1/3 屏。'
    ),
  ]),
};
