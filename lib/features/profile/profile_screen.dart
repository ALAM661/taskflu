import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import 'biometric_screen.dart';
import '../auth/services/auth_service.dart';
import '../auth/login_screen.dart';
import 'advisor_contact_screen.dart';
import 'models/profile_model.dart';
import 'services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  final String firstName;
  final String initials;
  final VoidCallback onBack;

  // Compatibilite avec les anciens appels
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
  static const primary = Color(0xFF1459B8);
  static const dark = Color(0xFF082B65);
  static const red = Color(0xFFD00012);
  static const pastel = Color(0xFFEAF2FC);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFDCE5F0);

  late Future<ProfileModel> profileFuture;

  bool notificationsEnabled = true;

  @override
  void initState() {
    super.initState();

    profileFuture = ProfileService().fetchProfile(firstName: widget.firstName);
  }

  Future<void> editProfile(ProfileModel data) async {
    final nameController = TextEditingController(text: data.fullName);

    final emailController = TextEditingController(text: data.email);

    final phoneController = TextEditingController(text: data.phone);

    final addressController = TextEditingController(text: data.address);

    final formKey = GlobalKey<FormState>();

    bool saving = false;
    String? error;

    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return PopScope(
              canPop: !saving,
              child: AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: const Text(
                  'Modifier mon profil',
                  style: TextStyle(color: dark, fontWeight: FontWeight.w800),
                ),
                content: SizedBox(
                  width: 420,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: nameController,
                            enabled: !saving,
                            maxLength: 255,
                            decoration: const InputDecoration(
                              labelText: 'Nom complet',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Veuillez saisir votre nom.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          TextFormField(
                            controller: emailController,
                            enabled: !saving,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Adresse e-mail',
                              prefixIcon: Icon(Icons.mail_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Veuillez saisir votre adresse e-mail.';
                              }

                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(value.trim())) {
                                return 'Adresse e-mail invalide.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          TextFormField(
                            controller: phoneController,
                            enabled: !saving,
                            readOnly: false,
                            maxLength: 16,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9+]'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Telephone',
                              prefixIcon: Icon(Icons.phone_outlined),
                              border: OutlineInputBorder(),
                              counterText: '',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }

                              if (!RegExp(r'^\+?[0-9]{8,15}$')
                                  .hasMatch(value.trim())) {
                                return 'Numero de telephone invalide.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          TextFormField(
                            controller: addressController,
                            enabled: !saving,
                            maxLength: 500,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Adresse postale',
                              prefixIcon: Icon(Icons.location_on_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),

                          if (error != null) ...[
                            const SizedBox(height: 12),
                            Text(error!, style: const TextStyle(color: red)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: const Text('Annuler'),
                  ),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            setDialogState(() {
                              saving = true;
                              error = null;
                            });

                            try {
                              await AuthService.instance.updateProfile(
                                name: nameController.text,
                                phone: phoneController.text,
                                address: addressController.text,
                              );

                              if (!dialogContext.mounted) return;

                              Navigator.pop(dialogContext, true);
                            } catch (_) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                saving = false;
                                error =
                                    'Impossible de modifier le profil. '
                                    'Veuillez réessayer.';
                              });
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Enregistrer'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();

    if (updated != true || !mounted) return;

    setState(() {
      profileFuture = ProfileService().fetchProfile(
        firstName: widget.firstName,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.green,
        content: Text('Votre profil a été modifié avec succès.'),
      ),
    );
  }

  // DECORATION DES CARTES

  BoxDecoration decoration({Color color = Colors.white, double radius = 18}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: dark.withValues(alpha: 0.025),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // FONCTIONNALITES EN ATTENTE

  void showPending(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title : fonctionnalité à connecter.')),
    );
  }

  // TITRES DES SECTIONS

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 13),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 23,
            decoration: BoxDecoration(
              color: red,
              borderRadius: BorderRadius.circular(5),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: dark,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // EN-TETE SIMPLIFIE

  Widget header() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mon profil',
          style: TextStyle(
            fontSize: 28,
            color: dark,
            fontWeight: FontWeight.w800,
          ),
        ),

        SizedBox(height: 7),

        Text(
          'Gérez votre compte et vos informations.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
    );
  }

  // CARTE PRINCIPALE DU PROFIL

  Widget profileCard(ProfileModel data) {
    return Container(
      clipBehavior: Clip.antiAlias,

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),

        gradient: const LinearGradient(
          colors: [dark, primary, Color(0xFF367FD5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),

      child: Stack(
        children: [
          Positioned(
            right: -65,
            top: -65,

            child: Container(
              width: 210,
              height: 210,

              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),

          Positioned(
            right: -25,
            bottom: -75,

            child: Container(
              width: 170,
              height: 170,

              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white,

                      child: Text(
                        data.initials.isNotEmpty
                            ? data.initials
                            : widget.initials,

                        style: const TextStyle(
                          color: primary,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),

                    const SizedBox(width: 15),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Text(
                            data.fullName.isEmpty
                                ? 'Mon compte'
                                : data.fullName,

                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            data.email.isEmpty
                                ? 'Adresse e-mail non disponible'
                                : data.email,

                            style: const TextStyle(
                              color: Color(0xFFDCEBFA),
                              fontSize: 12,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),

                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),

                              borderRadius: BorderRadius.circular(20),
                            ),

                            child: const Row(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  color: Colors.white,
                                  size: 15,
                                ),

                                SizedBox(width: 6),

                                Flexible(
                                  child: Text(
                                    'Compte client',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Divider(color: Colors.white.withValues(alpha: 0.25)),

                const SizedBox(height: 5),

                SizedBox(
                  width: double.infinity,

                  child: OutlinedButton.icon(
                    onPressed: () => editProfile(data),

                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,

                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),

                      padding: const EdgeInsets.symmetric(vertical: 13),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),

                    icon: const Icon(Icons.edit_outlined, size: 18),

                    label: const Text(
                      'Modifier mon profil',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // INFORMATIONS PERSONNELLES

  Widget information(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),

      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,

            decoration: BoxDecoration(
              color: pastel,
              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(icon, color: primary, size: 22),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(label, style: const TextStyle(color: muted, fontSize: 12)),

                const SizedBox(height: 5),

                Text(
                  value.trim().isEmpty ? 'Non renseigné' : value,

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
      padding: const EdgeInsets.all(15),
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

  // ELEMENTS DES MENUS

  Widget menuItem(IconData icon, String title, {VoidCallback? onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),

      leading: Container(
        width: 38,
        height: 38,

        decoration: BoxDecoration(
          color: pastel,
          borderRadius: BorderRadius.circular(10),
        ),

        child: Icon(icon, color: primary, size: 21),
      ),

      title: Text(
        title,
        style: const TextStyle(
          color: dark,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),

      trailing: const Icon(Icons.chevron_right, color: muted, size: 21),

      onTap: onTap ?? () => showPending(title),
    );
  }

  Widget menuCard(List<Widget> children) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: decoration(),

      child: Column(children: children),
    );
  }

  // PREFERENCES SANS CHOIX DE DESIGN

  Widget preferencesCard() {
    return menuCard([
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),

        secondary: Container(
          width: 38,
          height: 38,

          decoration: BoxDecoration(
            color: pastel,
            borderRadius: BorderRadius.circular(10),
          ),

          child: const Icon(
            Icons.notifications_outlined,
            color: primary,
            size: 21,
          ),
        ),

        title: const Text(
          'Notifications',
          style: TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),

        value: notificationsEnabled,

        onChanged: (value) {
          setState(() {
            notificationsEnabled = value;
          });

          showPending('Préférence de notifications');
        },
      ),

      const Divider(height: 1, color: border),

      menuItem(Icons.language_outlined, 'Langue : Français'),
    ]);
  }

  // DECONNEXION

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) => AlertDialog(
        title: const Text('Déconnexion', style: TextStyle(color: dark)),

        content: const Text(
          'Souhaitez-vous déconnecter de votre espace client ?',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },

            child: const Text('Annuler'),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },

            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await AuthService.instance.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,

      MaterialPageRoute(builder: (context) => const LoginScreen()),

      (route) => false,
    );
  }

  Widget logoutButton() {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: red,
        backgroundColor: const Color(0xFFFFF1F2),

        side: const BorderSide(color: Color(0xFFF3C4C7)),

        padding: const EdgeInsets.all(17),

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      onPressed: logout,

      icon: const Icon(Icons.logout, size: 21),

      label: const Text(
        'Se déconnecter',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    );
  }

  // STRUCTURE PRINCIPALE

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
          return Padding(
            padding: const EdgeInsets.all(30),

            child: Column(
              children: [
                const Icon(Icons.error_outline, color: primary, size: 35),

                const SizedBox(height: 15),

                const Text(
                  'Impossible de charger votre profil.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 15),

                TextButton(
                  onPressed: () {
                    setState(() {
                      profileFuture = ProfileService().fetchProfile(
                        firstName: widget.firstName,
                      );
                    });
                  },

                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data!;

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              header(),

              const SizedBox(height: 20),

              profileCard(data),

              sectionTitle('Mes informations'),

              informationCard(data),

              sectionTitle('Sécurité du compte'),

              menuCard([
                menuItem(Icons.lock_outline, 'Modifier mon mot de passe'),

                const Divider(height: 1, color: border),

                menuItem(
                  Icons.face_retouching_natural,
                  'Reconnaissance faciale',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BiometricScreen(),
                      ),
                    );
                  },
                ),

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
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdvisorContactScreen(),
                      ),
                    );
                  },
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
        );
      },
    );
  }
}
