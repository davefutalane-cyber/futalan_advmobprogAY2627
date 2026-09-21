import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../services/user_service.dart';
import '../widgets/custom_text.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _usernameController = TextEditingController(
    text: 'emilys',
  );

  final TextEditingController _passwordController = TextEditingController(
    text: 'emilyspass',
  );

  // Enhancement 2:
  // Determines whether DummyJSON or Firebase is used.
  String _loginType = 'dummyJson';

  bool _isLoading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Enhancement 2:
  // Changes the form between DummyJSON and Firebase login.
  void _changeLoginType(String? value) {
    if (value == null) return;

    setState(() {
      _loginType = value;

      if (_loginType == 'dummyJson') {
        _usernameController.text = 'emilys';
        _passwordController.text = 'emilyspass';
      } else {
        _usernameController.clear();
        _passwordController.clear();
      }
    });
  }

  // Enhancement 2:
  // Uses the selected authentication provider.
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userService = UserService();
      Map<String, dynamic> userData;

      if (_loginType == 'dummyJson') {
        userData = await userService.loginUser(
          _usernameController.text,
          _passwordController.text,
        );
      } else {
        await userService.signIn(
          email: _usernameController.text,
          password: _passwordController.text,
        );

        userData = await userService.getUserData();
      }

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
        arguments: userData,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Login failed: '
            '${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFirebase = _loginType == 'firebase';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(22.r),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                SizedBox(height: 60.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/nubdexchange_logo.png',
                      width: 58.w,
                    ),
                    SizedBox(width: 12.w),
                    CustomText(
                      text: 'Welcome',
                      fontSize: 28.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ],
                ),
                SizedBox(height: 32.h),

                // Enhancement 2:
                // Login provider selection.
                DropdownButtonFormField<String>(
                  initialValue: _loginType,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Login Type',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'dummyJson',
                      child: Text('DummyJSON'),
                    ),
                    DropdownMenuItem(
                      value: 'firebase',
                      child: Text('Firebase'),
                    ),
                  ],
                  onChanged: _isLoading ? null : _changeLoginType,
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _usernameController,
                  keyboardType: isFirebase
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: isFirebase ? 'Email Address' : 'Username',
                    prefixIcon: Icon(
                      isFirebase ? Icons.email_outlined : Icons.person_outline,
                    ),
                  ),
                  validator: (value) {
                    final input = value?.trim() ?? '';

                    if (input.isEmpty) {
                      return isFirebase
                          ? 'Email address is required'
                          : 'Username is required';
                    }

                    if (isFirebase &&
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(input)) {
                      return 'Enter a valid email address';
                    }

                    return null;
                  },
                ),
                SizedBox(height: 16.h),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _hidePassword = !_hidePassword;
                        });
                      },
                      icon: Icon(
                        _hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password is required';
                    }

                    if (isFirebase && value.length < 6) {
                      return 'Use at least 6 characters';
                    }

                    return null;
                  },
                ),
                SizedBox(height: 18.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3F51A3),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                    ),
                    onPressed: _isLoading ? null : _login,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            isFirebase
                                ? 'Sign In with Firebase'
                                : 'Sign In with DummyJSON',
                          ),
                  ),
                ),
                SizedBox(height: 12.h),

                // Enhancement 2:
                // Opens the Firebase signup screen.
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          Navigator.pushNamed(context, '/signup');
                        },
                  child: const Text('No account yet? Create Firebase account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
