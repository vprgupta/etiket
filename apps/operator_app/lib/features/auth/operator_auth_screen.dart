import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/operator_deps.dart';

class OperatorAuthScreen extends StatefulWidget {
  final OperatorDeps deps;
  final VoidCallback onSuccess;

  const OperatorAuthScreen({
    super.key,
    required this.deps,
    required this.onSuccess,
  });

  @override
  State<OperatorAuthScreen> createState() => _OperatorAuthScreenState();
}

class _OperatorAuthScreenState extends State<OperatorAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _regCtrl = TextEditingController();
  bool _isRegister = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _companyCtrl.dispose();
    _regCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = _isRegister
          ? await widget.deps.api.register(
              email: _emailCtrl.text.trim(),
              password: _passCtrl.text,
              fullName: _nameCtrl.text.trim(),
              role: UserRole.operator,
              companyName: _companyCtrl.text.trim(),
              registrationNumber: _regCtrl.text.trim(),
            )
          : await widget.deps.api.login(
              email: _emailCtrl.text.trim(),
              password: _passCtrl.text,
            );

      if (session.user.role != UserRole.operator &&
          session.user.role != UserRole.driver &&
          session.user.role != UserRole.admin) {
        await widget.deps.api.logout();
        setState(
            () => _error = 'Access restricted to Operator or Driver accounts.');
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
                const SizedBox(height: 16),
                const Icon(Icons.directions_bus_filled,
                    size: 46, color: RsColors.navy900),
                const SizedBox(height: 12),
                const Text(
                  'RideSeat Operator',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const Text(
                  'Fleet, Seat Layouts, Schedules & Boarding Manifests',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RsColors.inkMuted, fontSize: 13),
                ),
                const SizedBox(height: RsSpacing.xl),
                if (_error != null) ...[
                  RsErrorBanner(message: _error!),
                  const SizedBox(height: RsSpacing.md),
                ],
                if (_isRegister) ...[
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Manager Name'),
                    validator: (v) =>
                        RsValidators.requiredField(v, label: 'Manager Name'),
                  ),
                  const SizedBox(height: RsSpacing.sm),
                  TextFormField(
                    controller: _companyCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Company Name'),
                    validator: (v) =>
                        RsValidators.requiredField(v, label: 'Company Name'),
                  ),
                  const SizedBox(height: RsSpacing.sm),
                  TextFormField(
                    controller: _regCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Transport Registration #'),
                    validator: (v) => RsValidators.requiredField(v,
                        label: 'Registration Number'),
                  ),
                  const SizedBox(height: RsSpacing.sm),
                ],
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Work Email'),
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
                  label:
                      _isRegister ? 'Register Operator Fleet' : 'Sign In',
                  isLoading: _loading,
                  onPressed: _submit,
                ),
                TextButton(
                  onPressed: () =>
                      setState(() => _isRegister = !_isRegister),
                  child: Text(_isRegister
                      ? 'Already registered? Sign in'
                      : 'Register a new bus operator'),
                ),
                const SizedBox(height: RsSpacing.sm),
                RsSecondaryButton(
                  label: 'Preview Operator Demo',
                  icon: Icons.science_outlined,
                  onPressed: () {
                    widget.deps.enableDemoMode(role: UserRole.operator);
                    widget.onSuccess();
                  },
                ),
                const SizedBox(height: RsSpacing.sm),
                TextButton(
                  onPressed: () {
                    widget.deps.enableDemoMode(role: UserRole.driver);
                    widget.onSuccess();
                  },
                  child: const Text('Preview Driver GPS Mode (Demo)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
