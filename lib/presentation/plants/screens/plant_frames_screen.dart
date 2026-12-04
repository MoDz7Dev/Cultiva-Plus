import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:cultiva_plus/presentation/plants/models/plant_variant.dart';
import 'package:cultiva_plus/presentation/plants/widgets/featured_plant_card.dart';
import 'package:cultiva_plus/presentation/plants/widgets/frames_header.dart';
import 'package:cultiva_plus/presentation/plants/widgets/frames_search_bar.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_variant_card.dart';
import 'package:flutter/material.dart';

/// Datos demo del catálogo (mientras no exista backend de tienda).
const List<PlantVariant> _variantes = [
  PlantVariant(
    nombre: 'Monstera Plant',
    precio: '\$150',
    imagen: 'https://images.unsplash.com/photo-1614594975525-e45190c55d0b?w=400&q=80&auto=format&fit=crop',
    icono: Icons.wb_sunny_outlined,
  ),
  PlantVariant(
    nombre: 'Zamioculcas Plant',
    precio: '\$120',
    imagen: 'https://images.unsplash.com/photo-1632207691143-643e2a9a9361?w=400&q=80&auto=format&fit=crop',
    icono: Icons.water_drop_outlined,
  ),
  PlantVariant(
    nombre: 'Philodendron',
    precio: '\$105',
    imagen: 'https://images.unsplash.com/photo-1611211232932-da3113c5b960?w=400&q=80&auto=format&fit=crop',
    icono: Icons.wb_sunny_outlined,
  ),
  PlantVariant(
    nombre: 'Pothos Plant',
    precio: '\$50',
    imagen: 'https://images.unsplash.com/photo-1596547609652-9cf5d8d76921?w=400&q=80&auto=format&fit=crop',
    icono: Icons.water_drop_outlined,
  ),
];

/// Pantalla con el marco/catálogo de plantas.
///
/// Réplica del diseño de referencia (cabecera, buscador, tarjeta destacada y
/// grid "Variants"), SIN la barra inferior flotante.
class PlantFramesScreen extends StatelessWidget {
  const PlantFramesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FramesHeader(),
              const SizedBox(height: 20),
              const FramesSearchBar(),
              const SizedBox(height: 22),
              const FeaturedPlantCard(),
              const SizedBox(height: 26),
              const Text(
                'Variants',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kTextColor,
                ),
              ),
              const SizedBox(height: 16),
              _construirGridVariantes(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirGridVariantes() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _variantes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 186,
      ),
      itemBuilder: (context, index) =>
          PlantVariantCard(variante: _variantes[index]),
    );
  }
}
