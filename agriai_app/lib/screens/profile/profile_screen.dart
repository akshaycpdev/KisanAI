import 'package:flutter/material.dart';

import '../../models/farmer_model.dart';
import '../../services/farmer_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final locationController = TextEditingController();
  final cropController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final farmer = await FarmerService.getFarmer();

    if (farmer == null) return;

    nameController.text = farmer.name;
    phoneController.text = farmer.phone;
    locationController.text = farmer.location;
    cropController.text = farmer.crop;

    setState(() {});
  }

  Future<void> saveProfile() async {
    final farmer = FarmerModel(
      name: nameController.text,
      phone: phoneController.text,
      location: locationController.text,
      crop: cropController.text,
    );

    await FarmerService.save(farmer);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Profile Saved Successfully"),
      ),
    );
  }

  Widget buildField(
    String label,
    IconData icon,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    locationController.dispose();
    cropController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Farmer Profile"),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [

            const CircleAvatar(
              radius: 50,
              backgroundColor: Colors.green,
              child: Icon(
                Icons.person,
                size: 55,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 25),

            buildField(
              "Farmer Name",
              Icons.person,
              nameController,
            ),

            buildField(
              "Phone Number",
              Icons.phone,
              phoneController,
            ),

            buildField(
              "Farm Location",
              Icons.location_on,
              locationController,
            ),

            buildField(
              "Primary Crop",
              Icons.grass,
              cropController,
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text(
                  "Save Profile",
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                ),
                onPressed: saveProfile,
              ),
            ),
          ],
        ),
      ),
    );
  }
}