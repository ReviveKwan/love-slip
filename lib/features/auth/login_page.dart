import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/providers/providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _nameCtrl = TextEditingController();
  bool _agreed = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_agreed) {
      setState(() => _error = '请先勾选同意《用户协议》与《隐私政策》');
      return;
    }
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '请输入昵称');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref.read(sessionProvider.notifier).signInGuest(name);
    if (!mounted) return;
    setState(() => _busy = false);
    final user = ref.read(sessionProvider).valueOrNull;
    if (user == null) {
      setState(() => _error = '登录失败，请重试');
      return;
    }
    if (user.spaceId == null) {
      context.go('/pair');
    } else {
      context.go('/app');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            Container(
              height: 180,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFDA4AF), Color(0xFFFB7185), AppTheme.sea],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('💌', style: TextStyle(fontSize: 56)),
                    SizedBox(height: 8),
                    Text(
                      'Love Slip',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '写给彼此的小纸条',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              '先给自己取个名字',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'MVP 使用本地游客登录；上架后可接 Apple / Google / Firebase。',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.brown.shade400,
                  ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: '例如：阿狸',
                labelText: '昵称',
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFEFECDD3)),
                ),
                child: Text(_error!, style: const TextStyle(color: AppTheme.rose)),
              ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('登船上岸'),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('已阅读并同意 '),
                        GestureDetector(
                          onTap: () => context.push('/legal/agreement'),
                          child: const Text(
                            '《用户协议》',
                            style: TextStyle(
                              color: AppTheme.rose,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Text(' 与 '),
                        GestureDetector(
                          onTap: () => context.push('/legal/privacy'),
                          child: const Text(
                            '《隐私政策》',
                            style: TextStyle(
                              color: AppTheme.rose,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
