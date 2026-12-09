import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/admin/admin_home.dart';
import 'screens/login_screen.dart';
import 'screens/student/student_home.dart';
import 'screens/student/fees_screen.dart';
import 'screens/teacher/teacher_home.dart';
import 'state/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider()..init(),
      child: const SchoolApp(),
    ),
  );
}

class SchoolApp extends StatelessWidget {
  const SchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SchoolProject',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1565C0),
      ),
      home: const AuthGate(),

      // Nhận đường dẫn quay về từ SePay.
      onGenerateRoute: (settings) {
        final uri = Uri.tryParse(settings.name ?? '');

        if (uri?.path == '/payment-result') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const PaymentResultGate(),
          );
        }

        return null;
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final session = auth.session;

    if (session == null) return const LoginScreen();

    if (session.isStaff) return const AdminHome();

    if (session.isTeacher && !session.isStudent) {
      return const TeacherHome();
    }

    return const StudentHome();
  }
}

/// Màn hình trung gian khi SePay chuyển trình duyệt về Flutter.
/// Chờ AuthProvider khởi tạo xong rồi mở màn hình học phí.
class PaymentResultGate extends StatelessWidget {
  const PaymentResultGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final session = auth.session;

    if (session == null) {
      return const LoginScreen();
    }

    if (session.isStudent) {
      // FeesScreen tự gọi SchoolApi.instance.myFees()
      // khi được tạo lại sau khi thanh toán.
      return const FeesScreen();
    }

    if (session.isStaff) {
      return const AdminHome();
    }

    return const TeacherHome();
  }
}
