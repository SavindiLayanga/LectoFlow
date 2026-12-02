import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({super.key});

 @override
 Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 70,
      automaticallyImplyLeading: false,

      // logo and name
      title: Row(
        children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: const Icon(Icons.book, color: AppColors.primary, size: 28),
            ),
            const SizedBox(width: 10),

            const Text(
              'LectoFlow',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),

        // header
        actions: [
            IconButton(
            onPressed: () {},
            icon: const Icon(
                Icons.notifications_none_rounded,
            ),
        ),
        const SizedBox(width: 8),

        const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryLight,
            child: Icon(Icons.person_outline, color: AppColors.primary, ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}