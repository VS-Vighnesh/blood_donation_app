import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class DbService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Safe DateTime converter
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
  
  // User operations
  Future<void> createUser(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      throw Exception('Failed to create user: $e');
    }
  }
  
  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }
  
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _db.collection('users').doc(uid).update(data);
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }
  
  // Donations
  Stream<List<Map<String, dynamic>>> getUserDonations(String uid) {
    return _db
        .collection('donations')
        .where('donorId', isEqualTo: uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'donorId': data['donorId'] ?? '',
              'hospitalName': data['hospitalName'] ?? '',
              'date': _toDateTime(data['date']),
              'pointsEarned': data['pointsEarned'] ?? 0,
              'verified': data['verified'] ?? false,
            };
          }).toList();
        })
        .handleError((error) {
          print('Error fetching donations: $error');
          return <Map<String, dynamic>>[];
        });
  }
  
  // NEW: Submit donation for verification (user-initiated)
  Future<void> submitDonation({
    required String donorId,
    required String donorName,
    required String bloodGroup,
    required String hospitalName,
    String? certificateUrl,
    int pointsEarned = 10,
  }) async {
    try {
      await _db.collection('donations').add({
        'donorId': donorId,
        'donorName': donorName,
        'bloodGroup': bloodGroup,
        'hospitalName': hospitalName,
        'certificateUrl': certificateUrl,
        'date': FieldValue.serverTimestamp(),
        'pointsEarned': pointsEarned,
        'verified': false, // Needs admin verification
        'submittedAt': FieldValue.serverTimestamp(),
      });
      
      // Temporarily add points (will be removed if rejected)
      final userDoc = _db.collection('users').doc(donorId);
      await userDoc.update({
        'rewardPoints': FieldValue.increment(pointsEarned),
        'lastDonation': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to submit donation: $e');
    }
  }
  
  // OLD: Add donation (kept for backward compatibility)
  Future<void> addDonation({
    required String donorId,
    required String hospitalName,
    int pointsEarned = 10,
  }) async {
    try {
      await _db.collection('donations').add({
        'donorId': donorId,
        'hospitalName': hospitalName,
        'date': FieldValue.serverTimestamp(),
        'pointsEarned': pointsEarned,
        'verified': false,
      });
      
      // Update user points & lastDonation
      final userDoc = _db.collection('users').doc(donorId);
      await userDoc.update({
        'rewardPoints': FieldValue.increment(pointsEarned),
        'lastDonation': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add donation: $e');
    }
  }
  
  // Emergencies
  Stream<List<Map<String, dynamic>>> getEmergencies() {
    return _db
        .collection('emergencies')
        .where('status', isEqualTo: 'active')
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
        })
        .handleError((error) {
          print('Error fetching emergencies: $error');
          return <Map<String, dynamic>>[];
        });
  }
  
  Future<void> createEmergency({
    required String bloodGroup,
    required String hospitalName,
    required String contactNumber,
    String? patientName,
  }) async {
    try {
      await _db.collection('emergencies').add({
        'bloodGroup': bloodGroup,
        'hospitalName': hospitalName,
        'contactNumber': contactNumber,
        'patientName': patientName,
        'time': FieldValue.serverTimestamp(),
        'status': 'active',
      });
    } catch (e) {
      throw Exception('Failed to create emergency: $e');
    }
  }
  
  // Rewards
  Future<void> redeemReward(
    String uid,
    int pointsCost,
    String rewardTitle,
  ) async {
    try {
      final userRef = _db.collection('users').doc(uid);
      
      await _db.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        
        if (!userDoc.exists) {
          throw Exception('User not found');
        }
        
        final currentPoints = userDoc.data()?['rewardPoints'] ?? 0;
        
        if (currentPoints < pointsCost) {
          throw Exception('Insufficient points');
        }
        
        transaction.update(userRef, {
          'rewardPoints': currentPoints - pointsCost,
        });
        
        transaction.set(_db.collection('redemptions').doc(), {
          'userId': uid,
          'rewardTitle': rewardTitle,
          'pointsSpent': pointsCost,
          'date': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      throw Exception('Failed to redeem reward: $e');
    }
  }
  
  // NEW: Get active campaigns for users
  Stream<List<Map<String, dynamic>>> getActiveCampaigns() {
    final now = Timestamp.now();
    
    return _db
        .collection('campaigns')
        .where('status', isEqualTo: 'active')
        .where('endDate', isGreaterThanOrEqualTo: now)
        .snapshots()
        .map((snapshot) {
          final docs = snapshot.docs.toList();
          // Sort by start date in memory
          docs.sort((a, b) {
            final dateA = _toDateTime(a.data()['startDate']);
            final dateB = _toDateTime(b.data()['startDate']);
            return dateA.compareTo(dateB);
          });
          
          return docs.map((doc) {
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
        })
        .handleError((error) {
          print('Error fetching campaigns: $error');
          return <Map<String, dynamic>>[];
        });
  }
  
  // NEW: Get user's campaigns (matching their blood group)
  Stream<List<Map<String, dynamic>>> getUserCampaigns(String bloodGroup) {
    final now = Timestamp.now();
    
    return _db
        .collection('campaigns')
        .where('status', isEqualTo: 'active')
        .where('bloodGroupsNeeded', arrayContains: bloodGroup)
        .where('endDate', isGreaterThanOrEqualTo: now)
        .snapshots()
        .map((snapshot) {
          final docs = snapshot.docs.toList();
          docs.sort((a, b) {
            final dateA = _toDateTime(a.data()['startDate']);
            final dateB = _toDateTime(b.data()['startDate']);
            return dateA.compareTo(dateB);
          });
          
          return docs.map((doc) {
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
        })
        .handleError((error) {
          print('Error fetching user campaigns: $error');
          return <Map<String, dynamic>>[];
        });
  }
}