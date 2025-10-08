import 'package:flutter/material.dart';
import 'dart:ui'; // Required for ImageFilter and BackdropFilter
import 'dart:async'; // Required for Timer
import 'dart:math'; // Required for Random

// Placeholder for the next screen
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Order Summary")),
      body: const Center(
        child: Text("This is the Summary Screen."),
      ),
    );
  }
}

enum AddressType { home, office, other }

class DeliveryAddressScreen extends StatefulWidget {
  const DeliveryAddressScreen({super.key});

  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}

class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _houseController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _stateController = TextEditingController();
  final _instructionsController = TextEditingController();

  bool _saveAddress = false;
  AddressType _selectedAddressType = AddressType.home;

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _houseController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _stateController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      print('Form is valid. Navigating to Summary...');
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SummaryScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: _buildContinueButton(),
      body: Stack(
        children: [
          const AnimatedBubbleBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 10),
                  Text(
                    'Where should we deliver your eco product?',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 16),
                  ),
                  const SizedBox(height: 20),
                  _buildAddressFormCard(),
                  const SizedBox(height: 20),
                  _buildAddressTypeCard(),
                  const SizedBox(height: 20),
                  _buildInstructionsCard(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: const Icon(Icons.arrow_back, color: Colors.black, size: 24),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        const Text(
          'Delivery Address',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressFormCard() {
    return _buildGlassyCard(
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildTextField(
              controller: _nameController,
              hintText: 'Full Name',
              icon: Icons.person_outline,
              validator: (value) => value!.isEmpty ? 'Please enter your name' : null,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _mobileController,
              hintText: 'Mobile Number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value!.isEmpty) return 'Please enter mobile number';
                if (value.length != 10) return 'Enter a valid 10-digit number';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _houseController,
              hintText: 'House / Building Number',
              icon: Icons.home_outlined,
              validator: (value) => value!.isEmpty ? 'Please enter house/building number' : null,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _streetController,
              hintText: 'Street / Area / Locality',
              icon: Icons.location_on_outlined,
              validator: (value) => value!.isEmpty ? 'Please enter your locality' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _cityController,
                    hintText: 'City',
                    icon: Icons.location_city_outlined,
                    validator: (value) => value!.isEmpty ? 'Enter city' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    controller: _pincodeController,
                    hintText: 'Pincode',
                    icon: Icons.pin_drop_outlined,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value!.isEmpty) return 'Enter pincode';
                      if (value.length != 6) return 'Enter a valid 6-digit pincode';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _stateController,
              hintText: 'State',
              icon: Icons.flag_outlined,
              validator: (value) => value!.isEmpty ? 'Please enter your state' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Checkbox(
                  value: _saveAddress,
                  onChanged: (value) => setState(() => _saveAddress = value!),
                  activeColor: Colors.green,
                  visualDensity: VisualDensity.compact,
                ),
                const Text('Save this address for future orders'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressTypeCard() {
    return _buildGlassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Address Type',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildAddressTypeButton(
                  type: AddressType.home,
                  icon: Icons.home_rounded,
                  label: 'Home',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildAddressTypeButton(
                  type: AddressType.office,
                  icon: Icons.work_rounded,
                  label: 'Office',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildAddressTypeButton(
                  type: AddressType.other,
                  icon: Icons.location_pin,
                  label: 'Other',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddressTypeButton({
    required AddressType type,
    required IconData icon,
    required String label,
  }) {
    bool isSelected = _selectedAddressType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedAddressType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50.withOpacity(0.6) : Colors.white.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.white.withOpacity(0.4),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? Colors.green.shade700 : Colors.black54),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.green.shade800 : Colors.black54,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return _buildGlassyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery Instructions (Optional)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _instructionsController,
            hintText: 'e.g., Ring the bell twice, Leave at the door, etc.',
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildContinueButton() {
    return Container(
      color: Colors.white.withOpacity(0.8),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: ElevatedButton(
        onPressed: _submitForm,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: const Color(0xFF388E3C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 5,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Continue to Summary',
              style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassyCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }

  TextFormField _buildTextField({
    required TextEditingController controller,
    required String hintText,
    IconData? icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: icon != null ? Icon(icon, color: Colors.grey.shade600) : null,
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade500),
        fillColor: Colors.white.withOpacity(0.8),
        filled: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.5), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.green, width: 2.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.red, width: 2.0),
        ),
      ),
    );
  }
}

// ***** WIDGET FOR ENHANCED BUBBLE ANIMATION *****
class AnimatedBubbleBackground extends StatefulWidget {
  const AnimatedBubbleBackground({super.key});

  @override
  State<AnimatedBubbleBackground> createState() => _AnimatedBubbleBackgroundState();
}

class _AnimatedBubbleBackgroundState extends State<AnimatedBubbleBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Bubble> _bubbles;
  final Random _random = Random();
  final int _numberOfBubbles = 25;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _bubbles = List.generate(_numberOfBubbles, (index) => Bubble(random: _random));

    _controller.addListener(() {
      setState(() {
        for (var bubble in _bubbles) {
          bubble.update(_controller.value); // Pass the controller value for animations
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: Colors.white),
        ..._bubbles.map((bubble) => Positioned(
              left: bubble.x * MediaQuery.of(context).size.width,
              top: bubble.y * MediaQuery.of(context).size.height,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 500),
                opacity: bubble.opacity,
                child: Transform.scale(
                  scale: bubble.size,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          bubble.color.withOpacity(0.4),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}

// ***** ENHANCED BUBBLE ANIMATION LOGIC (PULSATING & FADING) *****
class Bubble {
  final Random random;
  late double x;
  late double y;
  late double initialSize;
  late double size;
  late double opacity;
  late double speedY;
  late double swayMagnitude;
  late double swayFrequency;
  late Duration animationDuration;
  late double animationOffset; // To make each bubble's animation unique
  late Color color;
  final double initialY;

  Bubble({required this.random})
      : initialY = random.nextDouble() + 1.0 {
    _reset(isFirstTime: true);
  }

  void _reset({bool isFirstTime = false}) {
    y = isFirstTime ? initialY : 1.1;
    x = random.nextDouble();
    initialSize = random.nextDouble() * 30 + 20; // Base size for scaling
    size = 1.0; // Scale factor
    opacity = 0.0;
    speedY = random.nextDouble() * 0.001 + 0.0005;
    swayMagnitude = random.nextDouble() * 0.001;
    swayFrequency = random.nextDouble() * 5 + 2;
    animationOffset = random.nextDouble() * pi * 2; // Random start point in the sine wave
    color = _getRandomBubbleColor();
  }

  Color _getRandomBubbleColor() {
    final colors = [
      Colors.green.shade50,
      Colors.green.shade100,
      Colors.teal.shade50,
      Colors.blueGrey.shade50,
    ];
    return colors[random.nextInt(colors.length)];
  }

  void update(double controllerValue) {
    // Upward movement
    y -= speedY;

    // Side-to-side sway
    x += sin((y * swayFrequency) + animationOffset) * swayMagnitude;

    // Calculate animation progress for pulsating and fading
    // A sine wave makes it smoothly go from 0 to 1 and back to 0
    double animationProgress = (sin((controllerValue * pi * 2) + animationOffset) + 1) / 2;

    // Pulsating size animation
    size = initialSize * (0.7 + (animationProgress * 0.6)); // Pulsates between 70% and 130% of base size

    // Fading in and out animation based on position on screen
    if (y < 0.1) { // Fading out at the top
      opacity = (y / 0.1).clamp(0.0, 1.0) * 0.2;
    } else if (y > 0.9) { // Fading in at the bottom
      opacity = ((1.0 - y) / 0.1).clamp(0.0, 1.0) * 0.2;
    } else {
      opacity = 0.2; // Max opacity in the middle
    }

    // Reset when it goes off-screen
    if (y < -0.2) {
      _reset();
    }
  }
}