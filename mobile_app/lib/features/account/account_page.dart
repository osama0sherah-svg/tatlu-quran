import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cloud/cloud_sync_service.dart';
import '../../core/cloud/supabase_config.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;
  bool _syncing = false;
  bool _deletingAccount = false;
  String? _message;
  bool _error = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.length < 8) {
      setState(() {
        _message = 'أدخل البريد الإلكتروني وكلمة مرور من 8 أحرف على الأقل.';
        _error = true;
      });
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final auth = Supabase.instance.client.auth;
      if (_creatingAccount) {
        final result = await auth.signUp(email: email, password: password);
        if (!mounted) return;
        setState(() {
          _message = result.session == null
              ? 'تم إنشاء طلب الحساب. راجع بريدك إذا كان تأكيد البريد مفعّلًا.'
              : 'تم إنشاء الحساب وتسجيل الدخول.';
          _error = false;
        });
      } else {
        await auth.signInWithPassword(email: email, password: password);
        if (!mounted) return;
        setState(() {
          _message = 'تم تسجيل الدخول بنجاح.';
          _error = false;
        });
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _error = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'تعذر إكمال العملية. حاول مرة أخرى.';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() {
      _syncing = true;
      _message = null;
    });
    try {
      final result = await CloudSyncService.syncNow();
      if (!mounted) return;
      setState(() {
        _message =
            'اكتملت المزامنة: ${result.bookmarks} علامة، ${result.favorites} آية مفضلة، ${result.notes} ملاحظة. آخر صفحة: ${result.page}.';
        _error = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'تعذرت المزامنة: $error';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    setState(() {
      _message = 'تم تسجيل الخروج.';
      _error = false;
    });
  }

  Future<void> _deleteAccount() async {
    if (_deletingAccount || _syncing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الحساب نهائيًا؟'),
        content: const Text(
          'سيُحذف حسابك وبياناتك المرتبطة به من السحابة، مثل العلامات والمفضلة والملاحظات وتقدم القراءة. البيانات المحفوظة محليًا على هذا الجهاز لن تُحذف تلقائيًا.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف الحساب'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingAccount = true;
      _message = null;
    });
    try {
      await Supabase.instance.client.functions.invoke('delete-account');
      await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
      if (!mounted) return;
      setState(() {
        _message = 'تم حذف الحساب السحابي وتسجيل الخروج. بياناتك المحلية على هذا الجهاز ما زالت محفوظة.';
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'تعذر حذف الحساب. لم نتمكن من تأكيد الحذف؛ حاول لاحقًا.';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحساب والمزامنة')),
      body: !SupabaseConfig.isConfigured
          ? _notConfigured(context)
          : StreamBuilder<AuthState>(
              stream: Supabase.instance.client.auth.onAuthStateChange,
              builder: (context, snapshot) {
                final user = Supabase.instance.client.auth.currentUser;
                if (user != null) return _signedIn(context, user);
                return _authForm(context);
              },
            ),
    );
  }

  Widget _notConfigured(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.cloud_off_outlined, size: 56),
        const SizedBox(height: 16),
        Text(
          'الخدمة السحابية غير مربوطة بعد',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        const Text(
          'تم تجهيز أساس قاعدة البيانات واللوحة الإدارية. لتفعيل الحسابات يجب إنشاء مشروع سحابي، وتطبيق ملف قاعدة البيانات، ثم تمرير SUPABASE_URL وSUPABASE_PUBLISHABLE_KEY عند بناء التطبيق.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        const Text(
          'قراءة القرآن والمفضلة والعلامات والملاحظات المحلية تستمر بالعمل دون حساب.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _signedIn(BuildContext context, User user) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CircleAvatar(
          radius: 34,
          child: Icon(Icons.person_outline, size: 34),
        ),
        const SizedBox(height: 14),
        Text(
          user.email ?? 'حساب تَتْلُو',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'تتم مزامنة العلامات والمفضلة والملاحظات وموضع القراءة مع حسابك. كما تُسجَّل عمليات الإضافة والتعديل والحذف للعناصر المحفوظة حتى تنتقل تغييراتك بين أجهزتك عند المزامنة.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: _syncing ? null : _syncNow,
          icon: _syncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.sync),
          label: const Text('مزامنة البيانات المحفوظة'),
        ),
        if (_message != null)
          Text(
            _message!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _error
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _deletingAccount || _syncing ? null : _deleteAccount,
          icon: _deletingAccount
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.delete_forever_outlined),
          label: const Text('حذف الحساب والبيانات السحابية'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
        ),
      ],
    );
  }

  Widget _authForm(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('تسجيل الدخول')),
            ButtonSegment(value: true, label: Text('حساب جديد')),
          ],
          selected: {_creatingAccount},
          onSelectionChanged: (value) {
            setState(() {
              _creatingAccount = value.first;
              _message = null;
            });
          },
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            labelText: 'البريد الإلكتروني',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordController,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(
            labelText: 'كلمة المرور',
            helperText: '8 أحرف على الأقل',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_creatingAccount ? 'إنشاء حساب' : 'دخول'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(
            _message!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _error
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'يمكنك استخدام التطبيق وقراءة القرآن دون إنشاء حساب.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
