import 'dart:developer';

import 'package:ecotrack/model/usernamemodel.dart';
import 'package:ecotrack/view/carboncalculator_screen.dart';
import 'package:ecotrack/view/complaint_screen.dart';
import 'package:ecotrack/view/userdashboard_drawer.dart';
import 'package:ecotrack/view/wasteadvisor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

import 'chatbot.dart';
import 'citizen_notification_screen.dart';
import 'community_forum.dart';
import 'marketplace.dart';
import 'mycomplaint_screen.dart';
import 'sellerdashboard_screen.dart';

// ✅ FIX 1: Separate LiveClock widget — only this rebuilds every second
// Main screen setState() no longer called every second
class _LiveClock extends StatefulWidget {
  const _LiveClock();

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('MMMM d, yyyy').format(_now);
    final time = DateFormat('h:mm a').format(_now);
    return Text(
      "$date at $time",
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Colors.white.withOpacity(0.9),
      ),
    );
  }
}

class UserhomeScreen extends StatefulWidget {
  Usernamemodel? usernamemodelObj;
  UserhomeScreen({super.key, required this.usernamemodelObj});

  @override
  State createState() => _UserhomeScreenState(usernamemodelObj!);
}

class _UserhomeScreenState extends State {
  Usernamemodel usernamemodelObj;
  _UserhomeScreenState(this.usernamemodelObj);

  // ✅ FIX 1: Removed _timer and _now from here — moved to _LiveClock widget

  // Weather data
  String _aqi = "--";
  String _aqiStatus = "Loading";
  String _temp = "--";
  String _feelsLike = "--";
  String _humidity = "--";
  String _co2 = "415";
  String _weatherDesc = "Loading...";
  String _uvIndex = "--";
  Color _aqiColor = Colors.grey;

  @override
  void initState() {
    super.initState();
    // ✅ FIX 1: Only _fetchWeather() here — no timer
    _fetchWeather();
  }

  // ✅ FIX 1: No dispose needed for timer anymore (handled in _LiveClock)

  // ✅ FIX 2: AQI label based on PM2.5 value (standard scale)
  String _getAqiLabel(double pm25) {
    if (pm25 <= 12.0) return "Good";
    if (pm25 <= 35.4) return "Moderate";
    if (pm25 <= 55.4) return "Unhealthy*";
    if (pm25 <= 150.4) return "Unhealthy";
    if (pm25 <= 250.4) return "Very Unhealthy";
    return "Hazardous";
  }

  int calculateAQI(double pm25) {
    if (pm25 <= 30) {
      return ((pm25 / 30) * 50).round();
    } else if (pm25 <= 60) {
      return (((pm25 - 30) / 30) * 50 + 50).round();
    } else if (pm25 <= 90) {
      return (((pm25 - 60) / 30) * 100 + 100).round();
    } else if (pm25 <= 120) {
      return (((pm25 - 90) / 30) * 100 + 200).round();
    } else if (pm25 <= 250) {
      return (((pm25 - 120) / 130) * 100 + 300).round();
    } else {
      return (((pm25 - 250) / 250) * 100 + 400).round();
    }
  }

  String getAQILabel(int aqi) {
    if (aqi <= 50) return "Good";
    if (aqi <= 100) return "Satisfactory";
    if (aqi <= 200) return "Moderate";
    if (aqi <= 300) return "Poor";
    if (aqi <= 400) return "Very Poor";
    return "Severe";
  }

  Color getAQIColor(int aqi) {
    if (aqi <= 50) return const Color(0xFF4CAF50); // Green
    if (aqi <= 100) return const Color(0xFF8BC34A); // Light Green
    if (aqi <= 200) return const Color(0xFFFFEB3B); // Yellow
    if (aqi <= 300) return const Color(0xFFFF9800); // Orange
    if (aqi <= 400) return const Color(0xFFF44336); // Red
    return const Color(0xFF880E4F); // Dark Red
  }

  // ✅ FIX 2: AQI color based on PM2.5 value
  // Color _getAqiColor(double pm25) {
  //   if (pm25 <= 12.0) return const Color(0xFF4CAF50);
  //   if (pm25 <= 35.4) return const Color(0xFFFFEB3B);
  //   if (pm25 <= 55.4) return const Color(0xFFFF9800);
  //   if (pm25 <= 150.4) return const Color(0xFFFF5722);
  //   if (pm25 <= 250.4) return const Color(0xFFF44336);
  //   return const Color(0xFF880E4F);
  // }

