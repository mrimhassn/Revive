import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BellButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const BellButton({super.key, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 9 ? '9+' : '$count'),
        child: Icon(Icons.notifications_none, size: 22, color: c.textPrimary),
      ),
    );
  }
}