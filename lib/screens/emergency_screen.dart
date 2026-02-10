import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../services/db_service.dart';
import '../services/notification_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';
import 'nearby_donors_screen.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final _dbService = DbService();
  final _hospitalController = TextEditingController();
  final _contactController = TextEditingController();
  final _patientController = TextEditingController();
  
  String _selectedBloodGroup = 'O+';
  bool _isLoading = false;
  
  Future<void> _sendEmergencyRequest() async {
    if (_hospitalController.text.isEmpty || _contactController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      await _dbService.createEmergency(
        bloodGroup: _selectedBloodGroup,
        hospitalName: _hospitalController.text,
        contactNumber: _contactController.text,
        patientName: _patientController.text,
      );
      
      // Send notification
      await NotificationService.sendEmergencyNotification(
        bloodGroup: _selectedBloodGroup,
        hospitalName: _hospitalController.text,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency request sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('Emergency Request'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Alert Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber, color: Colors.red, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Emergency Alert',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'This will notify all nearby donors',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Blood Group Selector
            const Text(
              'Required Blood Group',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              ),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedBloodGroup,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.water_drop),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                items: AppConstants.bloodGroups.map((group) {
                  return DropdownMenuItem(
                    value: group,
                    child: Text(
                      group,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedBloodGroup = value!);
                },
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Hospital Name
            CustomTextField(
              controller: _hospitalController,
              label: 'Hospital Name *',
              prefixIcon: Icons.local_hospital,
            ),
            
            const SizedBox(height: 16),
            
            // Contact Number
            CustomTextField(
              controller: _contactController,
              label: 'Contact Number *',
              prefixIcon: Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            
            const SizedBox(height: 16),
            
            // Patient Name (Optional)
            CustomTextField(
              controller: _patientController,
              label: 'Patient Name (Optional)',
              prefixIcon: Icons.person,
            ),
            
            const SizedBox(height: 32),
            
            // Send Button
            CustomButton(
              text: 'Send Emergency Request',
              onPressed: _sendEmergencyRequest,
              isLoading: _isLoading,
              icon: Icons.emergency,
            ),
            
            const SizedBox(height: 16),
            
            // Find Donors Button
            CustomButton(
              text: 'Find Nearby Donors',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NearbyDonorsScreen(
                      bloodGroup: _selectedBloodGroup,
                    ),
                  ),
                );
              },
              color: Colors.blue,
              icon: Icons.map,
            ),
          ],
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _hospitalController.dispose();
    _contactController.dispose();
    _patientController.dispose();
    super.dispose();
  }
}