  Future<void> _fetchWeather() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );

      final lat = pos.latitude;
      final lon = pos.longitude;
      const apiKey = "";

      // Weather API
      final weatherRes = await http.get(
        Uri.parse(
          "https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey&units=metric",
        ),
      );

      // UV Index API
      final uvRes = await http.get(
        Uri.parse(
          "https://api.openweathermap.org/data/2.5/uvi?lat=$lat&lon=$lon&appid=$apiKey",
        ),
      );

      // Air Quality API
      final aqiRes = await http.get(
        Uri.parse(
          "https://api.openweathermap.org/data/2.5/air_pollution?lat=$lat&lon=$lon&appid=$apiKey",
        ),
      );

      if (weatherRes.statusCode == 200) {
        final w = jsonDecode(weatherRes.body);
        final uv = jsonDecode(uvRes.body);
        final aq = jsonDecode(aqiRes.body);

        // ✅ FIX 2: Use PM2.5 for real AQI value instead of category index (1-5)
        // OpenWeather returns pm2_5 in µg/m³ — use this as the actual AQI display
        //   final pm25 = (aq['list'][0]['components']['pm2_5'] as num).toDouble();

        //   setState(() {
        //     _temp = "${w['main']['temp'].toStringAsFixed(1)}°C";
        //     _feelsLike = "Feels ${w['main']['feels_like'].toStringAsFixed(1)}°C";
        //     _humidity = "${w['main']['humidity']}%";
        //     _weatherDesc = w['weather'][0]['description']
        //         .toString()
        //         .split(' ')
        //         .map((e) => e[0].toUpperCase() + e.substring(1))
        //         .join(' ');
        //     _uvIndex = uv['value'].toStringAsFixed(1);

        //     // ✅ FIX 2: Show PM2.5 value as AQI (meaningful number, not 1-5 index)
        //     _aqi = pm25.toStringAsFixed(1);
        //     _aqiStatus = _getAqiLabel(pm25);
        //     _aqiColor = _getAqiColor(pm25);
        //   });
        // }

        final pm25 = (aq['list'][0]['components']['pm2_5'] as num).toDouble();

        final aqi = calculateAQI(pm25);

        setState(() {
          _temp = "${w['main']['temp'].toStringAsFixed(1)}°C";
          _feelsLike = "Feels ${w['main']['feels_like'].toStringAsFixed(1)}°C";
          _humidity = "${w['main']['humidity']}%";
          _weatherDesc = w['weather'][0]['description']
              .toString()
              .split(' ')
              .map((e) => e[0].toUpperCase() + e.substring(1))
              .join(' ');
          _uvIndex = uv['value'].toStringAsFixed(1);

          _aqi = "$aqi"; // ✅ Real AQI number
          _aqiStatus = getAQILabel(aqi); // ✅ Correct label
          _aqiColor = getAQIColor(aqi); // ✅ Correct color
        });
      }
    } catch (e) {
      log("Weather fetch error: $e");
      log("Weather fetch stacktrace: ${StackTrace.current}");
      setState(() {
        _weatherDesc = "Could not fetch weather";
      });
    }
  }

  Widget makeWeatherCard({
    required String title,
    required String value,
    required String info,
    required IconData icon,
    required Color statusColor,
    double size = 18,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor, statusColor.withOpacity(0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: FaIcon(icon, color: Colors.white, size: size),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              info,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget makeQuickActionCard({
    required IconData icon,
    required Color iconColor,
    required String actionTitle,
    required String info,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) {
              if (actionTitle == "File Complaint") {
                return ComplaintScreen(usernamemodelObj: usernamemodelObj);
              } else if (actionTitle == "My Complaints") {
                return MyComplaintsScreen(usernamemodelObj: usernamemodelObj);
              } else if (actionTitle == "Carbon Calculator") {
                return CarbonCalculatorScreen(
                  usernamemodelObj: usernamemodelObj,
                );
              } else if (actionTitle == "Waste Advisor") {
                return WasteDisposalHome(usernamemodelObj: usernamemodelObj);
              } else if (actionTitle == "Buy Eco Products") {
                return EcoMarketplaceScreen(usernamemodelObj: usernamemodelObj);
              } else if (actionTitle == "Sell Eco Products") {
                return SellerDashboard(usernamemodelObj: usernamemodelObj);
              } else {
                return ComplaintScreen(usernamemodelObj: usernamemodelObj);
              }
            },
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [iconColor, iconColor.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: iconColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: FaIcon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              actionTitle,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            Text(
              info,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: Builder(
          builder:
              (context) => IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.menu,
                    color: Color(0xFF2E7D32),
                    size: 24,
                  ),
                ),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 36,
              width: 36,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF66BB6A), Color(0xFF4CAF50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: SvgPicture.asset(
                "assets/svg/AppLogo.svg",
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              "EcoTrack AI",
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2E7D32),
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) {
                    return CitizenNotificationScreen(
                      usernamemodelObj: usernamemodelObj,
                    );
                  },
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFB74D), width: 1),
              ),
              child: const Icon(
                Icons.notifications,
                size: 22,
                color: Color(0xFFF57C00),
              ),
            ),
          ),
        ],
      ),
      drawer: UserdashboardDrawer(usernamemodelObj: usernamemodelObj),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF66BB6A), Color(0xFF4CAF50)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hello, ${usernamemodelObj.username} 👋",
                      style: GoogleFonts.inter(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // ✅ FIX 1: _LiveClock widget — only clock part rebuilds every second
                    const _LiveClock(),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Weather Cards Grid
              // ✅ FIX 2: AQI card now shows PM2.5 value with correct label & color
              GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.95,
                children: [
                  makeWeatherCard(
                    title: "AQI", // ✅ Updated title for clarity
                    value: _aqi, // ✅ Now shows real PM2.5 µg/m³
                    info: _aqiStatus, // ✅ "Good" / "Moderate" / etc.
                    statusColor: _aqiColor, // ✅ Correct color based on PM2.5
                    icon: FontAwesomeIcons.wind,
                  ),
                  makeWeatherCard(
                    title: "Temperature",
                    value: _temp,
                    info: _feelsLike,
                    statusColor: const Color(0xFFFF9800),
                    icon: FontAwesomeIcons.temperatureHalf,
                    size: 22,
                  ),
                  makeWeatherCard(
                    title: "Humidity",
                    value: _humidity,
                    info: "Humidity",
                    statusColor: const Color(0xFF2196F3),
                    icon: FontAwesomeIcons.droplet,
                  ),
                  makeWeatherCard(
                    title: "CO2 Level",
                    value: _co2,
                    info: "Avg Global",
                    statusColor: const Color(0xFF757575),
                    icon: FontAwesomeIcons.smog,
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Today's Weather Card
              Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Today's Weather",
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _weatherDesc,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const FaIcon(
                            FontAwesomeIcons.cloudSun,
                            color: Color(0xFFFF9800),
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "UV Index: $_uvIndex",
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFE53935),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Quick Actions Header
              Text(
                "Quick Actions",
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),

              // Quick Actions Grid
              GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.95,
                children: [
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.triangleExclamation,
                    iconColor: const Color(0xFFE53935),
                    actionTitle: "File Complaint",
                    info: "Report environmental issues",
                  ),
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.filePen,
                    iconColor: const Color(0xFF2196F3),
                    actionTitle: "My Complaints",
                    info: "Track your reports",
                  ),
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.calculator,
                    iconColor: const Color(0xFF4CAF50),
                    actionTitle: "Carbon Calculator",
                    info: "Calculate your footprint",
                  ),
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.recycle,
                    iconColor: const Color(0xFFFF9800),
                    actionTitle: "Waste Advisor",
                    info: "Smart waste management",
                  ),
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.shoppingBag,
                    iconColor: const Color(0xFF81C784),
                    actionTitle: "Buy Eco Products",
                    info: "Explore compost & green items",
                  ),
                  makeQuickActionCard(
                    icon: FontAwesomeIcons.store,
                    iconColor: const Color(0xFFFFB74D),
                    actionTitle: "Sell Eco Products",
                    info: "List your eco-friendly products",
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF2E7D32),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) {
                return const ChatScreen();
              },
            ),
          );
        },
        child: const FaIcon(
          FontAwesomeIcons.robot,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }
}
