import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Barra de búsqueda + botón de filtros del catálogo.
/// Antes era `_BarraBusqueda`.
class FramesSearchBar extends StatelessWidget {
  const FramesSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(27),
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: kSoftTextColor, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Search',
                      hintStyle: TextStyle(color: kSoftTextColor, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.tune, color: kTextColor, size: 22),
        ),
      ],
    );
  }
}
