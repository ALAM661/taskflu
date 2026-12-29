import 'package:material_ui/material_ui.dart';

class GoogleSignInButton extends StatelessWidget {
  final void Function(String credential) onCredential;

  const GoogleSignInButton({super.key, required this.onCredential});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
