import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.sizeIcon,
    this.sizeButton,
    this.backgroundColor = kPrimaryColor,
    this.iconColor = Colors.white,
  });

  final IconData? icon;
  final VoidCallback onPressed;
  final double? sizeIcon;
  final double? sizeButton;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.arrow_back_ios_new, color: iconColor, size: sizeIcon ?? 18),
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor,
        shape: const CircleBorder(),
        minimumSize: Size.square(sizeButton ?? 44),
        maximumSize: Size.square(sizeButton ?? 44),
      ),
    );
  }
}