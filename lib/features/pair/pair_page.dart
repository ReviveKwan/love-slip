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
  void dispose() {
    _codeCtrl.dispose();
    _partnerCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final space = await ref.read(sessionProvider.notifier).createSpace();
      setState(() => _invite = space.inviteCode);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _busy = false);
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
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      setState(() => _busy = false);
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
      setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider).valueOrNull;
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
                  if (_invite != null) ...[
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
                              _invite!,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _invite!));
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
