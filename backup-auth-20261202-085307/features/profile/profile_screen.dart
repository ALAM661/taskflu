import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/carrez_logo.dart';
import 'models/profile_model.dart';
import 'services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  final String firstName;
  final String initials;
  final VoidCallback onBack;
  final ValueChanged<String>? onDesignChanged;
  final String selectedDesign;

  const ProfileScreen({
    super.key,
    required this.firstName,
    required this.initials,
    required this.onBack,
    this.onDesignChanged,
    this.selectedDesign = 'elegance',
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const primary = Color(0xFF527B69);
  static const dark = Color(0xFF244D40);
  static const red = Color(0xFFB91010);
  static const pastel = Color(0xFFE8F0EB);
  static const muted = Color(0xFF718078);
  static const border = Color(0xFFE4EAE6);

  late Future<ProfileModel> profileFuture;
  late String selectedDesign;

  bool notificationsEnabled = true;

  @override
  void initState() {
    super.initState();

    selectedDesign = widget.selectedDesign;

    profileFuture = ProfileService().fetchProfile(firstName: widget.firstName);
  }

  BoxDecoration decoration({Color color = Colors.white, double radius = 20}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
    );
  }

  void showPending(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title : fonctionnalité à connecter.')),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 25, bottom: 13),
      child: Text(
        title,
        style: const TextStyle(
          color: dark,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CarrezLogo(size: 55),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Carrez ',
                            style: TextStyle(color: dark),
                          ),
                          TextSpan(
                            text: 'Connect',
                            style: TextStyle(color: red),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Votre espace personnel',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.home_outlined, color: primary),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: border),
          const SizedBox(height: 15),
          const Text(
            'Mon profil',
            style: TextStyle(
              fontSize: 28,
              color: dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Gérez vos informations et vos préférences.',
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  Widget profileCard(ProfileModel data) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 43,
            backgroundColor: Colors.white,
            child: Text(
              widget.initials.isNotEmpty ? widget.initials : data.initials,
              style: const TextStyle(
                color: primary,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            data.fullName.isEmpty ? 'Mon compte' : data.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.email.isEmpty ? 'Adresse e-mail non disponible' : data.email,
            style: const TextStyle(color: Color(0xFFE0EDE5), fontSize: 13),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF719483),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_outline, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'Espace personnel',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget information(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: pastel,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: primary),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: muted, fontSize: 12)),
                const SizedBox(height: 5),
                Text(
                  value.isEmpty ? 'Non renseigné' : value,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget informationCard(ProfileModel data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration(),
      child: Column(
        children: [
          information(Icons.person_outline, 'Nom complet', data.fullName),
          const Divider(color: border),
          information(Icons.mail_outline, 'Adresse e-mail', data.email),
          const Divider(color: border),
          information(Icons.phone_outlined, 'Téléphone', data.phone),
          const Divider(color: border),
          information(
            Icons.location_on_outlined,
            'Adresse postale',
            data.address,
          ),
          const Divider(color: border),
          information(Icons.badge_outlined, 'Référence client', data.reference),
        ],
      ),
    );
  }

  Widget menuItem(IconData icon, String title, {VoidCallback? onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
      leading: Icon(icon, color: primary),
      title: Text(
        title,
        style: const TextStyle(
          color: dark,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: primary),
      onTap: onTap ?? () => showPending(title),
    );
  }

  Widget menuCard(List<Widget> children) {
    return Container(
      decoration: decoration(),
      child: Column(children: children),
    );
  }

  Widget designOption(String value, String title, Color previewColor) {
    final selected = selectedDesign == value;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          setState(() => selectedDesign = value);
          widget.onDesignChanged?.call(value);

          if (widget.onDesignChanged == null) {
            showPending('Changement de design');
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? primary : border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 85,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: pastel,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 17,
                      decoration: BoxDecoration(
                        color: previewColor,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 20,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4DCDC),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: primary,
                    size: 19,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget preferencesCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.palette_outlined, color: primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Apparence de l'application",
                  style: TextStyle(color: dark, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Choisissez votre design préféré.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              designOption('elegance', 'Élégance', Colors.white),
              const SizedBox(width: 12),
              designOption('prestige', 'Prestige', const Color(0xFF063E2D)),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(color: border),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_outlined, color: primary),
            title: const Text(
              'Notifications',
              style: TextStyle(color: dark, fontSize: 14),
            ),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() => notificationsEnabled = value);
              showPending('Préférence de notifications');
            },
          ),
          const Divider(color: border),
          menuItem(Icons.language_outlined, 'Langue : Français'),
        ],
      ),
    );
  }

  Widget logoutButton() {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: red,
        backgroundColor: const Color(0xFFFCEEEE),
        side: const BorderSide(color: Color(0xFFEACBCB)),
        padding: const EdgeInsets.all(18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: () => showPending('Déconnexion sécurisée'),
      icon: const Icon(Icons.logout),
      label: const Text(
        'Se déconnecter',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProfileModel>(
      future: profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: primary)),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Text('Impossible de charger votre profil.'),
          );
        }

        final data = snapshot.data!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  profileCard(data),
                  Row(
                    children: [
                      Expanded(child: sectionTitle('Mes informations')),
                      TextButton.icon(
                        onPressed: () => showPending('Modification du profil'),
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: primary,
                          size: 18,
                        ),
                        label: const Text(
                          'Modifier',
                          style: TextStyle(color: primary),
                        ),
                      ),
                    ],
                  ),
                  informationCard(data),
                  sectionTitle('Sécurité du compte'),
                  menuCard([
                    menuItem(Icons.lock_outline, 'Modifier mon mot de passe'),
                    const Divider(height: 1, color: border),
                    menuItem(Icons.fingerprint, 'Connexion biométrique'),
                    const Divider(height: 1, color: border),
                    menuItem(Icons.devices_outlined, 'Mes appareils connectés'),
                  ]),
                  sectionTitle('Mes préférences'),
                  preferencesCard(),
                  sectionTitle('Aide et informations'),
                  menuCard([
                    menuItem(
                      Icons.support_agent_outlined,
                      'Contacter mon conseiller',
                    ),
                    const Divider(height: 1, color: border),
                    menuItem(Icons.help_outline, "Centre d'aide"),
                    const Divider(height: 1, color: border),
                    menuItem(
                      Icons.privacy_tip_outlined,
                      'Politique de confidentialité',
                    ),
                    const Divider(height: 1, color: border),
                    menuItem(
                      Icons.description_outlined,
                      "Conditions d'utilisation",
                    ),
                  ]),
                  const SizedBox(height: 25),
                  logoutButton(),
                  const SizedBox(height: 25),
                  const Text(
                    'Carrez Connect — Version 1.0.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '© 2026 Carrez Conseil Assurances',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
