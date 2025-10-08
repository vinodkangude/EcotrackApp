import 'package:flutter/material.dart';
//
//import 'add_worker.dart';
import 'editProduct.dart';
import 'login_screen.dart';
import 'marketplace.dart';
import 'order_succ.dart';
//import 'paymentScreen.dart';
import 'sailerprofile.dart';
 
//import 'splashscreen.dart';

void main() {
  runApp(const MyApp());
}

// =========================================================================
// 1. APP ROOT
// =========================================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Entry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      // Start at the EntryScreen
      home: const EntryScreen(),
    );
  }
}

// =========================================================================
// 2. MAIN SCREEN CODE (EntryScreen)
// =========================================================================

class EntryScreen extends StatelessWidget {
  const EntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            // Navigate to the WorkerLoginPage when the button is pressed
            Navigator.push(
              context,
              MaterialPageRoute(
                //builder: (context) => const   WorkerDashboardScreen(),
                //builder: (context) => const gamification.GamificationScreen(),
                //SplashScreen
                //builder: (context) => const OrderSuccessScreen()
                //  builder: (context) => const PaymentScreen()
                 builder: (context) => const LoginScreen()
                  
                //builder: (context) => const ProfilePage()
                // builder: (context) => const ProductsScreen()  
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Go to Worker Login',
            style: TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// 3. MINIMAL PLACEHOLDER FOR WORKER LOGIN PAGE
//    (Replace this with your actual login page UI)
// =========================================================================

// class WorkerLoginPage extends StatelessWidget {
//   const WorkerLoginPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Worker Login'),
//         backgroundColor: Theme.of(context).primaryColor,
//         foregroundColor: Colors.white,
//       ),
//       body: const Center(
//         child: Text(
//           'This is the Worker Login Page.',
//           style: TextStyle(fontSize: 16),
//         ),
//       ),
//     );
//   }
// }