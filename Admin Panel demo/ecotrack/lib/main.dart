import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'controller/add_worker_controller.dart';
import 'controller/layout_wrapper.dart';
import 'controller/complaint_controller.dart';
import 'controller/select_worker_controller.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyD06FCHhTa6rbtA7Ki9mRWWZt0QZpD5yvc",
      appId: "1:246315210121:android:c8c287be9ce01de7ff3d58",
      messagingSenderId: "246315210121",
      projectId: "ecotrack2-62b37",
      storageBucket: "ecotrack2-62b37.firebasestorage.app",
    ),
  );

  // MultiProvider मध्ये दोन्ही Controllers inject करा
  runApp(
    MultiProvider(
      providers: [
        // Existing ComplaintController
        ChangeNotifierProvider(create: (context) => ComplaintController()),
  
        // 🔥 नवीन WorkerController add केला
        ChangeNotifierProvider(create: (context) => WorkerController()),
        ChangeNotifierProvider(create: (context) => SelectWorkerController())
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
      home: AdminLayoutWrapper(),
    );
  }
}
