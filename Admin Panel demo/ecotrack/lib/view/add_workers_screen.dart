// add_workers_screen.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_html/html.dart' as html;
import 'package:provider/provider.dart';

import '../controller/add_worker_controller.dart'; // Make sure this path is correct

class AddWorkerScreen extends StatefulWidget {
  final Function(String) navigateTo;
  const AddWorkerScreen({super.key, required this.navigateTo});

  @override
  State<AddWorkerScreen> createState() => _AddWorkerScreenState();
}

class _AddWorkerScreenState extends State<AddWorkerScreen> {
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
  
  // 🔥 NEW PINCODE CONTROLLER
  final _pincodeController = TextEditingController();

  // State variables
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

  // Web-compatible image storage
  Uint8List? _workerPhotoBytes;
  String? _workerPhotoName;
  String? _idProofFileName;
  Uint8List? _idProofBytes;
  Uint8List? _policeVerBytes;
  String? _policeVerFileName;

  @override
  void initState() {
    super.initState();
    _generatePassword();

    // Auto-fill email listener
    _emailController.addListener(() {
      if (_autoGenerateLogin) {
        if (mounted) {
          setState(() {
            _loginEmailController.text = _emailController.text;
          });
        }
      }
    });
  }

  void _generatePassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#\$%&*';
    final random = Random();
    final password =
        List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
    if (mounted) {
      setState(() {
        _passwordController.text = password;
      });
    }
  }

  // --- File Upload Logic (Web-compatible) ---
  Future<void> _uploadPhoto() async {
    if (kIsWeb) {
      final html.FileUploadInputElement uploadInput =
          html.FileUploadInputElement();
      uploadInput.accept = 'image/jpeg,image/png,image/jpg';
      uploadInput.click();

      uploadInput.onChange.listen((e) async {
        final files = uploadInput.files;
        if (files!.isEmpty) return;

        final file = files[0];
        final reader = html.FileReader();

        if (file.size > 5 * 1024 * 1024) {
          _showSnackBar('File size must be less than 5MB', Colors.red);
          return;
        }

        reader.readAsArrayBuffer(file);
        reader.onLoadEnd.listen((e) {
          if (mounted) {
            setState(() {
              _workerPhotoBytes = reader.result as Uint8List;
              _workerPhotoName = file.name;
            });
            _showSnackBar('Photo uploaded: ${file.name}', Colors.green);
          }
        });
      });
    }
  }

  Future<void> _uploadDocument(String docType) async {
    if (kIsWeb) {
      final html.FileUploadInputElement uploadInput =
          html.FileUploadInputElement();
      uploadInput.accept = 'application/pdf,image/jpeg,image/png,image/jpg';
      uploadInput.click();

      uploadInput.onChange.listen((e) async {
        final files = uploadInput.files;
        if (files!.isEmpty) return;

        final file = files[0];
        if (file.size > 10 * 1024 * 1024) {
          _showSnackBar('File size must be less than 10MB', Colors.red);
          return;
        }

        final reader = html.FileReader(); 
        reader.readAsArrayBuffer(file); 

        reader.onLoadEnd.listen((e) {
          if (mounted) {
            setState(() {
              if (docType == 'idProof') {
                _idProofBytes = reader.result as Uint8List;
                _idProofFileName = file.name;
              } else if (docType == 'policeVer') {
                _policeVerBytes = reader.result as Uint8List;
                _policeVerFileName = file.name;
              }
            });
            _showSnackBar('Document uploaded: ${file.name}', Colors.green);
          }
        });
      });
    }
  }

  // --- OTP Logic ---
  void _sendOtp() {
    if (_mobileController.text.length >= 10) {
      if (mounted) {
        setState(() {
          _showOtpField = true;
        });
      }
      _showSnackBar('OTP sent to ${_mobileController.text}', Colors.blue);
    } else {
      _showSnackBar('Please enter a valid mobile number', Colors.red);
    }
  }

  void _verifyOtp() {
    if (_otpController.text == '123456' || _otpController.text.length == 6) {
      if (mounted) {
        setState(() {
          _mobileVerified = true;
          _showOtpField = false;
        });
      }
      _showSnackBar('Mobile number verified successfully!', Colors.green);
    } else {
      _showSnackBar('Invalid OTP. Use 123456 for demo', Colors.red);
    }
  }

  // --- Form Actions ---
  void _clearForm() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Clear Form'),
            content: const Text('Are you sure you want to clear all fields?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _resetForm();
                },
                child: const Text('Clear', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  void _resetForm() {
    if (mounted) {
      setState(() {
        _nameController.clear();
        _dobController.clear();
        _mobileController.clear();
        _emailController.clear();
        _addressController.clear();
        _assignedZoneController.clear();
        _experienceController.clear();
        _accountNumberController.clear();
        _ifscController.clear();
        _upiController.clear();
        _idNumberController.clear();
        _loginEmailController.clear();
        _otpController.clear();
        _pincodeController.clear(); // Clear Pincode Controller

        _selectedGender = 'Male';
        _selectedZone = null;
        _selectedJobRole = null;
        _selectedShift = null;
        _selectedSupervisor = null;
        _selectedPaymentType = null;
        _selectedIdProofType = 'Aadhar Card';

        _mobileVerified = false;
        _showOtpField = false;
        _workerPhotoBytes = null;
        _workerPhotoName = null;
        _idProofBytes = null;
        _idProofFileName = null;
        _policeVerBytes = null;
        _policeVerFileName = null;

        _generatePassword();
      });
    }
    _showSnackBar('Form cleared', Colors.orange);
  }

  // 🔥 MAIN SAVE FUNCTION - Using Provider
  Future<void> _saveWorker() async {
    // ------------------------------------
    // START: Validation checks
    // ------------------------------------
    if (_nameController.text.isEmpty) {
      _showSnackBar('Please enter worker name', Colors.red);
      return;
    }
    // ... (Other validation checks) ...
    if (_mobileController.text.isEmpty || _mobileController.text.length < 10) {
      _showSnackBar('Please enter a valid 10-digit mobile number', Colors.red);
      return;
    }
    if (!_mobileVerified) {
      _showSnackBar('Please verify mobile number first', Colors.red);
      return;
    }
    if (_emailController.text.isEmpty) {
      _showSnackBar('Please enter email address', Colors.red);
      return;
    }
    if (_addressController.text.isEmpty) {
      _showSnackBar('Please enter address', Colors.red);
      return;
    }
    if (_selectedZone == null) {
      _showSnackBar('Please select city/zone', Colors.red);
      return;
    }
    if (_pincodeController.text.isEmpty || _pincodeController.text.length < 6) {
      _showSnackBar('Please enter a valid 6-digit Pincode.', Colors.red);
      return;
    }
    if (_selectedJobRole == null) {
      _showSnackBar('Please select job role', Colors.red);
      return;
    }
    if (_assignedZoneController.text.isEmpty) {
      _showSnackBar('Please enter assigned zone', Colors.red);
      return;
    }
    if (_selectedShift == null) {
      _showSnackBar('Please select shift timing', Colors.red);
      return;
    }
    if (_selectedIdProofType == null) {
      _showSnackBar('Please select ID proof type', Colors.red);
      return;
    }
    if (_idNumberController.text.isEmpty) {
      _showSnackBar('Please enter ID number', Colors.red);
      return;
    }
    // ------------------------------------
    // END: Validation checks
    // ------------------------------------


    // 🔥 Controller access करा आणि worker save करा
    final workerController = Provider.of<WorkerController>(
      context,
      listen: false,
    );

    final String currentLoginEmail = _loginEmailController.text;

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
      
      // 🔥 NEW PARAMETER PASS
      pincode: _pincodeController.text, 
      
      experience: _experienceController.text.isNotEmpty ? _experienceController.text : null,
      supervisor: _selectedSupervisor,
      accountNumber: _accountNumberController.text.isNotEmpty ? _accountNumberController.text : null,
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

    if (success) {
      _showSnackBar('Worker registered successfully!', Colors.green);

      // Success dialog
      if (mounted) {
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 32),
                    SizedBox(width: 12),
                    Text('Success'),
                  ],
                ),
                content: Text(
                  'Worker ${_nameController.text} has been registered!\n\nWorker ID: ${_emailController.text}\n\nEmail Verification link sent to $currentLoginEmail. Worker must verify their email.',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _resetForm();
                    },
                    child: const Text('Add Another'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('Done'),
                  ),
                ],
              ),
        );
      }
    } else {
      final error = workerController.errorMessage ?? 'Unknown error occurred';
      _showSnackBar('Failed to save worker: $error', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  // --- UI Build Method ---
  @override
  Widget build(BuildContext context) {
    final workerController = Provider.of<WorkerController>(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ... (Header Section) ...
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade600, Colors.blue.shade400],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.shade200,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person_add, color: Colors.white, size: 36),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add New Worker',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Register a new onwheel/onfoot worker and assign operational details',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Form Sections (2-column layout)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            _buildPersonalInfoCard(),
                            const SizedBox(height: 16),
                            _buildContactInfoCard(),
                            const SizedBox(height: 16),
                            _buildProfessionalDetailsCard(),
                            const SizedBox(height: 16),
                            _buildPaymentBankDetailsCard(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            _buildWorkerPhotoCard(),
                            const SizedBox(height: 16),
                            _buildDocumentVerificationCard(),
                            const SizedBox(height: 16),
                            _buildSystemAccessCard(),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => widget.navigateTo('back'),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Cancel'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _clearForm,
                            icon: const Icon(Icons.clear),
                            label: const Text('Clear Form'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed:
                                workerController.isLoading || workerController.isUploading ? null : _saveWorker,
                            icon: const Icon(Icons.check_circle),
                            label: Text(
                              workerController.isLoading || workerController.isUploading
                                  ? 'Saving...'
                                  : 'Save & Verify Worker',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 4,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Loading overlay
          if (workerController.isLoading || workerController.isUploading)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          workerController.isUploading
                              ? 'Uploading files...'
                              : 'Saving worker data...',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- Helper Widget Methods ---

  Widget _buildPersonalInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person,
                    color: Colors.blue.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Personal Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    'Full Name',
                    _nameController,
                    'Enter full name',
                    required: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    'Date of Birth',
                    _dobController,
                    'dd-mm-yyyy',
                    required: true,
                    suffixIcon: Icons.calendar_today,
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(1950),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        _dobController.text =
                            '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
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
                      const Text(
                        'Gender',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildRadioOption('Male'),
                          const SizedBox(width: 20),
                          _buildRadioOption('Female'),
                          const SizedBox(width: 20),
                          _buildRadioOption('Other'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Worker ID (Master Key)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _emailController,
                              readOnly: true,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                filled: true,
                                fillColor: Colors.green.shade50,
                                prefixIcon: const Icon(
                                  Icons.badge,
                                  color: Colors.green,
                                ),
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.phone,
                    color: Colors.green.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Contact Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Mobile Number Field
                      Row(
                        children: [
                          const Text(
                            'Mobile Number',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _mobileController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: '+91 98765 43210',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          suffixIcon: _mobileVerified
                              ? const Icon(
                                  Icons.verified,
                                  color: Colors.green,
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
                                decoration: InputDecoration(
                                  hintText: 'Enter 6-digit OTP',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  filled: true,
                                  fillColor: Colors.blue.shade50,
                                  counterText: '',
                                  prefixIcon: const Icon(Icons.lock_clock),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: _verifyOtp,
                              icon: const Icon(Icons.check, size: 20),
                              label: const Text('Verify'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: ElevatedButton.icon(
                    onPressed: _mobileVerified ? null : _sendOtp,
                    icon: Icon(
                      _mobileVerified ? Icons.check_circle : Icons.send,
                    ),
                    label: Text(_mobileVerified ? 'Verified' : 'Send OTP'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _mobileVerified ? Colors.green : Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.green.shade300,
                      disabledForegroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildTextField(
              'Email Address',
              _emailController,
              'worker@email.com',
              required: true,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  'Address',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const Text(
                  ' *',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter complete address',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'City / Zone',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedZone,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        hint: const Text('Select Zone'),
                        items: [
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
                        ]
                            .map(
                              (zone) => DropdownMenuItem(
                                value: zone,
                                child: Text(zone),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _selectedZone = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // 🔥 PINCODE FIELD (Replaces Map Button)
                Expanded(
                  child: _buildTextField(
                    'Pincode',
                    _pincodeController,
                    'Enter Pincode (e.g. 414403)',
                    required: true,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessionalDetailsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.work,
                    color: Colors.orange.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Professional Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Job Role',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedJobRole,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        hint: const Text('Select Job Role'),
                        items: ['Waste Collector', 'Driver', 'Supervisor', 'Sanitation Worker']
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _selectedJobRole = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    'Assigned Zone',
                    _assignedZoneController,
                    'Zone A-1',
                    required: true,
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
                      Row(
                        children: [
                          const Text(
                            'Shift Timing',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedShift,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        hint: const Text('Select Shift Timing'),
                        items: ['Morning (8 AM - 2 PM)', 'Evening (2 PM - 8 PM)', 'Night (8 PM - 2 AM)']
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _selectedShift = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    'Experience (Years)',
                    _experienceController,
                    '0',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildDropdown(
              'Supervisor (Optional)',
              _selectedSupervisor,
              ['No Supervisor', 'John Doe', 'Jane Smith', 'Mike Johnson'],
              (val) => setState(() => _selectedSupervisor = val),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentBankDetailsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.account_balance,
                    color: Colors.purple.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Payment & Bank Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Optional',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    'Bank Account Number',
                    _accountNumberController,
                    'Enter account number',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    'IFSC Code',
                    _ifscController,
                    'SBIN0001234',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    'UPI ID',
                    _upiController,
                    'worker@upi',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDropdown(
                    'Payment Type',
                    _selectedPaymentType,
                    ['Bank Transfer', 'UPI', 'Cash', 'Cheque'],
                    (val) => setState(() => _selectedPaymentType = val),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerPhotoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Worker Photo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _uploadPhoto,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: _workerPhotoBytes != null ? Colors.green.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _workerPhotoBytes != null ? Colors.green.shade300 : Colors.grey.shade300,
                    width: 2,
                  ),
                  boxShadow: [
                    if (_workerPhotoBytes != null)
                      BoxShadow(
                        color: Colors.green.shade100,
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                  ],
                ),
                child: _workerPhotoBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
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
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                  Icons.check_circle,
                                  color: Colors.white,
                                  size: 20,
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
                            Icon(
                              Icons.photo_camera,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Click to upload photo',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            if (_workerPhotoName != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.image, color: Colors.green.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _workerPhotoName!,
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade700,
                      size: 20,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _uploadPhoto,
                icon: const Icon(Icons.upload_file),
                label: Text(
                  _workerPhotoBytes != null ? 'Change Photo' : 'Upload Photo',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Max: 5MB, JPEG/PNG only',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentVerificationCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.description,
                    color: Colors.red.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Document Verification',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'ID Proof Type',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text(
                      ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedIdProofType,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  hint: const Text('Select ID Proof Type'),
                  items: ['Aadhar Card', 'PAN Card', 'Driving License', 'Voter ID']
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedIdProofType = val),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildTextField(
              'ID Number',
              _idNumberController,
              'Enter ID number',
              required: true,
            ),
            const SizedBox(height: 20),
            _buildDocumentUploadBox(
              'Upload ID Proof',
              _idProofFileName,
              () => _uploadDocument('idProof'),
            ),
            const SizedBox(height: 20),
            _buildDocumentUploadBox(
              'Police Verification',
              _policeVerFileName,
              () => _uploadDocument('policeVer'),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Verification Status',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.pending,
                        color: Colors.orange.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Pending',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemAccessCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.lock,
                    color: Colors.purple.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'System Access',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Auto-generate Login',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Switch(
                  value: _autoGenerateLogin,
                  onChanged: (val) {
                    setState(() {
                      _autoGenerateLogin = val;
                      if (val)
                        _loginEmailController.text = _emailController.text;
                    });
                  },
                  activeColor: Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Login Email',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _loginEmailController,
                  enabled: !_autoGenerateLogin,
                  decoration: InputDecoration(
                    hintText: 'Auto-filled from contact info',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    filled: true,
                    fillColor: _autoGenerateLogin ? Colors.blue.shade50 : Colors.grey.shade50,
                    prefixIcon: Icon(
                      Icons.email,
                      color: _autoGenerateLogin ? Colors.blue : Colors.grey,
                    ),
                    suffixIcon: _autoGenerateLogin
                        ? const Icon(Icons.auto_awesome, color: Colors.blue)
                        : null,
                  ),
                  style: TextStyle(
                    color: _autoGenerateLogin ? Colors.blue.shade700 : Colors.black87,
                    fontWeight: _autoGenerateLogin ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Temporary Password',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _passwordController,
                        readOnly: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.amber.shade50,
                          prefixIcon: const Icon(
                            Icons.key,
                            color: Colors.amber,
                          ),
                        ),
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Generate New Password',
                      child: ElevatedButton(
                        onPressed: _generatePassword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(Icons.refresh, size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Worker must change password on first login',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Account Status',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                Row(
                  children: [
                    Text(
                      _accountActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        fontSize: 14,
                        color: _accountActive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: _accountActive,
                      onChanged: (val) => setState(() => _accountActive = val),
                      activeColor: Colors.green,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String hint, {
    bool required = false,
    int maxLines = 1,
    IconData? suffixIcon,
    VoidCallback? onTap,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            if (required)
              const Text(
                ' *',
                style: TextStyle(color: Colors.red, fontSize: 14),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          maxLines: maxLines,
          onTap: onTap,
          readOnly: onTap != null,
          keyboardType: keyboardType,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: maxLines > 1 ? 14 : 14,
            ),
            filled: true,
            fillColor: enabled ? Colors.grey.shade50 : Colors.grey.shade200,
            suffixIcon: suffixIcon != null ? Icon(suffixIcon) : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
          hint: Text('Select $label'),
          items: items
              .map(
                (item) => DropdownMenuItem(value: item, child: Text(item)),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDocumentUploadBox(
    String label,
    String? fileName,
    VoidCallback onUpload,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onUpload,
          child: Container(
            height: 100,
            decoration: BoxDecoration(
              border: Border.all(
                color: fileName != null ? Colors.green.shade300 : Colors.grey.shade300,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
              color: fileName != null ? Colors.green.shade50 : Colors.grey.shade50,
            ),
            child: Center(
              child: fileName != null
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade600,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Uploaded Successfully',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green.shade600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  fileName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.green.shade700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_upload,
                          color: Colors.grey.shade400,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Click to upload',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'PDF, JPG, PNG (Max 10MB)',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadioOption(String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: _selectedGender,
          onChanged: (val) => setState(() => _selectedGender = val!),
          activeColor: Colors.blue,
        ),
        Text(value, style: const TextStyle(fontSize: 14)),
      ],
    );
  }

  @override
  void dispose() {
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
}