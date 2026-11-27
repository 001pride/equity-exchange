EXS — Equity Exchange System

Plateforme de trading d'actions pensée pour le mobile et destinée à la zone CEMAC, en particulier au Cameroun. EXS est un **projet académique** : le courtier, les prix, les dépôts et les retraits sont simulés. Aucun argent réel n'est manipulé.
Fonctionnalités de l'API

- Inscription (18 ans minimum), connexion et routes protégées par JWT
- Compte et portefeuille en XAF créés automatiquement à l'inscription
- Liste des instruments, cotation et carnet d'ordres simulés
- Ordres au marché et à cours limité (passage, consultation, annulation) avec clé d'idempotence
- Positions et historique des transactions
- Dépôts et retraits simulés
- Couche « Provider/Adapter » : la logique métier est séparée du courtier (`mock`, `manual`)

L'application mobile Flutter contient les écrans d'authentification, de marchés, d'ordres, de portefeuille (titres et espèces) et de profil.

Stack

| Partie | Technologies |
| --- | --- |
| API | Node.js, TypeScript, Fastify |
| Données | PostgreSQL, Prisma, Redis, BullMQ |
| Mobile | Flutter, Provider, Dio, go_router |
| Environnement | Docker Compose (PostgreSQL et Redis) |

Structure


backend/   API Fastify, schéma et migrations Prisma
mobile/    Application Flutter
infra/     docker-compose.yml
docs/      Décisions d'architecture et bugs résolus
UMLs/      Diagrammes de conception


Conception : [diagramme de composants](UMLs/component.png) · [diagramme entité-relation](UMLs/E_R-diagram.png). Ces diagrammes décrivent la cible ; certains éléments (Mobile Money, tableau de bord opérateur) ne sont pas implémentés.

## Lancer le projet

Prérequis : Node.js 20 ou plus, Docker, Flutter (Dart 3.12 ou plus).

### 1. Base de données et Redis

```bash
docker compose -f infra/docker-compose.yml up -d
```

### 2. API

Créer `backend/.env` :

```env
DATABASE_URL="postgresql://exs:exs_dev_pass@localhost:5432/exs_trading"
JWT_SECRET="remplacer-par-une-longue-valeur-aleatoire"
NODE_ENV="development"
```

Puis :

```bash
cd backend
npm install
npm run db:generate
npm run db:deploy
npm run db:seed
npm run dev
```

L'API écoute sur `http://localhost:3000`. Vérification : `GET /health`.

Pour tester, créez un compte avec `POST /auth/register` (le mot de passe de l'utilisateur de démonstration inséré par le seed est un simple texte de remplacement).

### 3. Application mobile

```bash
cd mobile
flutter pub get
flutter run
```

Par défaut, l'application vise l'API locale depuis l'émulateur Android. Pour une autre adresse :

```bash
flutter run --dart-define=API_BASE_URL=https://votre-api.example.com
```

## Principales routes

| Méthode et route | Rôle | JWT |
| --- | --- | --- |
| `POST /auth/register`, `POST /auth/login` | Inscription, connexion | non |
| `GET /instruments`, `GET /instruments/:symbol` | Instruments | non |
| `GET /instruments/:symbol/quote`, `/orderbook` | Cotation, carnet | non |
| `POST /orders`, `GET /orders`, `GET /orders/:id`, `DELETE /orders/:id` | Ordres | oui |
| `GET /portfolio/positions`, `/portfolio/transactions` | Portefeuille titres | oui |
| `GET /wallets`, `POST /wallets/deposit/mock`, `POST /wallets/withdraw` | Espèces (simulé) | oui |

## Ce que j'ai appris

- **Contrôle d'accès (IDOR).** Des routes identifiaient le compte à partir d'un paramètre envoyé par le client. Le compte est désormais déduit du jeton JWT (`resolveAccountId` dans `auth.guard.ts`).
- **Encapsulation Fastify.** Le gestionnaire d'erreurs doit être enregistré avant les plugins de routes, sinon les erreurs métier renvoient de mauvais codes HTTP.
- **Migrations Prisma.** Pousser le schéma directement sur une base casse ensuite `migrate deploy`.

## Limites connues et prochaines étapes

- Les ordres sont traités directement par l'API ; la file BullMQ n'est pas encore utilisée pour leur exécution.
- La passerelle WebSocket n'est pas encore branchée dans `app.ts`, et devra authentifier le client par JWT (elle lit aujourd'hui `accountId` dans l'URL).
- La route de rafraîchissement du jeton doit vérifier le jeton de rafraîchissement lui-même.
- Les ordres d'achat au marché ne vérifient pas les fonds avant exécution.
- Pas encore de tests automatisés ni d'intégration continue.
