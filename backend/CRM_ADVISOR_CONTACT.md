# Lien local Carrez Connect ↔ CRM conseiller

Le conseiller est lu à la demande depuis les relations CRM existantes :

- `clients.user_id` → `users.id` pour le conseiller affecté ;
- `clients.id` est référencé par `payment_customer_links.crm_customer_reference` ;
- `payment_customer_links.crm_environment` choisit strictement `maroc` ou `france`.

La résolution n’effectue aucune recherche par e-mail et ne croise jamais les bases Maroc et France. Le mobile ne conserve que la référence client et le pays ; les coordonnées sont lues dans le CRM.

## Connexions locales

Définir dans `backend/.env` les variables `CRM_AUTH_DB_*`, `CRM_MAROC_DB_*` et `CRM_FRANCE_DB_*` (hôte, port, utilisateur, mot de passe) ainsi que `CRM_AUTH_DATABASE`, `CRM_MAROC_DATABASE` et `CRM_FRANCE_DATABASE`. Les connexions CRM sont distinctes : schéma partagé `crm_auth`, données métier `crmcarrez` et `crm_france` par défaut. Des identifiants communs peuvent être fournis via `CRM_DB_*`. Ne pas mettre ces valeurs dans le dépôt.

## Provisionner un compte de test local

Après avoir vérifié l’association réelle dans le CRM local, le responsable peut établir le lien sans modifier le CRM :

```text
php artisan crm:link-mobile-client <mobileUserId> <crmClientId> <maroc|france>
```

La commande est limitée à `APP_ENV=local`, vérifie l’existence du client et d’un conseiller actif, puis n’écrit que dans `payment_customer_links` de Carrez Connect. Le flux de synchronisation de confiance peut ensuite alimenter ces mêmes champs.

## Demande de rappel

Après confirmation explicite du client, l’API crée un événement dans le calendrier CRM (`events`) de la base métier indiquée par `crm_environment`, affecté au conseiller de `clients.user_id`. Aucun e-mail, appel, message ou autre communication n’est déclenché par cette transmission. Les tests utilisent des connexions SQLite en mémoire.
