import 'package:flutter/material.dart';

class BloodGroupCard extends StatelessWidget {
  final String group;
  const BloodGroupCard({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(group, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}
