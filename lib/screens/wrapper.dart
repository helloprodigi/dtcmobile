import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'auth/login_screen.dart';
import 'admin/admin_dashboard.dart';
import 'aslab/aslab_dashboard.dart';
import 'talent/talent_dashboard.dart';

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);

    if (user == null) {
      return const LoginScreen();
    } else {
      // Fetch user role details
      return FutureBuilder<UserModel?>(
        future: AuthService().getUserDetails(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              backgroundColor: const Color(0xFFFAFAFA),
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFC101).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.science_rounded,
                        size: 40,
                        color: Color(0xFFFFC101),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(
                      color: Color(0xFFFFC101),
                      strokeWidth: 3,
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.hasData && snapshot.data != null) {
            final userModel = snapshot.data!;
            if (userModel.role == 'admin') {
              return AdminDashboard();
            } else if (userModel.role == 'talent') {
              return TalentDashboard();
            } else {
              return AslabDashboard();
            }
          } else {
            // Fallback if user data not found in Firestore but authenticated in Auth
            // You might want to show an error or a setup screen
            return const Scaffold(
              body: Center(child: Text('User data not found')),
            );
          }
        },
      );
    }
  }
}
