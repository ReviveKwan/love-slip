import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/providers/providers.dart';

class PairPage extends ConsumerStatefulWidget {
  const PairPage({super.key});

  @override
  ConsumerState<PairPage> createState() => _PairPageState();
}

class _PairPageState extends ConsumerState<PairPage> {
  final _codeCtrl = TextEditingController();
  final _partnerCtrl = TextEditingController(text: '小熊');
  String? _invite;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enterIfPaired());
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _partnerCtrl.dispose();
    super.dispose();
  }

  void _enterIfPaired() {
    final partner = ref.read(partnerProvider);
    if (partner != null && mounted) {
      context.go('/app');
    }
  }

  bool _isAlreadyPairedError(Object e) {
    final msg = e.toString();
    return msg.contains('已配对') || msg.contains('满员');
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final space = await ref.read(sessionProvider.notifier).createSpace();
      setState(() => _invite = space.inviteCode);
      if (space.isFull && mounted) context.go('/app');
    } catch (e) {
      if (_isAlreadyPairedError(e)) {
        if (mounted) context.go('/app');
        return;
      }
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).joinSpace(_codeCtrl.text);
      if (mounted) context.go('/app');
    } catch (e) {
      if (_isAlreadyPairedError(e)) {
        if (mounted) context.go('/app');
        return;
      }
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demoPair() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_invite == null) {
        await ref.read(sessionProvider.notifier).createSpace();
      }
      await ref
          .read(sessionProvider.notifier)
          .demoPair(_partnerCtrl.text.trim().isEmpty ? '小熊' : _partnerCtrl.text);
      if (mounted) context.go('/app');
    } catch (e) {
      // 服务端已有另一半时返回「已配对」——直接进首页
      if (_isAlreadyPairedError(e)) {
        await ref.read(sessionProvider.notifier).refresh();
        if (mounted) context.go('/app');
        return;
      }
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider).valueOrNull;
    final partner = ref.watch(partnerProvider);
    final space = ref.watch(spaceProvider);

    ref.listen(partnerProvider, (prev, next) {
      if (next != null && mounted) context.go('/app');
    });

    return Scaffold(
      appBar: AppBar(title: const Text('配对上船')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '嗨，${user?.nickname ?? ''}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '创建只属于你们的双人空间，把邀请码发给另一半；或在本机一键模拟配对（方便调试组件）。',
            style: TextStyle(color: Colors.brown.shade400, height: 1.5),
          ),
          if (partner != null) ...[
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFFFF1F2),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '已与 ${partner.nickname} 配对',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.rose,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/app'),
                      child: const Text('进入双人空间'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (space != null && partner == null && (_invite != null || space.inviteCode.isNotEmpty)) ...[
            const SizedBox(height: 12),
            Text(
              '空间已创建，等待另一半加入。也可本机演示配对。',
              style: TextStyle(color: Colors.brown.shade400, fontSize: 13),
            ),
          ],
          const SizedBox(height: 24),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: AppTheme.rose)),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('创建空间', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _create,
                    child: const Text('生成邀请码'),
                  ),
                  if (_invite != null || space != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.sand,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _invite ?? space!.inviteCode,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              final code = _invite ?? space!.inviteCode;
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('已复制邀请码')),
                              );
                            },
                            icon: const Icon(Icons.copy),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('加入对方的船', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: '邀请码',
                      hintText: '6 位码',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy ? null : _join,
                    child: const Text('加入'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('本机演示配对', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                    '生成虚拟另一半，立刻体验信件与桌面组件。',
                    style: TextStyle(color: Colors.brown.shade400, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _partnerCtrl,
                    decoration: const InputDecoration(labelText: '另一半昵称'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: _busy ? null : _demoPair,
                    child: const Text('一键配对并进入'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
