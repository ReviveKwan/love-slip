import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/providers/providers.dart';
import '../../services/widget_sync.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).valueOrNull;
    final partner = ref.watch(partnerProvider);
    final repo = ref.watch(coupleRepositoryProvider);
    final push = repo.pushEnabled;

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.sand,
                child: Text(me?.mood.emoji ?? '🙂'),
              ),
              title: Text(me?.nickname ?? ''),
              subtitle: Text(partner == null ? '尚未配对' : '已与 ${partner.nickname} 配对'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('新信件提醒（本地开关）'),
                  subtitle: const Text('接 Firebase / FCM 后可真机推送'),
                  value: push,
                  onChanged: (v) async {
                    await repo.setPushEnabled(v);
                    ref.invalidate(coupleRepositoryProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(v ? '已开启提醒偏好' : '已关闭提醒偏好')),
                      );
                    }
                  },
                ),
                ListTile(
                  title: const Text('刷新桌面组件'),
                  trailing: const Icon(Icons.widgets_outlined),
                  onTap: () async {
                    await ref.read(sessionProvider.notifier).refresh();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已请求刷新组件')),
                      );
                    }
                  },
                ),
                if (partner != null)
                  ListTile(
                    title: const Text('切换到另一半账号（本机演示）'),
                    subtitle: const Text('方便同一手机测双方信件与组件'),
                    trailing: const Icon(Icons.swap_horiz),
                    onTap: () async {
                      await ref.read(sessionProvider.notifier).switchToPartner();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已切换会话')),
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('用户协议'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal/agreement'),
                ),
                ListTile(
                  title: const Text('隐私政策'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal/privacy'),
                ),
                ListTile(
                  title: const Text('上架清单'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/legal/store'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (me?.spaceId != null)
            OutlinedButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('解除配对？'),
                    content: const Text('会清掉本机空间关系（演示数据）。'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('取消'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('解除'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(sessionProvider.notifier).unpair();
                  if (context.mounted) context.go('/pair');
                }
              },
              child: const Text('解除配对'),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              await ref.read(sessionProvider.notifier).signOut();
              if (context.mounted) context.go('/login');
            },
            child: const Text('退出登录', style: TextStyle(color: AppTheme.rose)),
          ),
          const SizedBox(height: 8),
          Text(
            '组件 ID：${WidgetSync.androidName} / ${WidgetSync.iosName}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.brown.shade300),
          ),
        ],
      ),
    );
  }
}
