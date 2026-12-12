import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/admin_deps.dart';

class AdminAuthScreen extends StatefulWidget {
  final AdminDeps deps;
  final VoidCallback onSuccess;

  const AdminAuthScreen({
    super.key,
    required this.deps,
    required this.onSuccess,
  });

  @override
  State<AdminAuthScreen> createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends State<AdminAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await widget.deps.api.login(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (session.user.role != UserRole.admin) {
        await widget.deps.api.logout();
        setState(() => _error = 'Access restricted to Platform Administrators.');
        return;
      }
      if (mounted) widget.onSuccess();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(RsSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                const Icon(Icons.admin_panel_settings,
                    size: 50, color: RsColors.navy900),
                const SizedBox(height: 12),
                const Text(
                  'RideSeat Admin',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const Text(
                  'Platform Verification, Payments, Disputes & Audit Logs',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RsColors.inkMuted, fontSize: 13),
                ),
                const SizedBox(height: RsSpacing.xl),
                if (_error != null) ...[
                  RsErrorBanner(message: _error!),
                  const SizedBox(height: RsSpacing.md),
                ],
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Admin Email'),
                  validator: RsValidators.email,
                ),
                const SizedBox(height: RsSpacing.sm),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: RsValidators.password,
                ),
                const SizedBox(height: RsSpacing.xl),
                RsPrimaryButton(
                  label: 'Sign In as Administrator',
                  isLoading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: RsSpacing.md),
                RsSecondaryButton(
                  label: 'Preview Admin Demo',
                  icon: Icons.science_outlined,
                  onPressed: () {
                    widget.deps.enableDemoMode();
                    widget.onSuccess();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
