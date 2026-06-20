// addworkermodel.dart (WorkerModel Class)
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import for Timestamp/DocumentSnapshot

class WorkerModel {
  final String fullName;
  final String dob;
  final String gender;
  final String mobile;
  final bool mobileVerified;
  final String email;
  final String address;
  final String cityZone;
  final String jobRole;
  final String assignedZone;
  final String shiftTiming;
  final String? experience;
  final String? supervisor;
  final String? accountNumber;
  final String? ifscCode;
  final String? upiId;
  final String? paymentType;
  final String idProofType;
  final String idNumber;
  final String? workerPhotoUrl;
  final String? idProofUrl;
  final String? policeVerificationUrl;
  final String loginEmail;
  final bool accountActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String pincode;

  WorkerModel({
    required this.fullName,
    required this.dob,
    required this.gender,
    required this.mobile,
    required this.mobileVerified,
    required this.email,
    required this.address,
    required this.cityZone,
    required this.jobRole,
    required this.assignedZone,
    required this.shiftTiming,
    this.experience,
    this.supervisor,
    this.accountNumber,
    this.ifscCode,
    this.upiId,
    this.paymentType,
    required this.idProofType,
    required this.idNumber,
    this.workerPhotoUrl,
    this.idProofUrl,
    this.policeVerificationUrl,
    required this.loginEmail,
    required this.accountActive,
    required this.createdAt,
    this.updatedAt,
    required this.pincode,
  });

  // Firestore Document मधून Model तयार करा
  factory WorkerModel.fromMap(Map<String, dynamic> map, String docId) {
    return WorkerModel(
      fullName: map['fullName'] ?? map['name'] ?? '', // Assuming name might be fullName
      dob: map['dob'] ?? '',
      gender: map['gender'] ?? 'Male',
      mobile: map['mobile'] ?? '',
      mobileVerified: map['mobileVerified'] ?? false,
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      cityZone: map['cityZone'] ?? '',
      jobRole: map['jobRole'] ?? '',
      assignedZone: map['assignedZone'] ?? '',
      shiftTiming: map['shiftTiming'] ?? '',
      experience: map['experience'],
      supervisor: map['supervisor'],
      accountNumber: map['accountNumber'],
      ifscCode: map['ifscCode'],
      upiId: map['upiId'],
      paymentType: map['paymentType'],
      idProofType: map['idProofType'] ?? 'Aadhar Card',
      idNumber: map['idNumber'] ?? '',
      workerPhotoUrl: map['workerPhotoUrl'],
      idProofUrl: map['idProofUrl'],
      policeVerificationUrl: map['policeVerificationUrl'],
      loginEmail: map['loginEmail'] ?? '',
      accountActive: map['accountActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      pincode: map['pincode'] ?? '',
    );
  }

  // Model मधून Firestore साठी Map तयार करा
Map<String, dynamic> toMap() {
  return {
    'fullName': fullName,
    'name': fullName,
    'dob': dob,
    'gender': gender,
    'mobile': mobile,
    'mobileVerified': mobileVerified,
    'phone': mobile,
    'email': email,
    'address': address,
    'cityZone': cityZone,
    'jobRole': jobRole,        // ✅ Auto-assign साठी
    'assignedZone': assignedZone,
    'shiftTiming': shiftTiming,
    'experience': experience,
    'supervisor': supervisor,
    'accountNumber': accountNumber,
    'ifscCode': ifscCode,
    'upiId': upiId,
    'paymentType': paymentType,
    'idProofType': idProofType,
    'idNumber': idNumber,
    'workerPhotoUrl': workerPhotoUrl,
    'profilePic': workerPhotoUrl,
    'idProofUrl': idProofUrl,
    'policeVerificationUrl': policeVerificationUrl,
    'loginEmail': loginEmail,
    'accountActive': accountActive,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'role': 'Worker',
    'total': 0,
    'solve': 0,
    'pending': 0,
    'join': DateFormat('yyyy-MM-dd').format(createdAt).toString(),
    'workerId': email,
    'pincode': pincode,

    // ✅ हे नवीन ADD करा:
    'isAvailable': false,        // Shift सुरू केल्यावर true
    'latitude': null,            // Live location
    'longitude': null,           // Live location
    'lastLocationUpdate': null,  // Location update time
    'mustChangePassword': true,  // First login password change
  };
}
  // Copy with method - existing worker update करण्यासाठी
  WorkerModel copyWith({
    String? fullName,
    String? dob,
    String? gender,
    String? mobile,
    bool? mobileVerified,
    String? email,
    String? address,
    String? cityZone,
    String? jobRole,
    String? assignedZone,
    String? shiftTiming,
    String? experience,
    String? supervisor,
    String? accountNumber,
    String? ifscCode,
    String? upiId,
    String? paymentType,
    String? idProofType,
    String? idNumber,
    String? workerPhotoUrl,
    String? idProofUrl,
    String? policeVerificationUrl,
    String? loginEmail,
    bool? accountActive,
    DateTime? updatedAt,
    String? pincode,
  }) {
    return WorkerModel(
      fullName: fullName ?? this.fullName,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      mobile: mobile ?? this.mobile,
      mobileVerified: mobileVerified ?? this.mobileVerified,
      email: email ?? this.email,
      address: address ?? this.address,
      cityZone: cityZone ?? this.cityZone,
      jobRole: jobRole ?? this.jobRole,
      assignedZone: assignedZone ?? this.assignedZone,
      shiftTiming: shiftTiming ?? this.shiftTiming,
      experience: experience ?? this.experience,
      supervisor: supervisor ?? this.supervisor,
      accountNumber: accountNumber ?? this.accountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      upiId: upiId ?? this.upiId,
      paymentType: paymentType ?? this.paymentType,
      idProofType: idProofType ?? this.idProofType,
      idNumber: idNumber ?? this.idNumber,
      workerPhotoUrl: workerPhotoUrl ?? this.workerPhotoUrl,
      idProofUrl: idProofUrl ?? this.idProofUrl,
      policeVerificationUrl: policeVerificationUrl ?? this.policeVerificationUrl,
      loginEmail: loginEmail ?? this.loginEmail,
      accountActive: accountActive ?? this.accountActive,
      createdAt: createdAt, // createdAt is not copied or changed
      updatedAt: updatedAt ?? DateTime.now(),
      pincode: pincode ?? this.pincode,
    );
  }
}