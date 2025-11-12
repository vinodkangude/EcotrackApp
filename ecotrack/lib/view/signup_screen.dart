import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart';

import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State createState() => _SignupScreenState();
}

class _SignupScreenState extends State {
  bool notShowPass = true;
  bool isAgreeTermsAndPrivacy = false;

  Widget _buildSocialIcon(IconData icon, Color color) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Social Login attempted."),
            duration: Duration(milliseconds: 500),
          ),
        );
      },
      child: Container(
        height: 50,
        width: 50,

        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 5,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: FaIcon(
            // FontAwesome Icon
            icon,
            color: Colors.white,
            size: 25,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          padding: EdgeInsets.only(left: 25, right: 25, top: 80, bottom: 40),
          width: MediaQuery.of(context).size.width,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.fromRGBO(224, 247, 250, 1.0),
                Color.fromRGBO(167, 255, 235, 1.0),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 110,
                width: 110,
                padding: EdgeInsets.all(25),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 5,
                      color: Colors.grey,
                      offset: Offset(1.5, 1),
                    ),
                  ],
                ),
                child: SvgPicture.asset("assets/svg/AppLogo.svg"),
              ),
              const SizedBox(height: 25),
              Text(
                "EcoTrack AI",
                style: GoogleFonts.inter(
                  fontSize: 35,
                  fontWeight: FontWeight.w700,
                  color: Color.fromRGBO(16, 109, 78, 1),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "Create Account",
                style: GoogleFonts.inter(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Join us in building a greener future 🌍",
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),
              Container(
                padding: EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(255, 255, 255, 1),
                  borderRadius: BorderRadius.circular(25),
                  //border: Border.all(width: 1.5, color: Colors.black),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 7,
                      color: const Color.fromARGB(182, 42, 41, 41),
                      offset: Offset(2, 4),
                      spreadRadius: 0.1,
                    ),
                  ],
                ),

                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        hintText: "Full Name",
                        prefixIcon: Icon(
                          Icons.person,
                          size: 30,
                          color: Colors.grey,
                        ),
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    TextField(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        hintText: "Email Address",
                        prefixIcon: Icon(Icons.email, color: Colors.grey),
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    TextField(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        hintText: "Mobile Number",
                        prefixIcon: Icon(Icons.phone, color: Colors.grey),
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),

                    TextField(
                      obscureText: notShowPass,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),

                        hintText: "Password",
                        prefixIcon: Icon(Icons.lock, color: Colors.grey),
                        suffixIcon: IconButton(
                          icon: Icon(
                            notShowPass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            notShowPass = !notShowPass;
                            setState(() {});
                          },
                        ),
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      obscureText: notShowPass,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),

                        hintText: "Confirm Password",
                        prefixIcon: Icon(Icons.lock, color: Colors.grey),
                        suffixIcon: IconButton(
                          icon: Icon(
                            notShowPass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            notShowPass = !notShowPass;
                            setState(() {});
                          },
                        ),
                        hintStyle: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Checkbox(
                          value: isAgreeTermsAndPrivacy,
                          onChanged: (bool? newValue) {
                            setState(() {
                              isAgreeTermsAndPrivacy = newValue!;
                            });
                          },
                          activeColor: Color.fromRGBO(16, 109, 78, 1),
                          checkColor: Colors.white,
                        ),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: "I agree to ",
                                style: GoogleFonts.inter(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),

                              TextSpan(
                                text: " Terms",
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: const Color.fromRGBO(30, 140, 78, 1),
                                  decoration: TextDecoration.underline,
                                  fontSize: 14,
                                ),
                              ),

                              TextSpan(
                                text: "  &  ",
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                  fontSize: 15,
                                ),
                              ),

                              TextSpan(
                                text: "Privacy",
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: const Color.fromRGBO(30, 140, 78, 1),
                                  decoration: TextDecoration.underline,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) {
                              return LoginScreen();
                            },
                          ),
                        );
                      },
                      child: Container(
                        height: 55,
                        width: 330,
                        decoration: BoxDecoration(
                          color: Color.fromRGBO(16, 109, 78, 1),
                          borderRadius: BorderRadius.circular(10),
                        ),

                        child: Center(
                          child: Text(
                            "Sign Up",
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(
                            color: Colors.grey,
                            thickness: 1,
                            indent: 0,
                            endIndent: 10,
                          ),
                        ),

                        Text(
                          "Or Sign Up With",
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black54,
                          ),
                        ),

                        const Expanded(
                          child: Divider(
                            color: Colors.grey,
                            thickness: 1,
                            indent: 10,
                            endIndent: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildSocialIcon(
                          FontAwesomeIcons.google,
                          const Color(0xFFDB4437),
                        ),
                        _buildSocialIcon(
                          FontAwesomeIcons.facebookF,
                          const Color(0xFF4267B2),
                        ),
                        _buildSocialIcon(
                          FontAwesomeIcons.twitter,
                          const Color.fromARGB(255, 44, 190, 209),
                        ),
                        _buildSocialIcon(
                          FontAwesomeIcons.apple,
                          const Color(0xFF000000),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).pop();
                      },
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: "Already have an account?",
                              style: GoogleFonts.inter(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),

                            TextSpan(
                              text: " Login",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                color: const Color.fromRGBO(30, 140, 78, 1),
                                decoration: TextDecoration.underline,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
