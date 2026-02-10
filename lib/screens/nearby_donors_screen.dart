import 'package:flutter/material.dart';
import '../core/constants.dart';

class NearbyDonorsScreen extends StatefulWidget {
  final String bloodGroup;
  
  const NearbyDonorsScreen({
    super.key,
    required this.bloodGroup,
  });

  @override
  State<NearbyDonorsScreen> createState() => _NearbyDonorsScreenState();
}

class _NearbyDonorsScreenState extends State<NearbyDonorsScreen> {
  // Simulated donor data
  final List<Map<String, dynamic>> _donors = [
    {
      'name': 'John Doe',
      'bloodGroup': 'O+',
      'distance': '2.5 km',
      'lastDonation': '3 months ago',
      'phone': '+91 98765 43210',
      'available': true,
    },
    {
      'name': 'Jane Smith',
      'bloodGroup': 'O+',
      'distance': '3.8 km',
      'lastDonation': '5 months ago',
      'phone': '+91 98765 43211',
      'available': true,
    },
    {
      'name': 'Mike Johnson',
      'bloodGroup': 'O+',
      'distance': '5.2 km',
      'lastDonation': '2 months ago',
      'phone': '+91 98765 43212',
      'available': false,
    },
    {
      'name': 'Sarah Williams',
      'bloodGroup': 'O+',
      'distance': '7.1 km',
      'lastDonation': '4 months ago',
      'phone': '+91 98765 43213',
      'available': true,
    },
  ];
  
  void _showDonorDetails(Map<String, dynamic> donor) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppConstants.primaryRed.withOpacity(0.1),
              child: Text(
                donor['name'][0],
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.primaryRed,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              donor['name'],
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppConstants.primaryRed,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                donor['bloodGroup'],
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(height: 32),
            _buildInfoRow(Icons.location_on, 'Distance', donor['distance']),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.calendar_today, 'Last Donation', donor['lastDonation']),
            const SizedBox(height: 12),
            _buildInfoRow(
              donor['available'] ? Icons.check_circle : Icons.cancel,
              'Status',
              donor['available'] ? 'Available' : 'Not Available',
              color: donor['available'] ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 24),
            if (donor['available'])
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showContactDialog(donor);
                  },
                  icon: const Icon(Icons.phone),
                  label: const Text('Contact Donor'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  void _showContactDialog(Map<String, dynamic> donor) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact Donor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Contact ${donor['name']}:'),
            const SizedBox(height: 8),
            SelectableText(
              donor['phone'],
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow(IconData icon, String label, String value, {Color? color}) {
    return Row(
      children: [
        Icon(icon, color: color ?? Colors.grey, size: 20),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
  
  @override
  Widget build(BuildContext context) {
    // Filter donors by blood group
    final filteredDonors = _donors
        .where((donor) => donor['bloodGroup'] == widget.bloodGroup)
        .toList();
    
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: Text('${widget.bloodGroup} Donors Nearby'),
      ),
      body: Column(
        children: [
          // Info Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Found ${filteredDonors.length} ${widget.bloodGroup} donors nearby',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Donors List
          Expanded(
            child: filteredDonors.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No ${widget.bloodGroup} donors found nearby',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredDonors.length,
                    itemBuilder: (context, index) {
                      final donor = filteredDonors[index];
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: CircleAvatar(
                            radius: 30,
                            backgroundColor: donor['available']
                                ? AppConstants.primaryRed.withOpacity(0.1)
                                : Colors.grey.shade200,
                            child: Text(
                              donor['name'][0],
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: donor['available']
                                    ? AppConstants.primaryRed
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  donor['name'],
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: donor['available']
                                      ? Colors.green.shade50
                                      : Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: donor['available']
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                child: Text(
                                  donor['available'] ? 'Available' : 'Busy',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: donor['available']
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(donor['distance']),
                                  const SizedBox(width: 16),
                                  const Icon(Icons.water_drop, size: 14, color: AppConstants.primaryRed),
                                  const SizedBox(width: 4),
                                  Text(donor['bloodGroup']),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Last donated: ${donor['lastDonation']}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showDonorDetails(donor),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}