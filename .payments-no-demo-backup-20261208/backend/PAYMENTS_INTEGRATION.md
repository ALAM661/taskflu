# Module Paiements — intégration locale

Le module associe un utilisateur Sanctum à une référence CRM unique dans `payment_customer_links`. Les paiements appartiennent à cette association, jamais à une recherche par e-mail. Les données CRM peuvent être synchronisées par un adaptateur de confiance avec `source=crm` ou `source=carrez_pay_manager`.

## Variables backend prévues

À ajouter uniquement dans l’environnement Laravel qui exécutera l’intégration réelle :

```dotenv
PAYMENTS_DEMO_ENABLED=true
PAYMENTS_CHECKOUT_ENABLED=false
PAYMENTS_CRM_PROVIDER=unconfigured
STRIPE_CONNECT_ENABLED=false
STRIPE_SECRET_KEY=
STRIPE_CONNECT_WEBHOOK_SECRET=
STRIPE_WEBHOOK_TOLERANCE=300
```

Les clés Stripe restent exclusivement dans l’environnement backend. Elles ne sont ni intégrées à Flutter, ni retournées par les API. Le checkout reste désactivé : « Payer maintenant » explique qu’aucun débit n’est possible et ne contacte pas Stripe.

Les données de démonstration sont créées pour l’utilisateur Sanctum courant seulement, avec une référence `DEMO-CUSTOMER-*` et `is_demo=true`; la route est refusée hors environnements `local` et `testing`.

## Webhook Stripe Connect préparé

`POST /api/payments/webhooks/stripe` vérifie la signature `Stripe-Signature`, le timestamp et sa fenêtre de tolérance. Les identifiants d’événement sont uniques en base et le traitement est transactionnel/idempotent. Les événements pris en charge sont `payment_intent.succeeded`, `payment_intent.payment_failed` et `charge.refunded`. Une transaction n’est mise à jour que si le compte Stripe Connect correspond à celui lié au paiement.

La création de paiements Stripe, la synchronisation CRM/Carrez Pay Manager et la fourniture des reçus privés restent à raccorder lorsque leurs accès et contrats d’API seront disponibles.
