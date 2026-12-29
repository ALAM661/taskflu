# Module Paiements — intégration locale

Le module associe un utilisateur Sanctum à une référence CRM unique dans `payment_customer_links`. Les paiements appartiennent à cette association, jamais à une recherche par e-mail. Les données CRM peuvent être synchronisées par un adaptateur de confiance avec `source=crm` ou `source=carrez_pay_manager`.

Tant que le CRM n’est pas relié, l’API retourne `crm_connected=false` et des montants `null`; Flutter les présente sous la forme « — € » et affiche « Aucune donnée de paiement disponible ». Aucune donnée de remplacement n’est fournie.

## Variables backend prévues

À ajouter uniquement dans l’environnement Laravel qui exécutera l’intégration réelle :

```dotenv
PAYMENTS_CRM_PROVIDER=unconfigured
STRIPE_CONNECT_ENABLED=false
STRIPE_SECRET_KEY=
STRIPE_CONNECT_WEBHOOK_SECRET=
STRIPE_WEBHOOK_TOLERANCE=300
```

Les clés Stripe restent exclusivement dans l’environnement backend. Elles ne sont ni intégrées à Flutter, ni retournées par les API. Le checkout est désactivé : « Payer maintenant » explique qu’aucun débit n’est possible et ne contacte pas Stripe.

Le client CRM/Carrez Pay Manager devra créer les associations sécurisées en utilisant `user_id` authentifié et une référence CRM unique. Aucune correspondance par e-mail n’est prévue.

## Webhook Stripe Connect préparé

`POST /api/payments/webhooks/stripe` vérifie la signature `Stripe-Signature`, le timestamp et sa fenêtre de tolérance. Les identifiants d’événement sont uniques en base et le traitement est transactionnel/idempotent. Les événements pris en charge sont `payment_intent.succeeded`, `payment_intent.payment_failed` et `charge.refunded`. Une transaction n’est mise à jour que si le compte Stripe Connect correspond à celui lié au paiement.

La création de paiements Stripe, la synchronisation CRM/Carrez Pay Manager et la fourniture des reçus privés restent à raccorder lorsque leurs accès et contrats d’API seront disponibles.
