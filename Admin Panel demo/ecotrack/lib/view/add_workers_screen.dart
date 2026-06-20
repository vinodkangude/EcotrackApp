// add_workers_screen.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_html/html.dart' as html;
import 'package:provider/provider.dart';

import '../controller/add_worker_controller.dart';

// ── EcoTrack Green Theme Constants ──────────────────────────
const kGreen = Color(0xFF10B981);
const kGreenDark = Color(0xFF059669);
const kGreenLight = Color(0xFFD1FAE5);
const kGreenBg = Color(0xFFF0FDF4);
const kSurface = Color(0xFFFFFFFF);
const kBorder = Color(0xFFE5E7EB);
const kText = Color(0xFF111827);
const kTextSub = Color(0xFF6B7280);
const kTextMuted = Color(0xFF9CA3AF);

class AddWorkerScreen extends StatefulWidget {
  final Function(String) navigateTo;
  const AddWorkerScreen({super.key, required this.navigateTo});

  @override
  State<AddWorkerScreen> createState() => _AddWorkerScreenState();
}

class _AddWorkerScreenState extends State<AddWorkerScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _assignedZoneController = TextEditingController();
  final _experienceController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _upiController = TextEditingController();
  final _idNumberController = TextEditingController();
  final _loginEmailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();
  final _pincodeController = TextEditingController();

  // State
  String _selectedGender = 'Male';
  String? _selectedZone;
  String? _selectedJobRole;
  String? _selectedShift;
  String? _selectedSupervisor;
  String? _selectedPaymentType;
  String? _selectedIdProofType = 'Aadhar Card';

  bool _autoGenerateLogin = true;
  bool _accountActive = true;
  bool _mobileVerified = false;
  bool _showOtpField = false;

  Uint8List? _workerPhotoBytes;
  String? _workerPhotoName;
  String? _idProofFileName;
  Uint8List? _idProofBytes;
  Uint8List? _policeVerBytes;
  String? _policeVerFileName;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _generatePassword();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    _emailController.addListener(() {
      if (_autoGenerateLogin && mounted) {
        setState(() => _loginEmailController.text = _emailController.text);
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _dobController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _assignedZoneController.dispose();
    _experienceController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    _idNumberController.dispose();
    _loginEmailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  void _generatePassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#\$%&*';
    final random = Random();
    final password =
        List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
    if (mounted) setState(() => _passwordController.text = password);
  }

  Future<void> _uploadPhoto() async {
    if (!kIsWeb) return;
    final input =
        html.FileUploadInputElement()
          ..accept = 'image/jpeg,image/png,image/jpg'
          ..click();
    input.onChange.listen((e) {
      final files = input.files;
      if (files == null || files.isEmpty) return;
      final file = files[0];
      if (file.size > 5 * 1024 * 1024) {
        _snack('File size must be less than 5MB', isError: true);
        return;
      }
      final reader = html.FileReader()..readAsArrayBuffer(file);
      reader.onLoadEnd.listen((_) {
        if (mounted) {
          setState(() {
            _workerPhotoBytes = reader.result as Uint8List;
            _workerPhotoName = file.name;
          });
          _snack('Photo uploaded: ${file.name}');
        }
      });
    });
  }

  Future<void> _uploadDocument(String docType) async {
    if (!kIsWeb) return;
    final input =
        html.FileUploadInputElement()
          ..accept = 'application/pdf,image/jpeg,image/png,image/jpg'
          ..click();
    input.onChange.listen((e) {
      final files = input.files;
      if (files == null || files.isEmpty) return;
      final file = files[0];
      if (file.size > 10 * 1024 * 1024) {
        _snack('File size must be less than 10MB', isError: true);
        return;
      }
      final reader = html.FileReader()..readAsArrayBuffer(file);
      reader.onLoadEnd.listen((_) {
        if (mounted) {
          setState(() {
            if (docType == 'idProof') {
              _idProofBytes = reader.result as Uint8List;
              _idProofFileName = file.name;
            } else {
              _policeVerBytes = reader.result as Uint8List;
              _policeVerFileName = file.name;
            }
          });
          _snack('Document uploaded: ${file.name}');
        }
      });
    });
  }

  void _sendOtp() {
    if (_mobileController.text.length >= 10) {
      setState(() => _showOtpField = true);
      _snack('OTP sent to ${_mobileController.text}', isInfo: true);
    } else {
      _snack('Please enter a valid mobile number', isError: true);
    }
  }

  void _verifyOtp() {
    if (_otpController.text == '123456' || _otpController.text.length == 6) {
      setState(() {
        _mobileVerified = true;
        _showOtpField = false;
      });
      _snack('Mobile number verified successfully!');
    } else {
      _snack('Invalid OTP. Use 123456 for demo', isError: true);
    }
  }

  void _clearForm() {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.warning_rounded,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Clear Form',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            content: const Text('Are you sure you want to clear all fields?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: kTextSub)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _resetForm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
    );
  }

  void _resetForm() {
    if (!mounted) return;
    setState(() {
      for (final c in [
        _nameController,
        _dobController,
        _mobileController,
        _emailController,
        _addressController,
        _assignedZoneController,
        _experienceController,
        _accountNumberController,
        _ifscController,
        _upiController,
        _idNumberController,
        _loginEmailController,
        _otpController,
        _pincodeController,
      ]) {
        c.clear();
      }
      _selectedGender = 'Male';
      _selectedZone = _selectedJobRole = _selectedShift = null;
      _selectedSupervisor = _selectedPaymentType = null;
      _selectedIdProofType = 'Aadhar Card';
      _mobileVerified = _showOtpField = false;
      _workerPhotoBytes = _idProofBytes = _policeVerBytes = null;
      _workerPhotoName = _idProofFileName = _policeVerFileName = null;
      _generatePassword();
    });
    _snack('Form cleared', isWarning: true);
  }

  Future<void> _saveWorker() async {
    final checks = [
      (_nameController.text.isEmpty, 'Please enter worker name'),
      (
        _mobileController.text.length < 10,
        'Please enter a valid 10-digit mobile number',
      ),
      (!_mobileVerified, 'Please verify mobile number first'),
      (_emailController.text.isEmpty, 'Please enter email address'),
      (_addressController.text.isEmpty, 'Please enter address'),
      (_selectedZone == null, 'Please select city/zone'),
      (
        _pincodeController.text.length < 6,
        'Please enter a valid 6-digit Pincode',
      ),
      (_selectedJobRole == null, 'Please select job role'),
      (_assignedZoneController.text.isEmpty, 'Please enter assigned zone'),
      (_selectedShift == null, 'Please select shift timing'),
      (_idNumberController.text.isEmpty, 'Please enter ID number'),
    ];
    for (final check in checks) {
      if (check.$1) {
        _snack(check.$2, isError: true);
        return;
      }
    }

    final workerController = Provider.of<WorkerController>(
      context,
      listen: false,
    );
    final currentLoginEmail = _loginEmailController.text;

    final success = await workerController.saveWorker(
      fullName: _nameController.text,
      dob: _dobController.text,
      gender: _selectedGender,
      mobile: _mobileController.text,
      mobileVerified: _mobileVerified,
      email: _emailController.text,
      address: _addressController.text,
      cityZone: _selectedZone!,
      jobRole: _selectedJobRole!,
      assignedZone: _assignedZoneController.text,
      shiftTiming: _selectedShift!,
      pincode: _pincodeController.text,
      experience:
          _experienceController.text.isNotEmpty
              ? _experienceController.text
              : null,
      supervisor: _selectedSupervisor,
      accountNumber:
          _accountNumberController.text.isNotEmpty
              ? _accountNumberController.text
              : null,
      ifscCode: _ifscController.text.isNotEmpty ? _ifscController.text : null,
      upiId: _upiController.text.isNotEmpty ? _upiController.text : null,
      paymentType: _selectedPaymentType,
      idProofType: _selectedIdProofType!,
      idNumber: _idNumberController.text,
      loginEmail: currentLoginEmail,
      tempPassword: _passwordController.text,
      accountActive: _accountActive,
      workerPhotoBytes: _workerPhotoBytes,
      workerPhotoName: _workerPhotoName,
      idProofBytes: _idProofBytes,
      idProofFileName: _idProofFileName,
      policeVerBytes: _policeVerBytes,
      policeVerFileName: _policeVerFileName,
    );

    if (success && mounted) {
      _snack('Worker registered successfully!');
      showDialog(
        context: context,
        builder:
            (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: kGreenLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: kGreen,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Worker Registered!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: kText,
                    ),
                  ),
                ],
              ),
              content: Text(
                '${_nameController.text} has been successfully registered.\n\nWorker ID: ${_emailController.text}\n\nVerification link sent to $currentLoginEmail.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kTextSub, fontSize: 14),
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _resetForm();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kGreen,
                    side: const BorderSide(color: kGreen),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Add Another'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
      );
    } else if (!success) {
      _snack(
        workerController.errorMessage ?? 'Unknown error occurred',
        isError: true,
      );
    }
  }

  void _snack(
    String msg, {
    bool isError = false,
    bool isInfo = false,
    bool isWarning = false,
  }) {
    if (!mounted) return;
    Color bg = kGreen;
    if (isError)
      bg = Colors.red.shade600;
    else if (isInfo)
      bg = Colors.blue.shade600;
    else if (isWarning)
      bg = Colors.orange.shade600;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_rounded
                  : isInfo
                  ? Icons.info_rounded
                  : isWarning
                  ? Icons.warning_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Provider.of<WorkerController>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: Stack(
        children: [
          FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 28),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              _buildSection(
                                icon: Icons.person_rounded,
                                iconColor: const Color(0xFF3B82F6),
                                iconBg: const Color(0xFFEFF6FF),
                                title: 'Personal Information',
                                child: _buildPersonalFields(),
                              ),
                              const SizedBox(height: 20),
                              _buildSection(
                                icon: Icons.phone_rounded,
                                iconColor: kGreen,
                                iconBg: kGreenLight,
                                title: 'Contact Information',
                                child: _buildContactFields(),
                              ),
                              const SizedBox(height: 20),
                              _buildSection(
                                icon: Icons.work_rounded,
                                iconColor: const Color(0xFFF59E0B),
                                iconBg: const Color(0xFFFFFBEB),
                                title: 'Professional Details',
                                child: _buildProfessionalFields(),
                              ),
                              const SizedBox(height: 20),
                              _buildSection(
                                icon: Icons.account_balance_rounded,
                                iconColor: const Color(0xFF8B5CF6),
                                iconBg: const Color(0xFFF5F3FF),
                                title: 'Payment & Bank Details',
                                badge: 'Optional',
                                child: _buildPaymentFields(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            children: [
                              _buildPhotoCard(),
                              const SizedBox(height: 20),
                              _buildSection(
                                icon: Icons.description_rounded,
                                iconColor: Colors.red.shade600,
                                iconBg: Colors.red.shade50,
                                title: 'Document Verification',
                                child: _buildDocumentFields(),
                              ),
                              const SizedBox(height: 20),
                              _buildSection(
                                icon: Icons.lock_rounded,
                                iconColor: const Color(0xFF8B5CF6),
                                iconBg: const Color(0xFFF5F3FF),
                                title: 'System Access',
                                child: _buildSystemFields(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    _buildActionButtons(ctrl),
                  ],
                ),
              ),
            ),
          ),
          if (ctrl.isLoading || ctrl.isUploading) _buildLoadingOverlay(ctrl),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF059669), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: kGreen.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_add_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add New Worker',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Register a new worker and assign operational details',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Step indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.eco_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  'EcoTrack AI',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Card ──────────────────────────────────────────
  Widget _buildSection({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required Widget child,
    String? badge,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: kBorder)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kText,
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 11,
                        color: kTextSub,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );
  }

  // ── Personal Fields ───────────────────────────────────────
  Widget _buildPersonalFields() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _field(
                'Full Name',
                _nameController,
                'Enter full name',
                required: true,
                icon: Icons.person_outline,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'Date of Birth',
                _dobController,
                'dd-mm-yyyy',
                required: true,
                icon: Icons.cake_outlined,
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2000),
                    firstDate: DateTime(1950),
                    lastDate: DateTime.now(),
                    builder:
                        (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: kGreen,
                            ),
                          ),
                          child: child!,
                        ),
                  );
                  if (d != null) {
                    _dobController.text =
                        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Gender', required: true),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kBorder),
                    ),
                    child: Row(
                      children:
                          ['Male', 'Female', 'Other'].map((g) {
                            final selected = _selectedGender == g;
                            return Expanded(
                              child: GestureDetector(
                                onTap:
                                    () => setState(() => _selectedGender = g),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        selected ? kGreen : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    g,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: selected ? Colors.white : kTextSub,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'Worker ID (Email)',
                _emailController,
                'auto-filled from email',
                icon: Icons.badge_outlined,
                enabled: false,
                customFill: kGreenBg,
                customTextColor: kGreenDark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Contact Fields ────────────────────────────────────────
  Widget _buildContactFields() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Mobile Number', required: true),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _mobileController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(
                      fontSize: 14,
                      color: kText,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _inputDec(
                      hint: '+91 98765 43210',
                      icon: Icons.phone_outlined,
                      suffix:
                          _mobileVerified
                              ? const Icon(
                                Icons.verified_rounded,
                                color: kGreen,
                                size: 20,
                              )
                              : null,
                    ),
                  ),
                  if (_showOtpField) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            style: const TextStyle(
                              fontSize: 14,
                              color: kText,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 4,
                            ),
                            decoration: _inputDec(
                              hint: '• • • • • •',
                              icon: Icons.lock_clock_outlined,
                            ).copyWith(counterText: ''),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _verifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Verify',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: _mobileVerified ? null : _sendOtp,
              icon: Icon(
                _mobileVerified
                    ? Icons.check_circle_rounded
                    : Icons.send_rounded,
                size: 18,
              ),
              label: Text(
                _mobileVerified ? 'Verified' : 'Send OTP',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _mobileVerified ? kGreen : const Color(0xFF3B82F6),
                disabledBackgroundColor: kGreen,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _field(
          'Email Address',
          _emailController,
          'worker@email.com',
          required: true,
          icon: Icons.email_outlined,
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Address', required: true),
            const SizedBox(height: 10),
            TextField(
              controller: _addressController,
              maxLines: 3,
              style: const TextStyle(fontSize: 14, color: kText),
              decoration: _inputDec(
                hint: 'Enter complete address',
                icon: Icons.location_on_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _dropdown(
                'City / Zone',
                _selectedZone,
                [
                  'Mumbai',
                  'Pune',
                  'Nagpur',
                  'Nashik',
                  'Aurangabad',
                  'Solapur',
                  'Kolhapur',
                  'Amravati',
                  'Sangli',
                  'Thane',
                ],
                required: true,
                onChanged: (v) => setState(() => _selectedZone = v),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'Pincode',
                _pincodeController,
                'e.g. 414403',
                required: true,
                icon: Icons.pin_drop_outlined,
                keyboard: TextInputType.number,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Professional Fields ───────────────────────────────────
  Widget _buildProfessionalFields() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _dropdown(
                'Job Role',
                _selectedJobRole,
                [
                  'Waste Collector', // 🗑 Garbage
                  'Plumber', // 💧 Water
                  'Road Repair Worker', // 🚧 Road
                  'Electrician', // 💡 Street Light
                  'Municipal Worker', // 🌳 Tree/Others
                  'Driver',
                  'Supervisor',
                  'Sanitation Worker',
                ],
                required: true,
                onChanged: (v) => setState(() => _selectedJobRole = v),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'Assigned Zone',
                _assignedZoneController,
                'Zone A-1',
                required: true,
                icon: Icons.map_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _dropdown(
                'Shift Timing',
                _selectedShift,
                [
                  'Morning (8 AM - 2 PM)',
                  'Evening (2 PM - 8 PM)',
                  'Night (8 PM - 2 AM)',
                ],
                required: true,
                onChanged: (v) => setState(() => _selectedShift = v),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'Experience (Years)',
                _experienceController,
                '0',
                icon: Icons.star_outline_rounded,
                keyboard: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _dropdown(
          'Supervisor (Optional)',
          _selectedSupervisor,
          ['No Supervisor', 'John Doe', 'Jane Smith', 'Mike Johnson'],
          onChanged: (v) => setState(() => _selectedSupervisor = v),
        ),
      ],
    );
  }

  // ── Payment Fields ────────────────────────────────────────
  Widget _buildPaymentFields() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _field(
                'Bank Account Number',
                _accountNumberController,
                'Enter account number',
                icon: Icons.credit_card_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _field(
                'IFSC Code',
                _ifscController,
                'SBIN0001234',
                icon: Icons.code_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _field(
                'UPI ID',
                _upiController,
                'worker@upi',
                icon: Icons.qr_code_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _dropdown(
                'Payment Type',
                _selectedPaymentType,
                ['Bank Transfer', 'UPI', 'Cash', 'Cheque'],
                onChanged: (v) => setState(() => _selectedPaymentType = v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Photo Card ────────────────────────────────────────────
  Widget _buildPhotoCard() {
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: kBorder)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kGreenLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    color: kGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Worker Photo',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kText,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _uploadPhoto,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 180,
                    decoration: BoxDecoration(
                      color:
                          _workerPhotoBytes != null
                              ? kGreenBg
                              : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _workerPhotoBytes != null ? kGreen : kBorder,
                        width: _workerPhotoBytes != null ? 2 : 1.5,
                      ),
                    ),
                    child:
                        _workerPhotoBytes != null
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                children: [
                                  Image.memory(
                                    _workerPhotoBytes!,
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: kGreen,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: kGreenLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add_photo_alternate_rounded,
                                      color: kGreen,
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Click to upload photo',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: kText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'JPEG, PNG — max 5MB',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: kTextMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                  ),
                ),
                if (_workerPhotoName != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: kGreenBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.image_rounded,
                          color: kGreen,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _workerPhotoName!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: kGreenDark,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: kGreen,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _uploadPhoto,
                    icon: const Icon(Icons.upload_rounded, size: 18),
                    label: Text(
                      _workerPhotoBytes != null
                          ? 'Change Photo'
                          : 'Upload Photo',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Document Fields ───────────────────────────────────────
  Widget _buildDocumentFields() {
    return Column(
      children: [
        _dropdown(
          'ID Proof Type',
          _selectedIdProofType,
          ['Aadhar Card', 'PAN Card', 'Driving License', 'Voter ID'],
          required: true,
          onChanged: (v) => setState(() => _selectedIdProofType = v),
        ),
        const SizedBox(height: 16),
        _field(
          'ID Number',
          _idNumberController,
          'Enter ID number',
          required: true,
          icon: Icons.numbers_rounded,
        ),
        const SizedBox(height: 16),
        _docUploadBox(
          'Upload ID Proof',
          _idProofFileName,
          Icons.credit_card_rounded,
          () => _uploadDocument('idProof'),
        ),
        const SizedBox(height: 12),
        _docUploadBox(
          'Police Verification',
          _policeVerFileName,
          Icons.shield_rounded,
          () => _uploadDocument('policeVer'),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.pending_rounded,
                color: Colors.amber.shade700,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Verification Status: Pending',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.amber.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── System Fields ─────────────────────────────────────────
  Widget _buildSystemFields() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF3B82F6),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Auto-generate Login',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kText,
                    ),
                  ),
                ],
              ),
              Switch(
                value: _autoGenerateLogin,
                onChanged:
                    (v) => setState(() {
                      _autoGenerateLogin = v;
                      if (v) _loginEmailController.text = _emailController.text;
                    }),
                activeColor: kGreen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _field(
          'Login Email',
          _loginEmailController,
          'Auto-filled from contact info',
          icon: Icons.email_outlined,
          enabled: !_autoGenerateLogin,
          customFill: _autoGenerateLogin ? const Color(0xFFEFF6FF) : null,
          customTextColor: _autoGenerateLogin ? const Color(0xFF1D4ED8) : null,
        ),
        const SizedBox(height: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Temporary Password'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _passwordController,
                    readOnly: true,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                      letterSpacing: 1.2,
                      fontSize: 14,
                    ),
                    decoration: _inputDec(
                      hint: '',
                      icon: Icons.key_rounded,
                    ).copyWith(fillColor: const Color(0xFFFFFBEB)),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Generate New Password',
                  child: ElevatedButton(
                    onPressed: _generatePassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF2563EB),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Worker must change password on first login',
                      style: TextStyle(fontSize: 12, color: Color(0xFF1D4ED8)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _accountActive ? kGreenBg : Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  _accountActive
                      ? const Color(0xFFA7F3D0)
                      : Colors.red.shade200,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _accountActive
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: _accountActive ? kGreen : Colors.red.shade600,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Account Status: ${_accountActive ? 'Active' : 'Inactive'}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _accountActive ? kGreenDark : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
              Switch(
                value: _accountActive,
                onChanged: (v) => setState(() => _accountActive = v),
                activeColor: kGreen,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Action Buttons ────────────────────────────────────────
  Widget _buildActionButtons(WorkerController ctrl) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OutlinedButton.icon(
          onPressed: () => widget.navigateTo('Dashboard'),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text(
            'Cancel',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: kTextSub,
            side: BorderSide(color: kBorder),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _clearForm,
              icon: const Icon(Icons.clear_rounded, size: 18),
              label: const Text(
                'Clear Form',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade600,
                side: BorderSide(color: Colors.red.shade200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed:
                  ctrl.isLoading || ctrl.isUploading ? null : _saveWorker,
              icon: Icon(
                ctrl.isLoading || ctrl.isUploading
                    ? Icons.hourglass_top_rounded
                    : Icons.check_circle_rounded,
                size: 18,
              ),
              label: Text(
                ctrl.isLoading || ctrl.isUploading
                    ? 'Saving...'
                    : 'Save & Register Worker',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
                shadowColor: Colors.transparent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLoadingOverlay(WorkerController ctrl) {
    return Container(
      color: Colors.black45,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(color: kGreen, strokeWidth: 3),
              ),
              const SizedBox(height: 20),
              Text(
                ctrl.isUploading
                    ? 'Uploading files to Cloudinary...'
                    : 'Saving worker data...',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: kText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Please wait',
                style: TextStyle(fontSize: 13, color: kTextSub),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────
  Widget _label(String text, {bool required = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kText,
          ),
        ),
        if (required)
          const Text(' *', style: TextStyle(color: Colors.red, fontSize: 13)),
      ],
    );
  }

  InputDecoration _inputDec({
    String hint = '',
    IconData? icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: kTextMuted, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      prefixIcon: icon != null ? Icon(icon, color: kTextMuted, size: 20) : null,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kGreen, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: kBorder),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl,
    String hint, {
    bool required = false,
    IconData? icon,
    VoidCallback? onTap,
    TextInputType? keyboard,
    bool enabled = true,
    Color? customFill,
    Color? customTextColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        const SizedBox(height: 10),
        TextField(
          controller: ctrl,
          onTap: onTap,
          readOnly: onTap != null,
          keyboardType: keyboard,
          enabled: enabled,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: customTextColor ?? kText,
          ),
          decoration: _inputDec(hint: hint, icon: icon).copyWith(
            fillColor:
                customFill ??
                (enabled ? const Color(0xFFF9FAFB) : const Color(0xFFF3F4F6)),
          ),
        ),
      ],
    );
  }

  Widget _dropdown(
    String label,
    String? value,
    List<String> items, {
    bool required = false,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 14,
            color: kText,
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDec(hint: 'Select $label'),
          items:
              items
                  .map((i) => DropdownMenuItem(value: i, child: Text(i)))
                  .toList(),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: kTextMuted,
          ),
        ),
      ],
    );
  }

  Widget _docUploadBox(
    String label,
    String? fileName,
    IconData icon,
    VoidCallback onTap,
  ) {
    final uploaded = fileName != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: uploaded ? kGreenBg : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: uploaded ? const Color(0xFFA7F3D0) : kBorder,
            width: uploaded ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: uploaded ? kGreenLight : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                uploaded ? Icons.check_rounded : icon,
                color: uploaded ? kGreen : kTextMuted,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: uploaded ? kGreenDark : kText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    uploaded ? fileName : 'PDF, JPG, PNG — max 10MB',
                    style: TextStyle(
                      fontSize: 12,
                      color: uploaded ? kGreen : kTextMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              uploaded ? Icons.check_circle_rounded : Icons.upload_rounded,
              color: uploaded ? kGreen : kTextMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
