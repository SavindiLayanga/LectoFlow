import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class  DashboardStartCard extends StatelessWidget {
    final String title;
    final String value;
    final IconData icon;
    final Color color;

    const DashboardStartCard({
        super.key,
        required this.title,
        required this.value,
        required this.icon,
        required this.color,
    });
}