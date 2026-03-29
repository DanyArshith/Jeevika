import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../providers/jeevika_providers.dart';
import '../services/location_service.dart';
import 'home_screen.dart';

class PhoneAuthScreen extends StatefulWidget {
  final String selectedRole;

  const PhoneAuthScreen({super.key, required this.selectedRole});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isOtpSent = false;
  bool _isNameEntered = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _verifyPhoneNumber() async {
    if (_phoneController.text.isEmpty) {
      _showSnackBar('Please enter your phone number', true);
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    
    String phoneNumber = _phoneController.text.trim().replaceAll(RegExp(r'[^\d+]'), '');
    
    // Ensure phone number has country code
    if (!phoneNumber.startsWith('+')) {
      // Default to India (+91) if no country code provided
      phoneNumber = '+91$phoneNumber';
    }

    // Validate phone number format
    if (phoneNumber.length < 10) {
      _showSnackBar('Please enter a valid phone number with country code (e.g., +91 9876543210)', true);
      return;
    }

    await authProvider.verifyPhoneNumber(phoneNumber);
    
    if (authProvider.errorMessage == null && authProvider.verificationId != null) {
      setState(() {
        _isOtpSent = true;
      });
      _showSnackBar('OTP sent to $phoneNumber', false);
    } else {
      _showSnackBar(
        authProvider.errorMessage ?? 'Failed to send OTP. Please check Firebase Console settings.',
        true,
      );
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.isEmpty || _otpController.text.length != 6) {
      _showSnackBar('Please enter valid OTP', true);
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    
    final success = await authProvider.signInWithPhoneNumber(_otpController.text);
    
    if (success) {
      // Check if user profile exists
      if (authProvider.jeevikaUser == null) {
        setState(() {
          _isNameEntered = true;
        });
      } else {
        _navigateToHome();
      }
    } else {
      _showSnackBar(authProvider.errorMessage ?? 'Invalid OTP', true);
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
      phoneNumber: _phoneController.text.trim(),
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
        title: const Text('Sign In'),
        backgroundColor: AppTheme.surfaceColor,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isOtpSent ? 'Enter OTP' : 'Enter Phone Number',
          style: AppTextStyles.headline,
        ),
        const SizedBox(height: 8),
        Text(
          _isOtpSent
              ? 'We sent a code to ${_phoneController.text}'
              : 'We will send you a verification code',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppTheme.grey600,
          ),
        ),
        const SizedBox(height: 32),
        
        if (!_isOtpSent) ...[
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Phone Number',
              hintText: '+91 9876543210',
              helperText: 'Include country code (e.g., +91 for India)',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 24),
          Consumer<JeevikaAuthProvider>(
            builder: (context, authProvider, child) {
              return ElevatedButton(
                onPressed: authProvider.isLoading ? null : _verifyPhoneNumber,
                child: authProvider.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send OTP'),
              );
            },
          ),
        ] else ...[
          TextField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'OTP',
              hintText: '123456',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _isOtpSent = false;
                      _otpController.clear();
                    });
                  },
                  child: const Text('Change Number'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Consumer<JeevikaAuthProvider>(
                  builder: (context, authProvider, child) {
                    return ElevatedButton(
                      onPressed: authProvider.isLoading ? null : _verifyOtp,
                      child: authProvider.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Verify'),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNameForm() {
    return Column(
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
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            hintText: 'John Doe',
            prefixIcon: Icon(Icons.person_outline),
          ),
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
    );
  }
}
