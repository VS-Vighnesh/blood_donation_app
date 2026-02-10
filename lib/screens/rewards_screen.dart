import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../services/db_service.dart';
import '../models/user_model.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  final _dbService = DbService();
  UserModel? _user;
  bool _isLoading = true;
  
  final List<Map<String, dynamic>> _rewards = [
    {
      'title': 'Coffee Voucher',
      'description': 'Free coffee at partner cafes',
      'points': 50,
      'icon': Icons.coffee,
      'color': Colors.brown,
    },
    {
      'title': 'Movie Ticket',
      'description': 'One free movie ticket',
      'points': 100,
      'icon': Icons.movie,
      'color': Colors.purple,
    },
    {
      'title': 'Gym Membership',
      'description': '1 month free gym access',
      'points': 200,
      'icon': Icons.fitness_center,
      'color': Colors.orange,
    },
    {
      'title': 'Health Checkup',
      'description': 'Free basic health checkup',
      'points': 300,
      'icon': Icons.health_and_safety,
      'color': Colors.green,
    },
    {
      'title': 'Dinner Voucher',
      'description': 'Dinner for two at restaurant',
      'points': 400,
      'icon': Icons.restaurant,
      'color': Colors.red,
    },
    {
      'title': 'Spa Session',
      'description': 'Relaxing spa treatment',
      'points': 500,
      'icon': Icons.spa,
      'color': Colors.pink,
    },
  ];
  
  @override
  void initState() {
    super.initState();
    _loadUser();
  }
  
  Future<void> _loadUser() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final user = await _dbService.getUser(uid);
        if (mounted) {
          setState(() {
            _user = user;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      debugPrint('Error loading user: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  Future<void> _redeemReward(Map<String, dynamic> reward) async {
    // Check if user is loaded
    if (_user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User data not loaded. Please try again.')),
      );
      return;
    }
    
    final points = reward['points'] as int;
    final userPoints = _user?.rewardPoints ?? 0;
    
    if (userPoints < points) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough points!')),
      );
      return;
    }
    
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Redeem ${reward['title']}?'),
        content: Text(
          'This will cost you $points points. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      setState(() => _isLoading = true);
      
      try {
        await _dbService.redeemReward(
          _user!.uid,
          points,
          reward['title'],
        );
        
        await _loadUser();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${reward['title']} redeemed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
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
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    // Get user points safely
    final userPoints = _user?.rewardPoints ?? 0;
    
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('Rewards'),
      ),
      body: Column(
        children: [
          // Points Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(AppConstants.paddingMedium),
            padding: const EdgeInsets.all(AppConstants.paddingLarge),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppConstants.accentGold, Color(0xFFFF8F00)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              boxShadow: [
                BoxShadow(
                  color: AppConstants.accentGold.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'Your Points',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$userPoints',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _getNextMilestone(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          
          // Rewards List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingMedium,
              ),
              itemCount: _rewards.length,
              itemBuilder: (context, index) {
                final reward = _rewards[index];
                final canAfford = userPoints >= (reward['points'] as int);
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Opacity(
                    opacity: canAfford ? 1.0 : 0.5,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: (reward['color'] as Color).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              reward['icon'],
                              color: reward['color'],
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reward['title'],
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  reward['description'],
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      size: 16,
                                      color: AppConstants.accentGold,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${reward['points']} points',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppConstants.accentGold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: canAfford
                                ? () => _redeemReward(reward)
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: canAfford
                                  ? AppConstants.primaryRed
                                  : Colors.grey,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: const Text('Redeem'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  String _getNextMilestone() {
    final points = _user?.rewardPoints ?? 0;
    
    if (points < 50) return '${50 - points} more points to Coffee Voucher';
    if (points < 100) return '${100 - points} more points to Movie Ticket';
    if (points < 200) return '${200 - points} more points to Gym Membership';
    if (points < 300) return '${300 - points} more points to Health Checkup';
    if (points < 400) return '${400 - points} more points to Dinner Voucher';
    if (points < 500) return '${500 - points} more points to Spa Session';
    
    return 'All milestones achieved! 🎉';
  }
}