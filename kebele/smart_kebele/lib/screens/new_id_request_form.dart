import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:smart_kebele/models/citizen.dart';
import 'package:smart_kebele/models/user.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

class NewIdRequestForm extends StatefulWidget {
  final Citizen citizen;
  final User user;

  const NewIdRequestForm({
    super.key,
    required this.citizen,
    required this.user,
  });

  @override
  State<NewIdRequestForm> createState() => _NewIdRequestFormState();
}

class _NewIdRequestFormState extends State<NewIdRequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _motherNameController = TextEditingController();
  final _picker = ImagePicker();

  DateTime? _selectedDate;
  Uint8List? _profileImageBytes;
  String _requestType = 'new';
  String _paymentMethod = 'office';
  bool _isSubmitting = false;
  bool _hasFamily = false;
  bool _livesInCity = false;
  double _feeAmount = 150.0;
  bool _isUploadingPhoto = false;
  bool _isPhotoSquare = true;
  bool _isCheckingEligibility = false;

  // Store the matching family data if found
  Map<String, dynamic>? _matchingFamilyData;
  String? _matchingFamilyId;

  // Define the custom blue color
  final Color customBlue = const Color(0xFF033D8F);

  // Add a timer for debouncing
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fullNameController.text = widget.citizen.fullName;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _motherNameController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkEligibility() async {
    if (_motherNameController.text.trim().isEmpty) {
      setState(() {
        _hasFamily = false;
        _livesInCity = false;
        _matchingFamilyData = null;
        _matchingFamilyId = null;
      });
      return;
    }

    setState(() => _isCheckingEligibility = true);

    // Reset matching family data
    _matchingFamilyData = null;
    _matchingFamilyId = null;
    _hasFamily = false;
    _livesInCity = false;

    try {
      // Get the mother's name from the form
      String motherNameToCheck = _motherNameController.text.trim();
      debugPrint('Checking eligibility for mother name: "$motherNameToCheck"');

      // First, try exact match (case-insensitive)
      final allFamilies = await FirebaseFirestore.instance
          .collection('families')
          .limit(200)
          .get();

      debugPrint('Searching in ${allFamilies.docs.length} families');

      bool foundMatch = false;
      int matchScore = 0;

      for (final familyDoc in allFamilies.docs) {
        final familyData = familyDoc.data();
        final registeredMotherName = familyData['motherName']?.toString() ?? '';

        if (registeredMotherName.isEmpty) continue;

        // Convert to lowercase for comparison
        final enteredName = motherNameToCheck.toLowerCase().trim();
        final dbName = registeredMotherName.toLowerCase().trim();

        // 1. Check for exact match (after normalization)
        if (_normalizeName(enteredName) == _normalizeName(dbName)) {
          debugPrint('Exact match found: $registeredMotherName');
          _processMatch(familyDoc);
          foundMatch = true;
          break;
        }

        // 2. Check if names are similar
        final similarity = _calculateSimilarity(enteredName, dbName);
        if (similarity > matchScore) {
          matchScore = similarity;
          _matchingFamilyData = familyData;
          _matchingFamilyId = familyDoc.id;
        }
      }

      // If no exact match but found a similar one with high enough score
      if (!foundMatch && matchScore > 70) {
        debugPrint('Similar match found with score: $matchScore%');
        _hasFamily = true;
        _checkAddress(_matchingFamilyData!);
      } else if (matchScore > 0) {
        debugPrint('Best similarity score: $matchScore% (needs > 70%)');
      }

      debugPrint(
          'Eligibility result: HasFamily=$_hasFamily, LivesInCity=$_livesInCity');
    } catch (e) {
      debugPrint('Error checking eligibility: $e');
      _showError('Failed to check eligibility. Please try again.');
    } finally {
      setState(() {
        _isCheckingEligibility = false;
      });
    }
  }

  String _normalizeName(String name) {
    // Remove extra spaces and normalize
    return name.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
  }

  int _calculateSimilarity(String name1, String name2) {
    if (name1.isEmpty || name2.isEmpty) return 0;

    // Normalize names
    final n1 = _normalizeName(name1);
    final n2 = _normalizeName(name2);

    // Exact match
    if (n1 == n2) return 100;

    // Contains match
    if (n1.contains(n2) || n2.contains(n1)) return 90;

    // Split into words
    final words1 = n1.split(' ');
    final words2 = n2.split(' ');

    // Check first name match
    if (words1.isNotEmpty && words2.isNotEmpty && words1[0] == words2[0]) {
      return 80;
    }

    // Check last name match
    if (words1.length > 1 && words2.length > 1 && words1.last == words2.last) {
      return 70;
    }

    // Check any word match
    for (final word1 in words1) {
      if (word1.length < 3) continue;
      for (final word2 in words2) {
        if (word2.length < 3) continue;
        if (word1 == word2) {
          return 60;
        }
      }
    }

    return 0;
  }

  void _processMatch(QueryDocumentSnapshot familyDoc) {
    final familyData = familyDoc.data() as Map<String, dynamic>;
    _matchingFamilyData = familyData;
    _matchingFamilyId = familyDoc.id;
    _hasFamily = true;

    debugPrint('✅ Family match found: ${familyDoc.id}');
    debugPrint('✅ Father: ${familyData['fatherName']}');
    debugPrint('✅ Mother: ${familyData['motherName']}');

    // Check address for Addis Ababa
    _checkAddress(familyData);
  }

  void _checkAddress(Map<String, dynamic> familyData) {
    String addressText = '';

    // Check different possible address fields
    if (familyData['address'] is Map<String, dynamic>) {
      final address = familyData['address'] as Map<String, dynamic>;
      addressText = (address['city']?.toString() ??
              address['town']?.toString() ??
              address['kebele']?.toString() ??
              address.toString())
          .toLowerCase();
    } else if (familyData['city'] != null) {
      addressText = familyData['city'].toString().toLowerCase();
    } else if (familyData['kebele'] != null) {
      addressText = familyData['kebele'].toString().toLowerCase();
    } else if (familyData['addressText'] != null) {
      addressText = familyData['addressText'].toString().toLowerCase();
    }

    // Check if address contains Addis Ababa indicators
    final addisIndicators = [
      'addis',
      'addis ababa',
      'addisababa',
      'adiss',
      'adiss abeba',
      'አዲስ',
      'አዲስ አበባ'
    ];

    _livesInCity = false;
    for (final indicator in addisIndicators) {
      if (addressText.contains(indicator)) {
        _livesInCity = true;
        break;
      }
    }

    debugPrint('Address check: "$addressText" -> Lives in city: $_livesInCity');
  }

  void _onMotherNameChanged(String value) {
    // Cancel previous timer
    _debounceTimer?.cancel();

    // Start a new timer for debouncing
    _debounceTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted && _motherNameController.text.trim().isNotEmpty) {
        _checkEligibility();
      }
    });

    // Update UI immediately
    if (value.trim().isEmpty) {
      setState(() {
        _hasFamily = false;
        _livesInCity = false;
        _matchingFamilyData = null;
      });
    }
  }

  Future<void> _manualCheckEligibility() async {
    if (_motherNameController.text.trim().isEmpty) {
      _showError('Please enter mother\'s name first');
      return;
    }
    await _checkEligibility();
  }

  Future<void> _pickImage() async {
    try {
      final source = ImageSource.gallery;

      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();

        // Decode image to check dimensions
        final image = await decodeImageFromList(bytes);
        final isSquare =
            (image.width - image.height).abs() <= 50; // Allow small tolerance

        setState(() {
          _profileImageBytes = bytes;
          _isPhotoSquare = isSquare;
        });

        if (!isSquare) {
          _showWarning(
              'Photo is not square (4x4). Please upload a square photo for best results.');
        }
      }
    } catch (e) {
      _showError('Failed to pick image: ${e.toString()}');
    }
  }

  Future<String?> _uploadPhoto() async {
    if (_profileImageBytes == null) return null;

    setState(() => _isUploadingPhoto = true);

    try {
      final fileName =
          '${widget.user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref =
          FirebaseStorage.instance.ref().child('kebele_photos').child(fileName);

      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': widget.user.id,
          'uploadedAt': DateTime.now().toIso8601String(),
          'citizenName': widget.citizen.fullName,
          'photoType': '4x4_kebele_id',
        },
      );

      await ref.putData(_profileImageBytes!, metadata);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading photo: $e');
      _showError('Photo upload failed. Please try again.');
      return null;
    } finally {
      setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      _showError('Please select your date of birth');
      return;
    }

    if (_profileImageBytes == null) {
      _showError('Please upload your photo');
      return;
    }

    // Re-check eligibility with current mother name if not already checked
    final motherName = _motherNameController.text.trim();
    if (motherName.isEmpty) {
      _showError('Please enter your mother\'s name');
      return;
    }

    if (!_hasFamily || _matchingFamilyData == null) {
      // Try to find family match one more time
      await _checkEligibility();

      if (!_hasFamily) {
        _showError(
            'No registered family found for mother: $motherName\n\nPlease register your family first.');
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      // 1. Upload photo
      final photoUrl = await _uploadPhoto();
      if (photoUrl == null) throw Exception('Photo upload failed');

      // 2. Create request document WITH FAMILY INFORMATION
      final requestData = {
        'citizenId': widget.user.id,
        'citizenName': _fullNameController.text.trim(),
        'motherName': motherName,
        'birthDate': _selectedDate,
        'photoUrl': photoUrl,
        'requestType': _requestType,
        'status': 'pending',
        'feeAmount': _feeAmount,
        'paymentMethod': _paymentMethod,
        'paymentStatus': 'pending',
        'verifiedCity': _livesInCity,
        'verifiedFamily': _hasFamily,
        'isPhotoSquare': _isPhotoSquare,
        'requestDate': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
        'processedDate': null,
        'adminNotes': null,
        'rejectionReason': null,
        'familyId': _matchingFamilyId,
        'familyData': _matchingFamilyData,
        'address': _matchingFamilyData?['address'] ??
            _matchingFamilyData?['city'] ??
            'Addis Ababa',
      };

      final requestRef = await FirebaseFirestore.instance
          .collection('kebeleRequests')
          .add(requestData);

      // 3. Create notifications
      await _createNotification(
        userId: widget.user.id,
        title: 'ID Request Submitted',
        message:
            'Your ID request #${requestRef.id.substring(0, 8)} has been submitted successfully and is under review.',
        type: 'request_submitted',
        requestId: requestRef.id,
      );

      await _notifyAdmins(requestRef.id);

      _showSuccess(
          'Application submitted successfully!\n\nYour request ID: ${requestRef.id.substring(0, 8)}\nFamily verified: ${_matchingFamilyData?['fatherName'] ?? 'Unknown'} Family');

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      _showError('Submission failed: ${e.toString()}');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? requestId,
  }) async {
    try {
      final notificationData = {
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'data': {
          'requestType': _requestType,
          'feeAmount': _feeAmount,
          if (requestId != null) 'requestId': requestId,
          'citizenName': _fullNameController.text.trim(),
          'familyId': _matchingFamilyId,
        },
      };

      await FirebaseFirestore.instance
          .collection('notifications')
          .add(notificationData);

      debugPrint('Notification created for user: $userId');
    } catch (e) {
      debugPrint('Error creating notification: $e');
    }
  }

  Future<void> _notifyAdmins(String requestId) async {
    try {
      final adminQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      for (final adminDoc in adminQuery.docs) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'userId': adminDoc.id,
          'title': 'New ID Request',
          'message':
              'New ID request submitted by ${_fullNameController.text.trim()} (Family: ${_matchingFamilyData?['fatherName'] ?? 'Unknown'})',
          'type': 'new_request',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
          'data': {
            'requestId': requestId,
            'citizenId': widget.user.id,
            'citizenName': _fullNameController.text.trim(),
            'requestType': _requestType,
            'priority': 'high',
            'familyId': _matchingFamilyId,
            'motherName': _motherNameController.text.trim(),
          },
        });
      }

      debugPrint('Notifications sent to ${adminQuery.docs.length} admins');
    } catch (e) {
      debugPrint('Error notifying admins: $e');
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: customBlue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showWarning(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange.shade50,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.orange.shade300),
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Success!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(message),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    const double squareSize = 150;

    if (_profileImageBytes == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: squareSize,
              height: squareSize,
              decoration: BoxDecoration(
                color: customBlue.withOpacity(0.05),
                border: Border.all(
                  color: customBlue.withOpacity(0.3),
                  width: 2,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 48,
                    color: customBlue.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '4x4 Photo',
                    style: TextStyle(
                      color: customBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Upload 4x4 Passport Photo',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Square photo required for kebele ID\nRecommended: White background, front view',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isUploadingPhoto) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: customBlue,
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),
            Text(
              'Uploading 4x4 Photo...',
              style: TextStyle(
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: squareSize,
          height: squareSize,
          decoration: BoxDecoration(
            border: Border.all(
              color: _isPhotoSquare ? Colors.green : Colors.orange,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Image.memory(
              _profileImageBytes!,
              fit: BoxFit.cover,
              width: squareSize,
              height: squareSize,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:
                _isPhotoSquare ? Colors.green.shade50 : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isPhotoSquare
                  ? Colors.green.shade200
                  : Colors.orange.shade200,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isPhotoSquare
                    ? Icons.check_circle
                    : Icons.warning_amber_rounded,
                size: 16,
                color: _isPhotoSquare ? Colors.green : Colors.orange,
              ),
              const SizedBox(width: 6),
              Text(
                _isPhotoSquare ? '4x4 Photo ✓' : 'Not perfect 4x4',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _isPhotoSquare
                      ? Colors.green.shade800
                      : Colors.orange.shade800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _isUploadingPhoto ? null : _pickImage,
          icon: Icon(Icons.edit, size: 16, color: customBlue),
          label: Text(
            'Change Photo',
            style: TextStyle(color: customBlue),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFF5F5F7);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Kebele ID Application'),
        backgroundColor: customBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Eligibility Status Card
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.verified_outlined, color: customBlue),
                          const SizedBox(width: 8),
                          Text(
                            'Family Verification',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.grey.shade900,
                            ),
                          ),
                          const Spacer(),
                          if (!_isCheckingEligibility)
                            IconButton(
                              icon: Icon(Icons.refresh, size: 20),
                              onPressed: _manualCheckEligibility,
                              tooltip: 'Re-check eligibility',
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Instructions
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: customBlue.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Enter your mother\'s name to check family registration. System will automatically check after you stop typing.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (_isCheckingEligibility)
                        Column(
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: customBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Checking family registration in Firebase...',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Searching for: "${_motherNameController.text}"',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            _buildEligibilityStatusItem(
                              'Family Registration',
                              _hasFamily,
                              _hasFamily
                                  ? '✅ Family found: ${_matchingFamilyData?['fatherName'] ?? "Unknown"} Family'
                                  : '❌ No family found. Check spelling or register family first.',
                            ),
                            const SizedBox(height: 12),
                            _buildEligibilityStatusItem(
                              'Addis Ababa Address',
                              true,
                              _livesInCity
                                  ? '✅ Address verified in Addis Ababa'
                                  : '⚠️ Address not found in Addis Ababa',
                            ),
                            if (_hasFamily && _matchingFamilyData != null)
                              Container(
                                margin: const EdgeInsets.only(top: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.green.shade100),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Matched Family Details:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green.shade800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Father: ${_matchingFamilyData!['fatherName'] ?? 'Unknown'}',
                                      style: TextStyle(
                                          color: Colors.grey.shade700),
                                    ),
                                    Text(
                                      'Mother: ${_matchingFamilyData!['motherName'] ?? 'Unknown'}',
                                      style: TextStyle(
                                          color: Colors.grey.shade700),
                                    ),
                                    if (_matchingFamilyData!['address'] != null)
                                      Text(
                                        'Address: ${_matchingFamilyData!['address'] is Map ? (_matchingFamilyData!['address']['city'] ?? _matchingFamilyData!['address'].toString()) : _matchingFamilyData!['address'].toString()}',
                                        style: TextStyle(
                                            color: Colors.grey.shade700),
                                      ),
                                  ],
                                ),
                              ),
                            if (!_hasFamily &&
                                _motherNameController.text.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: ElevatedButton.icon(
                                  onPressed: _manualCheckEligibility,
                                  icon: Icon(Icons.search, size: 18),
                                  label: Text('Search Again'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        customBlue.withOpacity(0.1),
                                    foregroundColor: customBlue,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    elevation: 0,
                                    minimumSize: Size(double.infinity, 36),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Request Type
              Text(
                "Application's Type",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(context).copyWith(
                  canvasColor: Colors.white,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonFormField<String>(
                    value: _requestType,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    dropdownColor: Colors.white,
                    icon: Icon(Icons.arrow_drop_down_rounded,
                        color: Colors.black87),
                    items: [
                      DropdownMenuItem(
                        value: 'new',
                        child: Text(
                          'New ID Application',
                          style: TextStyle(color: Colors.black87, fontSize: 16),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'renewal',
                        child: Text(
                          'ID Renewal',
                          style: TextStyle(color: Colors.black87, fontSize: 16),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'replacement',
                        child: Text(
                          'ID Replacement',
                          style: TextStyle(color: Colors.black87, fontSize: 16),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _requestType = value!;
                        _feeAmount = value == 'new' ? 150.0 : 100.0;
                      });
                    },
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 16,
                    ),
                    selectedItemBuilder: (BuildContext context) {
                      return ['new', 'renewal', 'replacement']
                          .map((String value) {
                        return Text(
                          value == 'new'
                              ? 'New ID Application'
                              : value == 'renewal'
                                  ? 'ID Renewal'
                                  : 'ID Replacement',
                          style: TextStyle(color: Colors.black87, fontSize: 16),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Full Name
              Text(
                'Full Name',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextFormField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Icon(Icons.person_outline, color: customBlue),
                    hintText: 'Raymanat Girma',
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 16),
                  ),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'This field is required' : null,
                  style: TextStyle(color: Colors.grey.shade900),
                ),
              ),
              const SizedBox(height: 16),

              // Mother's Name
              Text(
                "Mother's Name *",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextFormField(
                  controller: _motherNameController,
                  onChanged: _onMotherNameChanged,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Icon(Icons.woman_outlined, color: customBlue),
                    hintText: "Enter Mother's full name exactly as registered",
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 16),
                    suffixIcon: _isCheckingEligibility
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: customBlue,
                            ),
                          )
                        : _hasFamily
                            ? Icon(Icons.check_circle, color: Colors.green)
                            : _motherNameController.text.isNotEmpty
                                ? Icon(Icons.error_outline,
                                    color: Colors.orange)
                                : null,
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return 'This field is required';

                    if (!_isCheckingEligibility &&
                        !_hasFamily &&
                        value.isNotEmpty) {
                      return 'No family found with this mother\'s name';
                    }

                    return null;
                  },
                  style: TextStyle(color: Colors.grey.shade900),
                ),
              ),
              const SizedBox(height: 8),
              if (_motherNameController.text.isNotEmpty &&
                  !_hasFamily &&
                  !_isCheckingEligibility)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ No family found. Please check:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '1. Spelling matches exactly (case-sensitive)\n'
                      '2. Family is registered in the system\n'
                      '3. Try different name variations',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange.shade600,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // Date of Birth
              Text(
                'Date of birth',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _selectDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_outlined, color: customBlue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedDate == null
                              ? 'Select your Date of birth'
                              : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                          style: TextStyle(
                            fontSize: 16,
                            color: _selectedDate == null
                                ? Colors.grey.shade400
                                : Colors.grey.shade900,
                          ),
                        ),
                      ),
                      if (_selectedDate != null)
                        IconButton(
                          icon: Icon(Icons.clear_rounded,
                              size: 20, color: Colors.grey.shade600),
                          onPressed: () {
                            setState(() => _selectedDate = null);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Photo Upload Section
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.photo_camera, color: customBlue),
                          const SizedBox(width: 8),
                          Text(
                            '4x4 Passport Photo',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.grey.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Upload a square passport-style photo with white background',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: _isUploadingPhoto ? null : _pickImage,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade200,
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: _buildImagePreview(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: customBlue.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: customBlue.withOpacity(0.1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Photo Requirements:',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: customBlue,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildRequirementItem('Square format (4x4)'),
                            _buildRequirementItem('White background'),
                            _buildRequirementItem(
                                'Front view, face clearly visible'),
                            _buildRequirementItem('No sunglasses or hats'),
                            _buildRequirementItem('Good lighting, no shadows'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Fee Information
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Service Fee',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Amount',
                              style: TextStyle(
                                color: Colors.grey.shade900,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Payment at kebele office',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'ETB ${_feeAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Payment can be made at the kebele office after approval',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (_isSubmitting ||
                          _isUploadingPhoto ||
                          !_hasFamily ||
                          _motherNameController.text.isEmpty)
                      ? null
                      : _submitRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        !_hasFamily ? Colors.grey.shade300 : customBlue,
                    foregroundColor:
                        !_hasFamily ? Colors.grey.shade500 : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting || _isUploadingPhoto
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_outlined, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              !_hasFamily
                                  ? 'Family Verification Required'
                                  : 'Submit Application',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEligibilityStatusItem(
      String label, bool isValid, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isValid ? Colors.green : Colors.red,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isValid ? Icons.check_rounded : Icons.close_rounded,
            size: 16,
            color: Colors.white,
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
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: isValid ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementItem(String text) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(Icons.check_circle,
                size: 14, color: customBlue.withOpacity(0.7)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ));
  }
}
