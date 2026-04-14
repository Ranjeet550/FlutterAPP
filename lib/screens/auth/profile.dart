import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../providers/auth.dart';
import '../../services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Profile extends StatefulWidget {
  const Profile({Key? key}) : super(key: key);

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;
  File? _selectedImage;
  String? _profileImageUrl;
  String _selectedGender = 'Male';
  String _selectedLocation = '';
  String _selectedLocationId = '';
  String _userRole = '';
  int _roleId = 0;
  int _locationId = 0;

  Map<String, dynamic> _userData = {};
  List<Map<String, dynamic>> _locations = [];
  List<Map<String, dynamic>> _roles = [];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when returning to this screen
    _loadLocations().then((_) => _loadUserData());
  }

  Future<void> _initializeData() async {
    try {
      setState(() => _isLoading = true);
      // Load locations and roles first
      await Future.wait([
        _loadLocations(),
        _loadRoles(),
      ]);
      // Then load user data so location name can be resolved
      await _loadUserData();
    } catch (e) {
      print('Error initializing data: $e');
      _showError('Failed to load profile data');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId') ?? 0;
      
      if (userId == 0) {
        _showError('User ID not found. Please login again.');
        setState(() => _isLoading = false);
        return;
      }

      print('=== FETCHING FRESH USER DATA FROM API ===');
      print('User ID: $userId');
      
      final response = await Api.get('/User/$userId');
      print('API Response Status: ${response.statusCode}');
      print('API Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Successfully parsed user data from API');
        print('Data keys: ${data.keys.toList()}');
        
        // Construct full image URL
        String? imageUrl;
        if (data['profilePicturePath'] != null && 
            data['profilePicturePath'].toString().isNotEmpty) {
          final imagePath = data['profilePicturePath'].toString();
          print('Profile picture path from API: $imagePath');
          
          if (imagePath.startsWith('http')) {
            imageUrl = imagePath;
          } else {
            final apiUrl = dotenv.env['VITE_API_BASE_URL'] ?? 'http://10.220.218.173:5282';
            final cleanPath = imagePath.replaceFirst('image/', '');
            imageUrl = '$apiUrl/image/$cleanPath';
          }
          print('Constructed image URL: $imageUrl');
        }
        
        // Find location name from locations list
        String locationName = '';
        int locationId = data['locationId'] ?? 0;
        if (locationId > 0 && _locations.isNotEmpty) {
          final location = _locations.firstWhere(
            (loc) => loc['locationId'] == locationId,
            orElse: () => {},
          );
          locationName = location['locationName'] ?? '';
          print('Found location name: $locationName for locationId: $locationId');
        }
        
        setState(() {
          _userData = data;
          _firstNameController.text = data['firstName'] ?? '';
          _middleNameController.text = data['middleName'] ?? '';
          _lastNameController.text = data['lastName'] ?? '';
          _mobileController.text = data['mobileNo'] ?? '';
          _addressController.text = data['address'] ?? '';
          
          // Normalize gender to 'Male' or 'Female'
          String genderValue = data['gender'] ?? 'Male';
          if (genderValue.toLowerCase() == 'male') {
            _selectedGender = 'Male';
          } else if (genderValue.toLowerCase() == 'female') {
            _selectedGender = 'Female';
          } else {
            _selectedGender = 'Male';
          }
          
          _selectedLocation = locationName;
          _selectedLocationId = locationId.toString();
          _locationId = locationId;
          _profileImageUrl = imageUrl;
          _userRole = data['roleName'] ?? 'User';
          _roleId = data['roleId'] ?? 0;
          _isLoading = false;
          print('✓ Profile data updated from API');
          print('Location set to: $_selectedLocation');
        });
      } else if (response.statusCode == 401) {
        _showError('Session expired. Please login again.');
        setState(() => _isLoading = false);
      } else {
        _showError('Failed to load user data: ${response.statusCode}');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error loading user data: $e');
      _showError('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLocations() async {
    try {
      final response = await Api.get('/Location');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final locationList = data is List ? data : [data];
        setState(() {
          _locations = List<Map<String, dynamic>>.from(locationList);
        });
        print('Locations loaded: ${_locations.length}');
      } else {
        print('Failed to load locations: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading locations: $e');
    }
  }

  Future<void> _loadRoles() async {
    try {
      final response = await Api.get('/Roles');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final roleList = data is List ? data : [data];
        setState(() {
          _roles = List<Map<String, dynamic>>.from(roleList);
        });
        print('Roles loaded: ${_roles.length}');
      } else {
        print('Failed to load roles: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading roles: $e');
    }
  }

  Future<void> _pickImage() async {
    try {
      print('Opening image picker...');
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        print('Image selected: ${pickedFile.path}');
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
        _showSuccess('Image selected. Click "Upload Picture" to save.');
      } else {
        print('No image selected');
      }
    } catch (e) {
      print('Error picking image: $e');
      _showError('Error selecting image: $e');
    }
  }

  Future<void> _uploadProfilePicture() async {
    if (_selectedImage == null) {
      _showError('No image selected');
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId') ?? 0;
      print('Uploading image for userId: $userId');
      print('Image path: ${_selectedImage!.path}');
      print('Image size: ${_selectedImage!.lengthSync()} bytes');

      final response = await Api.multipartRequest(
        'PUT',
        '/User/updateProfilePicture/$userId',
        _selectedImage!,
      );

      print('Upload Response Status: ${response.statusCode}');
      print('Upload Response Body: ${response.body}');

      if (response.statusCode == 200) {
        _showSuccess('Profile picture updated successfully');
        setState(() => _selectedImage = null);
        await Future.delayed(const Duration(milliseconds: 500));
        _loadUserData();
      } else if (response.statusCode == 400) {
        _showError('Bad request: ${response.body}');
      } else if (response.statusCode == 401) {
        _showError('Unauthorized. Please login again.');
      } else {
        _showError('Failed to update profile picture: ${response.statusCode}');
      }
    } catch (e) {
      print('Error uploading image: $e');
      _showError('Error uploading image: $e');
    }
  }

  Future<void> _updateProfile() async {
    try {
      setState(() => _isSaving = true);
      
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId') ?? 0;
      print('Updating profile for userId: $userId');

      final payload = {
        'userId': userId,
        'userName': _userData['userName'] ?? '',
        'firstName': _firstNameController.text.trim(),
        'middleName': _middleNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'gender': _selectedGender,
        'roleId': _roleId,
        'locationId': _locationId,
        'address': _addressController.text.trim(),
        'mobileNo': _mobileController.text.trim(),
      };

      print('Update payload: $payload');

      final response = await Api.put('/User/edit/$userId', payload);

      print('Update Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        _showSuccess('Profile updated successfully');
        
        setState(() {
          _userData['firstName'] = _firstNameController.text;
          _userData['middleName'] = _middleNameController.text;
          _userData['lastName'] = _lastNameController.text;
          _userData['gender'] = _selectedGender;
          _userData['mobileNo'] = _mobileController.text;
          _userData['address'] = _addressController.text;
          _userData['locationName'] = _selectedLocation;
          _isEditing = false;
          _isSaving = false;
        });
      } else {
        _showError('Failed to update profile: ${response.statusCode}');
        setState(() => _isSaving = false);
      }
    } catch (e) {
      print('Error updating profile: $e');
      _showError('Error updating profile: $e');
      setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;
    final isTablet = size.width >= 600 && size.width < 1024;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
              ),
              const SizedBox(height: 16),
              Text(
                'Loading profile...',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        elevation: 0,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              print('Manually refreshing profile data...');
              _loadUserData();
            },
            tooltip: 'Refresh',
          ),
          // Edit/Cancel button
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () => setState(() => _isEditing = !_isEditing),
            tooltip: _isEditing ? 'Cancel' : 'Edit',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header with profile image (no background)
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: isMobile ? 24 : 32,
                horizontal: isMobile ? 16 : 24,
              ),
              child: Column(
                children: [
                  // Profile Picture
                  Center(
                    child: Stack(
                      children: [
                        GestureDetector(
                          onTap: _isEditing ? _pickImage : null,
                          child: Container(
                            width: isMobile ? 120 : 140,
                            height: isMobile ? 120 : 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colorScheme.primary,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _selectedImage != null
                                  ? Image.file(_selectedImage!, fit: BoxFit.cover)
                                  : _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                                      ? Image.network(
                                          _profileImageUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            print('Error loading image: $error');
                                            return Container(
                                              color: colorScheme.primaryContainer,
                                              child: Icon(
                                                Icons.person,
                                                size: isMobile ? 60 : 70,
                                                color: colorScheme.primary,
                                              ),
                                            );
                                          },
                                          loadingBuilder: (context, child, loadingProgress) {
                                            if (loadingProgress == null) return child;
                                            return Container(
                                              color: colorScheme.primaryContainer,
                                              child: Center(
                                                child: CircularProgressIndicator(
                                                  value: loadingProgress.expectedTotalBytes != null
                                                      ? loadingProgress.cumulativeBytesLoaded /
                                                          loadingProgress.expectedTotalBytes!
                                                      : null,
                                                  valueColor: AlwaysStoppedAnimation<Color>(
                                                    colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                      : Container(
                                          color: colorScheme.primaryContainer,
                                          child: Icon(
                                            Icons.person,
                                            size: isMobile ? 60 : 70,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                            ),
                          ),
                        ),
                        if (_isEditing)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorScheme.secondary,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.camera_alt,
                                  color: colorScheme.onSecondary,
                                  size: isMobile ? 20 : 24,
                                ),
                                onPressed: _pickImage,
                                iconSize: isMobile ? 20 : 24,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // User name and role
                  Text(
                    _userData['userName'] ?? 'User',
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: isMobile ? 20 : 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _userRole,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.7),
                      fontSize: isMobile ? 12 : 14,
                    ),
                  ),
                ],
              ),
            ),
            // Image upload buttons
            if (_selectedImage != null && _isEditing)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _uploadProfilePicture,
                        icon: const Icon(Icons.upload),
                        label: const Text('Upload'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _selectedImage = null),
                        icon: const Icon(Icons.close),
                        label: const Text('Cancel'),
                      ),
                    ),
                  ],
                ),
              ),
            // Profile Information Card
            Padding(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colorScheme.outline.withOpacity(0.2),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section title
                      Text(
                        'Personal Information',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          fontSize: isMobile ? 14 : 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Grid layout for fields
                      if (isMobile)
                        Column(
                          children: [
                            _buildCompactField(
                              label: 'Username',
                              value: _userData['userName'] ?? 'N/A',
                              enabled: false,
                              colorScheme: colorScheme,
                            ),
                            const SizedBox(height: 12),
                            _buildCompactField(
                              label: 'First Name',
                              controller: _firstNameController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                            ),
                            const SizedBox(height: 12),
                            _buildCompactField(
                              label: 'Last Name',
                              controller: _lastNameController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                            ),
                            const SizedBox(height: 12),
                            _buildCompactField(
                              label: 'Mobile',
                              controller: _mobileController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                            ),
                            const SizedBox(height: 12),
                            // Gender, Role, Location in one row
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Gender',
                                    value: _selectedGender,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                    isDropdown: _isEditing,
                                    onDropdownChange: _isEditing
                                        ? (value) => setState(() => _selectedGender = value ?? 'Male')
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Role',
                                    value: _userRole,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Location',
                                    value: _selectedLocation.isEmpty ? 'Not set' : _selectedLocation,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                    isLocationDropdown: _isEditing,
                                    onLocationChange: _isEditing
                                        ? (value) {
                                            if (value != null) {
                                              final selectedLoc = _locations.firstWhere(
                                                (loc) => loc['locationId']?.toString() == value,
                                                orElse: () => {},
                                              );
                                              setState(() {
                                                _selectedLocationId = value;
                                                _locationId = int.tryParse(value) ?? 0;
                                                _selectedLocation = selectedLoc['locationName'] ?? '';
                                              });
                                            }
                                          }
                                        : null,
                                    locations: _locations,
                                    selectedLocationId: _selectedLocationId,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildCompactField(
                              label: 'Address',
                              controller: _addressController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                              maxLines: 2,
                            ),
                          ],
                        )
                      else if (isTablet)
                        Column(
                          children: [
                            // Row 1: Username, Role
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Username',
                                    value: _userData['userName'] ?? 'N/A',
                                    enabled: false,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Role',
                                    value: _userRole,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 2: First Name, Last Name
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'First Name',
                                    controller: _firstNameController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Last Name',
                                    controller: _lastNameController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 3: Mobile, Gender
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Mobile',
                                    controller: _mobileController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Gender',
                                    value: _selectedGender,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                    isDropdown: _isEditing,
                                    onDropdownChange: _isEditing
                                        ? (value) => setState(() => _selectedGender = value ?? 'Male')
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 4: Location
                            _buildCompactField(
                              label: 'Location',
                              value: _selectedLocation.isEmpty ? 'Not set' : _selectedLocation,
                              enabled: false,
                              colorScheme: colorScheme,
                              isLocationDropdown: _isEditing,
                              onLocationChange: _isEditing
                                  ? (value) {
                                      if (value != null) {
                                        final selectedLoc = _locations.firstWhere(
                                          (loc) => loc['locationId']?.toString() == value,
                                          orElse: () => {},
                                        );
                                        setState(() {
                                          _selectedLocationId = value;
                                          _locationId = int.tryParse(value) ?? 0;
                                          _selectedLocation = selectedLoc['locationName'] ?? '';
                                        });
                                      }
                                    }
                                  : null,
                              locations: _locations,
                              selectedLocationId: _selectedLocationId,
                            ),
                            const SizedBox(height: 12),
                            // Row 5: Address
                            _buildCompactField(
                              label: 'Address',
                              controller: _addressController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                              maxLines: 2,
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            // Row 1: Username, Role, Gender
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Username',
                                    value: _userData['userName'] ?? 'N/A',
                                    enabled: false,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Role',
                                    value: _userRole,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Gender',
                                    value: _selectedGender,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                    isDropdown: _isEditing,
                                    onDropdownChange: _isEditing
                                        ? (value) => setState(() => _selectedGender = value ?? 'Male')
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 2: First Name, Middle Name, Last Name
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'First Name',
                                    controller: _firstNameController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Middle Name',
                                    controller: _middleNameController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Last Name',
                                    controller: _lastNameController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 3: Mobile, Location
                            Row(
                              children: [
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Mobile',
                                    controller: _mobileController,
                                    enabled: _isEditing,
                                    colorScheme: colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildCompactField(
                                    label: 'Location',
                                    value: _selectedLocation.isEmpty ? 'Not set' : _selectedLocation,
                                    enabled: false,
                                    colorScheme: colorScheme,
                                    isLocationDropdown: _isEditing,
                                    onLocationChange: _isEditing
                                        ? (value) {
                                            if (value != null) {
                                              final selectedLoc = _locations.firstWhere(
                                                (loc) => loc['locationId']?.toString() == value,
                                                orElse: () => {},
                                              );
                                              setState(() {
                                                _selectedLocationId = value;
                                                _locationId = int.tryParse(value) ?? 0;
                                                _selectedLocation = selectedLoc['locationName'] ?? '';
                                              });
                                            }
                                          }
                                        : null,
                                    locations: _locations,
                                    selectedLocationId: _selectedLocationId,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Row 4: Address
                            _buildCompactField(
                              label: 'Address',
                              controller: _addressController,
                              enabled: _isEditing,
                              colorScheme: colorScheme,
                              maxLines: 2,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Save button
            if (_isEditing)
              Padding(
                padding: EdgeInsets.all(isMobile ? 12 : 16),
                child: IconButton(
                  onPressed: _isSaving ? null : _updateProfile,
                  iconSize: 40,
                  icon: _isSaving
                      ? SizedBox(
                          height: 32,
                          width: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.save,
                          size: 40,
                          color: colorScheme.primary,
                        ),
                  tooltip: 'Save Changes',
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactField({
    required String label,
    String? value,
    TextEditingController? controller,
    required bool enabled,
    required ColorScheme colorScheme,
    int maxLines = 1,
    bool isDropdown = false,
    Function(String?)? onDropdownChange,
    bool isLocationDropdown = false,
    Function(String?)? onLocationChange,
    List<Map<String, dynamic>>? locations,
    String? selectedLocationId,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colorScheme.outline,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 4),
        if (isLocationDropdown && locations != null)
          DropdownButtonFormField<String>(
            value: selectedLocationId?.isEmpty ?? true ? null : selectedLocationId,
            items: locations
                .map<DropdownMenuItem<String>>((loc) {
                  final locId = loc['locationId']?.toString() ?? '';
                  final locName = loc['locationName'] ?? 'Unknown';
                  return DropdownMenuItem<String>(
                    value: locId,
                    child: SizedBox(
                      width: 150,
                      child: Text(
                        locName,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  );
                })
                .toList(),
            onChanged: onLocationChange,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Select',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.primary,
                  width: 1.5,
                ),
              ),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          )
        else if (isDropdown)
          DropdownButtonFormField<String>(
            value: value ?? 'Male',
            items: const [
              DropdownMenuItem(value: 'Male', child: Text('Male', style: TextStyle(fontSize: 13))),
              DropdownMenuItem(value: 'Female', child: Text('Female', style: TextStyle(fontSize: 13))),
            ],
            onChanged: onDropdownChange,
            decoration: InputDecoration(
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.primary,
                  width: 1.5,
                ),
              ),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          )
        else if (controller != null)
          TextFormField(
            controller: controller,
            enabled: enabled,
            maxLines: maxLines,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Enter $label',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.primary,
                  width: 1.5,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.1),
                  width: 1,
                ),
              ),
              filled: true,
              fillColor: enabled
                  ? colorScheme.surface
                  : colorScheme.primaryContainer.withOpacity(0.2),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: colorScheme.primaryContainer.withOpacity(0.2),
              border: Border.all(
                color: colorScheme.outline.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Text(
              value ?? 'N/A',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
            ),
          ),
      ],
    );
  }
}
