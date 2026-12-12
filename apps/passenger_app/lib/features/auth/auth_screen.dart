import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';

class AuthScreen extends StatefulWidget {
  final AppDependencies deps;
  final VoidCallback? onAuthenticated;

  const AuthScreen({
    super.key,
    required this.deps,
    this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _isRegister = false;
  bool _loading = false;
  ApiException? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isRegister) {
        await widget.deps.api.register(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          fullName: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          role: UserRole.passenger,
        );
      } else {
        await widget.deps.api.login(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      }
      if (mounted) {
        widget.onAuthenticated?.call();
      }
    } on ApiException catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(_isRegister ? 'Create Passenger Account' : 'Sign In'),
      ),
      body: RsGradientBackground(
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(RsSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Travel with visual clarity.',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: RsColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in to lock seats, complete verified payments, and access digital boarding passes.',
                style: TextStyle(color: RsColors.inkMuted, fontSize: 14),
              ),
              const SizedBox(height: RsSpacing.xl),
              if (_error != null) ...[
                RsErrorBanner(
                  isOffline: _error!.isOfflineOrNetwork,
                  message: _error!.friendlyMessage,
                ),
                const SizedBox(height: RsSpacing.md),
              ],
              if (_isRegister) ...[
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      RsValidators.requiredField(v, label: 'Full Name'),
                ),
                const SizedBox(height: RsSpacing.md),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (Optional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: RsSpacing.md),
              ],
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: RsValidators.email,
              ),
              const SizedBox(height: RsSpacing.md),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: RsValidators.password,
              ),
              const SizedBox(height: RsSpacing.xl),
              RsPrimaryButton(
                label: _isRegister ? 'Create Account' : 'Sign In',
                isLoading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: RsSpacing.md),
              TextButton(
                onPressed: () => setState(() {
                  _isRegister = !_isRegister;
                  _error = null;
                }),
                child: Text(
                  _isRegister
                      ? 'Already have an account? Sign in'
                      : 'New to RideSeat? Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
