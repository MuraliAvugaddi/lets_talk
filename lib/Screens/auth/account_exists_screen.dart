import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Screens/auth/forgot_password_screen.dart';
import 'package:lets_talk/Screens/auth/signin_screen.dart';

/// 👋 Sign-up step 1: this number already has an account → log in instead
class AccountExistsScreen extends StatelessWidget {
  final String phone; // 10 digits
  const AccountExistsScreen({super.key, required this.phone});

  static const Color navy = Color(0xFF155A88);
  static const Color teal = Color(0xFF28C2C2);
  static const Color background = Color(0xFFE8F2F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD5E5EE);
  static const Color text = Color(0xFF173A52);
  static const Color textSecondary = Color(0xFF678196);

  String get _pretty => phone.length == 10 ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}' : phone;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.arrow_back_rounded, color: text),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: teal.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: const Icon(Icons.how_to_reg_rounded, size: 48, color: navy),
              ),
              const SizedBox(height: 22),
              Text(
                'You already have an account',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: text, fontSize: 21, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.phone_iphone_rounded, size: 18, color: navy),
                    const SizedBox(width: 8),
                    Text(_pretty, style: GoogleFonts.poppins(color: text, fontSize: 15, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'This number is already registered with Let\'s Speak With Surendra.\nPlease log in with your password.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: textSecondary, fontSize: 13.5, height: 1.5),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    c.loginPhoneController.text = phone;
                    c.loginPasswordController.clear();
                    Get.off(() => const LoginScreen());
                  },
                  icon: const Icon(Icons.login_rounded, size: 20),
                  label: Text('Log in', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    c.forgotPhoneController.text = phone;
                    Get.off(() => const ForgotPasswordScreen());
                  },
                  icon: const Icon(Icons.lock_reset_rounded, size: 20),
                  label: Text('Forgot password?', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: navy,
                    side: const BorderSide(color: border),
                    backgroundColor: surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'Use a different number',
                  style: GoogleFonts.poppins(color: textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

