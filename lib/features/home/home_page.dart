import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/models/models.dart';
import '../../core/providers/providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider).valueOrNull;
    final partner = ref.watch(partnerProvider);
    final space = ref.watch(spaceProvider);
    final letters = ref.watch(lettersProvider);
    Letter? latestFromPartner;
    if (partner != null) {
      for (final l in letters) {
        if (l.fromUserId == partner.id) {
          latestFromPartner = l;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Love Slip')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38BDF8), Color(0xFFFB7185)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partner == null ? '一个人的甲板' : '${me?.nickname} ❤️ ${partner.nickname}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  space == null
                      ? '还没有空间'
                      : '在一起第 ${space.daysTogether} 天 · 邀请码 ${space.inviteCode}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _AvatarBubble(
                      name: me?.nickname ?? '我',
                      mood: me?.mood ?? Mood.calm,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('⛵', style: TextStyle(fontSize: 28)),
                    ),
                    _AvatarBubble(
                      name: partner?.nickname ?? '？',
                      mood: partner?.mood ?? Mood.calm,
                      empty: partner == null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '对方心情',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Text(
                partner?.mood.emoji ?? '💤',
                style: const TextStyle(fontSize: 32),
              ),
              title: Text(partner?.mood.label ?? '等待配对'),
              subtitle: Text(
                latestFromPartner?.body ?? '还没有新信件',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '我的心情',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: Mood.values.map((m) {
              final selected = me?.mood == m;
              return ChoiceChip(
                label: Text('${m.emoji} ${m.label}'),
                selected: selected,
                selectedColor: AppTheme.sand,
                onSelected: (_) =>
                    ref.read(sessionProvider.notifier).setMood(m),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text(
            '桌面组件预览（约 1/3 屏）',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          const _WidgetPreviewCard(),
          const SizedBox(height: 8),
          Text(
            '把组件加到主屏幕后，写信或改心情会自动刷新。系统可能节流刷新频率。',
            style: TextStyle(fontSize: 12, color: Colors.brown.shade400),
          ),
        ],
      ),
    );
  }
}

class _AvatarBubble extends StatelessWidget {
  const _AvatarBubble({
    required this.name,
    required this.mood,
    this.empty = false,
  });

  final String name;
  final Mood mood;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: empty ? Colors.white24 : Colors.white,
          child: Text(
            empty ? '?' : mood.emoji,
            style: const TextStyle(fontSize: 24),
          ),
        ),
        const SizedBox(height: 6),
        Text(name, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }
}

class _WidgetPreviewCard extends ConsumerWidget {
  const _WidgetPreviewCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = ref.watch(partnerProvider);
    final space = ref.watch(spaceProvider);
    final letters = ref.watch(lettersProvider);
    String preview = '还没有新信件，写一封吧';
    if (partner != null) {
      for (final l in letters) {
        if (l.fromUserId == partner.id) {
          preview = l.body;
          break;
        }
      }
    }
    return AspectRatio(
      aspectRatio: 2.2,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFED7AA)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(partner?.mood.emoji ?? '💌', style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    partner?.nickname ?? '等待另一半',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                Text(
                  'D${space?.daysTogether ?? 0}',
                  style: const TextStyle(
                    color: AppTheme.rose,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.brown.shade600, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
