import 'package:material_ui/material_ui.dart';

class CarrezLogo extends StatelessWidget {
  final double size;

  const CarrezLogo({super.key, this.size = 100});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Image.asset(
        'assets/logos/carrez_logo.png',
        fit: BoxFit.contain,
        semanticLabel: 'Carrez Conseil Assurances',
      ),
    );
  }
}
