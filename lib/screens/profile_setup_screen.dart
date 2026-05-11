import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_tinder_clone_app/common/color_constants.dart';
import 'package:flutter_tinder_clone_app/models/user_model.dart';
import 'package:flutter_tinder_clone_app/screens/home_page_screen.dart';
import 'package:flutter_tinder_clone_app/services/api_service.dart';

class ProfileSetupScreen extends StatefulWidget {
  final UserModel user;
  final List<XFile>? initialImages;
  const ProfileSetupScreen({
    Key? key,
    required this.user,
    this.initialImages,
  }) : super(key: key);

  @override
  _ProfileSetupScreenState createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _workController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  List<dynamic> _genderOptions = [];
  List<dynamic> _lookingForOptions = [];
  String? _selectedGender;
  String? _selectedInterestedIn;
  String? _selectedLookingFor;

  final TextEditingController _hobbiesController = TextEditingController();
  final TextEditingController _interestsController = TextEditingController();
  bool _isLoading = false;
  List<XFile> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _firstNameController.text = widget.user.firstName;
    _lastNameController.text = widget.user.lastName;
    _ageController.text = widget.user.age;
    _workController.text = widget.user.work;
    _locationController.text = widget.user.location;
    _selectedGender = widget.user.gender.isNotEmpty ? widget.user.gender : null;
    _selectedInterestedIn =
        widget.user.interestedIn.isNotEmpty ? widget.user.interestedIn : null;
    _selectedLookingFor =
        widget.user.lookingFor.isNotEmpty ? widget.user.lookingFor : null;

    _hobbiesController.text = widget.user.hobbies.join(', ');
    _interestsController.text = widget.user.interests.join(', ');

    _loadCategories();

    if (widget.initialImages != null) {
      _selectedImages = widget.initialImages!;
    }
  }

  Future<void> _loadCategories() async {
    final genders = await ApiService.fetchCategories(type: 'gender');
    final lookingFor = await ApiService.fetchCategories(type: 'looking_for');
    setState(() {
      _genderOptions = genders;
      _lookingForOptions = lookingFor;
    });
  }

  Future<void> _pickImages() async {
    final List<XFile>? images = await _picker.pickMultiImage();
    if (images != null) {
      setState(() {
        _selectedImages = images;
      });
    }
  }

  Future<void> _saveProfile() async {
    // Enforce 2 photos if this is the first setup or if replacing photos
    bool hasExistingPhotos = widget.user.images.isNotEmpty;
    if (!hasExistingPhotos && _selectedImages.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please upload at least 2 photos.")));
      return;
    }
    setState(() => _isLoading = true);

    try {
      final data = {
        'firstName': _firstNameController.text,
        'lastName': _lastNameController.text,
        'name':
            "${_firstNameController.text} ${_lastNameController.text}".trim(),
        'age': _ageController.text,
        'work': _workController.text,
        'location': _locationController.text,
        'lookingFor': _selectedLookingFor,
        'gender': _selectedGender,
        'interestedIn': _selectedInterestedIn,
        'hobbies':
            _hobbiesController.text.split(',').map((e) => e.trim()).toList(),
        'interests':
            _interestsController.text.split(',').map((e) => e.trim()).toList(),
      };

      final updated =
          await ApiService.updateProfile(widget.user.id, data, _selectedImages);

      setState(() => _isLoading = false);
      if (updated != null) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => HomePageScreen()));
      }
    } catch (error) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text("Profile Setup",
            style: TextStyle(color: ColorConstants.kPrimary)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildField(
                "First Name", _firstNameController, Icons.person_outline),
            _buildField("Last Name", _lastNameController, Icons.person_outline),
            _buildField("Age", _ageController, Icons.cake_outlined,
                keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            if (widget.user.images.isNotEmpty)
              const Text(
                  "Note: Uploading new photos will replace existing ones.",
                  style: TextStyle(color: Colors.orange, fontSize: 12)),
            const SizedBox(height: 5),
            ElevatedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(_selectedImages.isEmpty
                  ? "Upload Profile Photos (Min 2)"
                  : "${_selectedImages.length} Photos Selected"),
              style: ElevatedButton.styleFrom(
                foregroundColor: ColorConstants.kPrimary,
                backgroundColor: Colors.white,
                side: const BorderSide(color: ColorConstants.kPrimary),
              ),
            ),
            const SizedBox(height: 20),
            _buildField("Current Work", _workController, Icons.work_outline),
            _buildField(
                "Location", _locationController, Icons.location_on_outlined),
            _buildDropdownField("Looking For", _selectedLookingFor,
                _lookingForOptions, Icons.favorite_border, (val) {
              setState(() => _selectedLookingFor = val);
            }),
            _buildDropdownField(
                "Gender", _selectedGender, _genderOptions, Icons.face_outlined,
                (val) {
              setState(() => _selectedGender = val);
            }),
            _buildDropdownField("Interested In", _selectedInterestedIn,
                _genderOptions, Icons.people_outline, (val) {
              setState(() => _selectedInterestedIn = val);
            }),
            _buildField("Hobbies (comma separated)", _hobbiesController,
                Icons.sports_esports_outlined),
            _buildField(
                "Interests (comma separated)", _interestsController, Icons.tag),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorConstants.kPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("COMPLETE PROFILE",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (context) => HomePageScreen())),
              child: const Text("Skip for now",
                  style: TextStyle(color: Colors.grey)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildField(
      String hint, TextEditingController controller, IconData icon,
      {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: hint,
          prefixIcon: Icon(icon, color: ColorConstants.kPrimary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide:
                const BorderSide(color: ColorConstants.kPrimary, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, String? value, List<dynamic> options,
      IconData icon, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: DropdownButtonFormField<String>(
        value: options.any((c) => c['name'] == value) ? value : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: ColorConstants.kPrimary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
        items: options.map((cat) {
          return DropdownMenuItem<String>(
            value: cat['name'],
            child: Text(cat['name']),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
