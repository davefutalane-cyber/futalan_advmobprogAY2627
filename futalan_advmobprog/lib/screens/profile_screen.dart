import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../models/user.dart';
import '../services/user_service.dart';
import '../widgets/custom_text.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Future<User> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = UserService().getUser();
  }

  Future<void> _logout() async {
    await UserService().logout();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/signin', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // Enhancement 3: Profile screen renders saved user data from the User model.
    return Container(
      color: const Color(0xFFF8F6FF),
      child: SafeArea(
        child: FutureBuilder<User>(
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

            final user = snapshot.data;

            if (user == null || user.id == 0) {
              return Center(
                child: CustomText(
                  text: 'No saved user found.',
                  fontSize: 14.sp,
                ),
              );
            }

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
                        backgroundImage: user.image.isEmpty
                            ? null
                            : NetworkImage(user.image),
                        child: user.image.isEmpty
                            ? Icon(Icons.person, size: 44.sp)
                            : null,
                      ),
                      SizedBox(height: 16.h),
                      CustomText(
                        text: '${user.firstName} ${user.lastName}',
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4.h),
                      CustomText(
                        text: '@${user.username}',
                        fontSize: 14.sp,
                        color: Colors.amber.shade700,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),
                _ProfileInfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user.email,
                ),
                _ProfileInfoTile(
                  icon: Icons.wc_outlined,
                  label: 'Gender',
                  value: user.gender,
                ),
                _ProfileInfoTile(
                  icon: Icons.badge_outlined,
                  label: 'User ID',
                  value: '#${user.id}',
                ),
                SizedBox(height: 24.h),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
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
              text: value,
              fontSize: 13.sp,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
