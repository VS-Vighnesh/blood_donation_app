import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Helper to convert Firestore Timestamp to DateTime
  DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }
  
  // Check if user is admin
  Future<bool> isAdmin(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data()?['isAdmin'] ?? false;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  // Get all users (admin only)
  Stream<List<UserModel>> getAllUsers() {
    return _db
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return UserModel.fromMap(doc.data());
          }).toList();
        });
  }
  
  // Get pending donations (not verified)
  // FIXED: Removed orderBy to avoid composite index requirement
  Stream<List<Map<String, dynamic>>> getPendingDonations() {
    return _db
        .collection('donations')
        .where('verified', isEqualTo: false)
        .snapshots()
        .map((snapshot) {
          // Sort in memory instead of using orderBy
          final docs = snapshot.docs.toList();
          docs.sort((a, b) {
            final dateA = _toDateTime(a.data()['date']);
            final dateB = _toDateTime(b.data()['date']);
            return dateB.compareTo(dateA); // descending
          });
          
          return docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'donorId': data['donorId'] ?? '',
              'hospitalName': data['hospitalName'] ?? '',
              'date': _toDateTime(data['date']),
              'pointsEarned': data['pointsEarned'] ?? 10,
              'verified': data['verified'] ?? false,
            };
          }).toList();
        });
  }
  
  // Verify a donation
  Future<void> verifyDonation(String donationId, bool approve) async {
    try {
      final donationRef = _db.collection('donations').doc(donationId);
      
      if (approve) {
        await donationRef.update({
          'verified': true,
          'verifiedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // If rejecting, remove points from user and delete donation
        final donation = await donationRef.get();
        final data = donation.data();
        
        if (data != null) {
          final donorId = data['donorId'];
          final points = data['pointsEarned'] ?? 0;
          
          // Remove points
          await _db.collection('users').doc(donorId).update({
            'rewardPoints': FieldValue.increment(-points),
          });
          
          // Delete donation
          await donationRef.delete();
        }
      }
    } catch (e) {
      throw Exception('Failed to verify donation: $e');
    }
  }
  
  // Get all emergencies
  Stream<List<Map<String, dynamic>>> getAllEmergencies() {
    return _db
        .collection('emergencies')
        .orderBy('time', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'bloodGroup': data['bloodGroup'] ?? '',
              'hospitalName': data['hospitalName'] ?? '',
              'contactNumber': data['contactNumber'] ?? '',
              'patientName': data['patientName'],
              'time': _toDateTime(data['time']),
              'status': data['status'] ?? 'active',
            };
          }).toList();
        });
  }
  
  // Update emergency status
  Future<void> updateEmergencyStatus(String emergencyId, String status) async {
    await _db.collection('emergencies').doc(emergencyId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
  
  // Get app statistics
  Future<Map<String, dynamic>> getStatistics() async {
    try {
      final usersSnapshot = await _db.collection('users').count().get();
      final donationsSnapshot = await _db.collection('donations').count().get();
      final emergenciesSnapshot = await _db
          .collection('emergencies')
          .where('status', isEqualTo: 'active')
          .count()
          .get();
      
      // Get donations by blood group
      final donationsData = await _db.collection('donations').get();
      Map<String, int> donationsByBloodGroup = {};
      
      for (var doc in donationsData.docs) {
        final bloodGroup = doc.data()['bloodGroup'] ?? 'Unknown';
        donationsByBloodGroup[bloodGroup] = 
            (donationsByBloodGroup[bloodGroup] ?? 0) + 1;
      }
      
      return {
        'totalUsers': usersSnapshot.count ?? 0,
        'totalDonations': donationsSnapshot.count ?? 0,
        'activeEmergencies': emergenciesSnapshot.count ?? 0,
        'donationsByBloodGroup': donationsByBloodGroup,
      };
    } catch (e) {
      throw Exception('Failed to get statistics: $e');
    }
  }
  
  // Manually adjust user points (admin only)
  Future<void> adjustUserPoints(String uid, int points, String reason) async {
    try {
      await _db.runTransaction((transaction) async {
        final userRef = _db.collection('users').doc(uid);
        final userDoc = await transaction.get(userRef);
        
        if (!userDoc.exists) {
          throw Exception('User not found');
        }
        
        transaction.update(userRef, {
          'rewardPoints': FieldValue.increment(points),
        });
        
        // Log the adjustment
        transaction.set(_db.collection('point_adjustments').doc(), {
          'userId': uid,
          'points': points,
          'reason': reason,
          'timestamp': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      throw Exception('Failed to adjust points: $e');
    }
  }
  
  // Promote user to admin
  Future<void> promoteToAdmin(String uid) async {
    await _db.collection('users').doc(uid).update({
      'isAdmin': true,
    });
  }
  
  // Demote admin to regular user
  Future<void> demoteFromAdmin(String uid) async {
    await _db.collection('users').doc(uid).update({
      'isAdmin': false,
    });
  }
  
  // Toggle user eligibility
  Future<void> toggleUserEligibility(String uid, bool isEligible) async {
    await _db.collection('users').doc(uid).update({
      'isEligible': isEligible,
    });
  }
  
  // NEW: Create a donation campaign
  Future<void> createCampaign({
    required String title,
    required String description,
    required String location,
    required String address,
    required DateTime startDate,
    required DateTime endDate,
    required List<String> bloodGroupsNeeded,
    required String contactNumber,
  }) async {
    try {
      await _db.collection('campaigns').add({
        'title': title,
        'description': description,
        'location': location,
        'address': address,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'bloodGroupsNeeded': bloodGroupsNeeded,
        'contactNumber': contactNumber,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create campaign: $e');
    }
  }
  
  // Get all campaigns
  Stream<List<Map<String, dynamic>>> getAllCampaigns() {
    return _db
        .collection('campaigns')
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'title': data['title'] ?? '',
              'description': data['description'] ?? '',
              'location': data['location'] ?? '',
              'address': data['address'] ?? '',
              'startDate': _toDateTime(data['startDate']),
              'endDate': _toDateTime(data['endDate']),
              'bloodGroupsNeeded': List<String>.from(data['bloodGroupsNeeded'] ?? []),
              'contactNumber': data['contactNumber'] ?? '',
              'status': data['status'] ?? 'active',
            };
          }).toList();
        });
  }
  
  // Delete campaign
  Future<void> deleteCampaign(String campaignId) async {
    await _db.collection('campaigns').doc(campaignId).delete();
  }
  
  // Update campaign status
  Future<void> updateCampaignStatus(String campaignId, String status) async {
    await _db.collection('campaigns').doc(campaignId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}