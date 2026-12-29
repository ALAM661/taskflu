import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../services/google_auth_service.dart';

class GoogleSignInButton extends StatefulWidget {
  final void Function(String credential) onCredential;

  const GoogleSignInButton({super.key, required this.onCredential});

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool hasError = false;

  void initializeButton(Object element) {
    try {
      final container = element as web.HTMLElement;

      container.style.display = 'flex';
      container.style.justifyContent = 'center';
      container.style.alignItems = 'center';
      container.style.width = '100%';
      container.style.height = '100%';

      GoogleAuthService.initialize(
        onCredential: (credential) {
          if (mounted) {
            widget.onCredential(credential);
          }
        },
      );

      GoogleAuthService.renderButton(container);
    } catch (_) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => hasError = true);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return const Text(
        'Connexion Google indisponible. Rechargez la page.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.red),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: HtmlElementView.fromTagName(
        tagName: 'div',
        onElementCreated: initializeButton,
      ),
    );
  }
}
