import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../services/user_service.dart';
import '../widgets/custom_text.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();

  late Future<Map<String, dynamic>> _userFuture;

  @override
  void initState() {
    super.initState();

    // Enhancement 3:
    // Fetch saved user information through UserService.
    _userFuture = _userService.getUserData();
  }

  // Enhancement 3:
  // Reload profile data after updating the user.
  void _reloadUserData() {
    if (!mounted) return;

    setState(() {
      _userFuture = _userService.getUserData();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Enhancement 3:
  // Updates the Firebase user's display name.
  Future<void> _showUpdateUsernameDialog(Map<String, dynamic> userData) async {
    String updatedUsername = userData['username']?.toString() ?? '';

    final username = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Username'),
          content: TextFormField(
            initialValue: updatedUsername,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'New Username',
            ),
            onChanged: (value) {
              updatedUsername = value;
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = updatedUsername.trim();

                if (value.isEmpty) return;

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );

    if (username == null || !mounted) return;

    try {
      await _userService.updateUsername(username: username);

      if (!mounted) return;

      _reloadUserData();
      _showMessage('Username updated successfully.');
    } catch (error) {
      _showMessage(
        'Update failed: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // Enhancement 3:
  // Reauthenticates the Firebase user before changing password.
  Future<void> _showChangePasswordDialog(Map<String, dynamic> userData) async {
    String currentPassword = '';
    String newPassword = '';
    String confirmPassword = '';

    final passwords = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  obscureText: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Current Password',
                  ),
                  onChanged: (value) {
                    currentPassword = value;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  obscureText: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'New Password',
                    helperText: 'Use at least 6 characters',
                  ),
                  onChanged: (value) {
                    newPassword = value;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  obscureText: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Confirm New Password',
                  ),
                  onChanged: (value) {
                    confirmPassword = value;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (currentPassword.isEmpty ||
                    newPassword.length < 6 ||
                    newPassword != confirmPassword) {
                  return;
                }

                Navigator.pop(dialogContext, {
                  'currentPassword': currentPassword,
                  'newPassword': newPassword,
                });
              },
              child: const Text('Change'),
            ),
          ],
        );
      },
    );

    if (passwords == null || !mounted) return;

    final email = userData['email']?.toString() ?? '';

    if (email.isEmpty) {
      _showMessage('Firebase email was not found.');
      return;
    }

    try {
      await _userService.resetPasswordFromCurrentPassword(
        currentPassword: passwords['currentPassword']!,
        newPassword: passwords['newPassword']!,
        email: email,
      );

      if (!mounted) return;

      _showMessage('Password changed successfully.');
    } catch (error) {
      _showMessage(
        'Password change failed: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // Enhancement 3:
  // Requires the current password before deleting the account.
  Future<void> _showDeleteAccountDialog(Map<String, dynamic> userData) async {
    String currentPassword = '';

    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This action cannot be undone. '
                'Enter your password to continue.',
              ),
              const SizedBox(height: 14),
              TextField(
                obscureText: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Current Password',
                ),
                onChanged: (value) {
                  currentPassword = value;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (currentPassword.isEmpty) return;

                Navigator.pop(dialogContext, currentPassword);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (password == null || !mounted) return;

    final email = userData['email']?.toString() ?? '';

    if (email.isEmpty) {
      _showMessage('Firebase email was not found.');
      return;
    }

    try {
      await _userService.deleteAccount(email: email, password: password);

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/signin', (route) => false);
    } catch (error) {
      _showMessage(
        'Account deletion failed: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // Enhancement 3:
  // Clears the session and returns to the login screen.
  Future<void> _logout() async {
    try {
      await _userService.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/signin', (route) => false);
    } catch (error) {
      _showMessage(
        'Logout failed: '
        '${error.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F6FF),
      child: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _userFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: CustomText(
                  text: 'Error: ${snapshot.error}',
                  fontSize: 14.sp,
                ),
              );
            }

            final userData = snapshot.data ?? <String, dynamic>{};

            final loginType = userData['loginType']?.toString() ?? 'dummyJson';

            final isFirebase = loginType == 'firebase';

            final firstName = userData['firstName']?.toString() ?? '';
            final lastName = userData['lastName']?.toString() ?? '';
            final username = userData['username']?.toString() ?? '';
            final email = userData['email']?.toString() ?? '';
            final image = userData['image']?.toString() ?? '';

            final fullName = '$firstName $lastName'.trim();

            final displayName = fullName.isNotEmpty
                ? fullName
                : username.isNotEmpty
                ? username
                : email;

            return ListView(
              padding: EdgeInsets.all(20.r),
              children: [
                Container(
                  padding: EdgeInsets.all(22.r),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 52.r,
                        backgroundColor: Colors.amber.shade100,
                        backgroundImage: image.isEmpty
                            ? null
                            : NetworkImage(image),
                        child: image.isEmpty
                            ? Icon(Icons.person, size: 44.sp)
                            : null,
                      ),
                      SizedBox(height: 16.h),
                      CustomText(
                        text: displayName,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4.h),
                      CustomText(
                        text: username.isEmpty ? email : '@$username',
                        fontSize: 14.sp,
                        color: Colors.amber.shade700,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 10.h),

                      // Enhancement 3:
                      // Displays the current login type.
                      Chip(
                        avatar: Icon(
                          isFirebase
                              ? Icons.local_fire_department
                              : Icons.cloud_outlined,
                          size: 18,
                        ),
                        label: Text(
                          isFirebase
                              ? 'Firebase Authentication'
                              : 'DummyJSON Authentication',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),
                _ProfileInfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: email,
                ),

                // Enhancement 3:
                // Show details based on the login type.
                if (isFirebase) ...[
                  _ProfileInfoTile(
                    icon: Icons.cake_outlined,
                    label: 'Age',
                    value: '${userData['age'] ?? 0}',
                  ),
                  _ProfileInfoTile(
                    icon: Icons.phone_outlined,
                    label: 'Contact Number',
                    value: userData['contactNo']?.toString() ?? '',
                  ),
                  _ProfileInfoTile(
                    icon: Icons.fingerprint,
                    label: 'Firebase UID',
                    value: userData['uid']?.toString() ?? '',
                  ),
                ] else ...[
                  _ProfileInfoTile(
                    icon: Icons.wc_outlined,
                    label: 'Gender',
                    value: userData['gender']?.toString() ?? '',
                  ),
                  _ProfileInfoTile(
                    icon: Icons.badge_outlined,
                    label: 'User ID',
                    value: '#${userData['id'] ?? 0}',
                  ),
                ],
                SizedBox(height: 18.h),

                // Enhancement 3:
                // Firebase account-management buttons.
                if (isFirebase) ...[
                  OutlinedButton.icon(
                    onPressed: () {
                      _showUpdateUsernameDialog(userData);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Update Username'),
                  ),
                  SizedBox(height: 10.h),
                  OutlinedButton.icon(
                    onPressed: () {
                      _showChangePasswordDialog(userData);
                    },
                    icon: const Icon(Icons.password),
                    label: const Text('Change Password'),
                  ),
                  SizedBox(height: 10.h),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      _showDeleteAccountDialog(userData);
                    },
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Delete Account'),
                  ),
                  SizedBox(height: 10.h),
                ],
                ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final displayedValue = value.isEmpty || value == '0'
        ? 'Not provided'
        : value;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.amber.shade700, size: 24.sp),
          SizedBox(width: 14.w),
          Expanded(
            child: CustomText(
              text: label,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          Flexible(
            child: CustomText(
              text: displayedValue,
              fontSize: 13.sp,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
