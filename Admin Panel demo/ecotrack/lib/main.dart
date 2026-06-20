import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'controller/add_worker_controller.dart';
import 'controller/layout_wrapper.dart';
import 'controller/complaint_controller.dart';
import 'controller/select_worker_controller.dart';
import 'view/admin_login_screen.dart'; 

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
        ChangeNotifierProvider(create: (context) => ComplaintController()),
        ChangeNotifierProvider(create: (context) => WorkerController()),
        ChangeNotifierProvider(create: (context) => SelectWorkerController()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "EcoTrack Admin",
      home: AdminLoginScreen(), // ← AdminLayoutWrapper बदलून हे लिही
    );
  }
}
