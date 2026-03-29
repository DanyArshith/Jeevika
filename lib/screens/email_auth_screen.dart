import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/jeevika_providers.dart';
import '../services/location_service.dart';
import 'home_screen.dart';

class EmailAuthScreen extends StatefulWidget {
  final String selectedRole;
  final bool isSignUp;

  const EmailAuthScreen({
    super.key,
    required this.selectedRole,
    this.isSignUp = false,
  });

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;
  bool _isNameEntered = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);

    bool success;
    if (widget.isSignUp) {
      success = await authProvider.signUpWithEmailPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } else {
      success = await authProvider.signInWithEmailPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    }

    if (success) {
      // Check if user profile exists
      if (authProvider.jeevikaUser == null && widget.isSignUp) {
        setState(() {
          _isNameEntered = true;
        });
      } else if (authProvider.jeevikaUser == null && !widget.isSignUp) {
        // Existing user but no profile - create one
        await _createProfile();
      } else {
        _navigateToHome();
      }
    } else {
      _showSnackBar(
        authProvider.errorMessage ?? 'Authentication failed',
        true,
      );
    }
  }

  Future<void> _createProfile() async {
    if (_nameController.text.isEmpty) {
      _showSnackBar('Please enter your name', true);
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);

    // Get current location
    final position = await LocationService.getCurrentLocation();

    await authProvider.createUserProfile(
      name: _nameController.text.trim(),
      role: widget.selectedRole,
      email: _emailController.text.trim(),
      location: position != null
          ? LocationService.positionToGeoPoint(position)
          : null,
    );

    if (authProvider.errorMessage == null) {
      _navigateToHome();
    } else {
      _showSnackBar(authProvider.errorMessage ?? 'Failed to create profile', true);
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }

  void _showSnackBar(String message, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(widget.isSignUp ? 'Sign Up' : 'Sign In'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _isNameEntered ? _buildNameForm() : _buildAuthForm(),
        ),
      ),
    );
  }

  Widget _buildAuthForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.isSignUp ? 'Create Account' : 'Sign In',
            style: AppTextStyles.headline,
          ),
          const SizedBox(height: 8),
          Text(
            widget.isSignUp
                ? 'Sign up with email to get started'
                : 'Enter your email and password',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppTheme.grey600,
            ),
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'your.email@example.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your email';
              }
              if (!value.contains('@') || !value.contains('.')) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your password';
              }
              if (widget.isSignUp && value.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          Consumer<JeevikaAuthProvider>(
            builder: (context, authProvider, child) {
              return ElevatedButton(
                onPressed: authProvider.isLoading ? null : _authenticate,
                child: authProvider.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.isSignUp ? 'Sign Up' : 'Sign In'),
              );
            },
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => EmailAuthScreen(
                    selectedRole: widget.selectedRole,
                    isSignUp: !widget.isSignUp,
                  ),
                ),
              );
            },
            child: Text(
              widget.isSignUp
                  ? 'Already have an account? Sign In'
                  : 'Don\'t have an account? Sign Up',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Complete Your Profile',
            style: AppTextStyles.headline,
          ),
          const SizedBox(height: 8),
          Text(
            'Enter your name to get started',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppTheme.grey600,
            ),
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              hintText: 'John Doe',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your name';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          Consumer<JeevikaAuthProvider>(
            builder: (context, authProvider, child) {
              return ElevatedButton(
                onPressed: authProvider.isLoading ? null : _createProfile,
                child: authProvider.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Continue'),
              );
            },
          ),
        ],
      ),
    );
  }
}

