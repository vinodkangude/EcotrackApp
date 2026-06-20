import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecotrack/controller/worker_task_controller.dart';
import 'package:ecotrack/controller/workerprofilecontroller.dart';
import 'package:ecotrack/model/usernamemodel.dart';
import 'package:ecotrack/model/workermodel.dart';
import 'package:ecotrack/services/session_db.dart';
import 'package:ecotrack/view/login_screen.dart';
import 'package:ecotrack/view/userhome_screen.dart';
import 'package:ecotrack/view/worker_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "",
      appId: "",
      messagingSenderId: "",
      projectId: "",
      storageBucket: "",
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => WorkerTaskController()),
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, screenType) {
        return const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: SplashRouter(), // ← LoginScreen च्या ऐवजी SplashRouter
        );
      },
    );
  }
}

class SplashRouter extends StatefulWidget {
  const SplashRouter({super.key});

  @override
  State<SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<SplashRouter> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final session = await SessionDB.getSession();

    if (!mounted) return;

    if (session != null) {
      final role = session['role'] as String;
      final email = session['email'] as String;

      if (role == 'Worker') {
        // Worker साठी WorkerModel fetch करा
        try {
          WorkerProfileController workerController = WorkerProfileController();
          WorkerModel? workerModel = await workerController.fetchWorkerData(
            email,
          );

          if (workerModel != null && mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => WorkerDashboardScreen(workerModel: workerModel),
              ),
            );
          } else {
            // WorkerModel null आला तर Login ला पाठव
            await SessionDB.clearSession();
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            }
          }
        } catch (e) {
          await SessionDB.clearSession();
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
        }
      } else {
        // Citizen साठी Firestore मधून data fetch करा
        try {
          final doc =
              await FirebaseFirestore.instance
                  .collection('citizens')
                  .doc(email)
                  .get();

          if (doc.exists && mounted) {
            Usernamemodel user = Usernamemodel(
              email: doc['email'],
              username: doc['fullName'],
              role: doc['role'],
              phone: doc['phone'],
              createdAt: doc['createdAt'].toString(),
            );
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => UserhomeScreen(usernamemodelObj: user),
              ),
            );
          } else {
            // Document नाही मिळाला तर Login ला पाठव
            await SessionDB.clearSession();
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            }
          }
        } catch (e) {
          await SessionDB.clearSession();
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
        }
      }
    } else {
      // Session नाही — Login Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFE8F5E9),
      body: Center(child: CircularProgressIndicator(color: Color(0xFF43A047))),
    );
  }
}
