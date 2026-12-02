import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({super.key});

 @Override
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
                color: AppColors.Primary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),

      //
    );
  }
}