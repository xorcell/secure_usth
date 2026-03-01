# Tests Unitaires - USTH Secure

Ce répertoire contient les tests unitaires pour tous les use cases de l'application USTH Secure.

## Structure des Tests

```
test/
├── domain/
│   └── usecases/
│       ├── auth/
│       │   ├── login_usecase_test.dart
│       │   ├── logout_usecase_test.dart
│       │   └── register_usecase_test.dart
│       ├── conversation/
│       │   ├── get_conversations_usecase_test.dart
│       │   ├── get_conversation_history_usecase_test.dart
│       │   └── send_message_usecase_test.dart
│       └── device/
│           └── register_device_usecase_test.dart
└── README.md
```

## Prérequis

Les tests utilisent les packages suivants (déjà dans `pubspec.yaml`) :
- `flutter_test` - Framework de test Flutter
- `mockito` - Génération de mocks
- `build_runner` - Génération de code

## Génération des Mocks

Avant d'exécuter les tests, vous devez générer les classes mock :

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Cette commande génère automatiquement les fichiers `.mocks.dart` pour tous les tests annotés avec `@GenerateMocks`.

## Exécution des Tests

### Exécuter tous les tests
```bash
flutter test
```

### Exécuter un test spécifique
```bash
flutter test test/domain/usecases/auth/login_usecase_test.dart
```

### Exécuter les tests d'une catégorie
```bash
# Tests d'authentification
flutter test test/domain/usecases/auth/

# Tests de conversations
flutter test test/domain/usecases/conversation/

# Tests de dispositifs
flutter test test/domain/usecases/device/
```

### Exécuter les tests avec couverture
```bash
flutter test --coverage
```

Puis visualiser la couverture :
```bash
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## Description des Tests

### Tests d'Authentification

#### login_usecase_test.dart
- ✅ Login et enregistrement d'appareil réussis
- ✅ Échec de login (identifiants invalides)
- ✅ Login réussi mais échec d'enregistrement d'appareil
- ✅ Erreur réseau

#### logout_usecase_test.dart
- ✅ Logout réussi
- ✅ Échec du logout
- ✅ Erreur réseau

#### register_usecase_test.dart
- ✅ Inscription et enregistrement d'appareil réussis
- ✅ Échec d'inscription (nom d'utilisateur existant)
- ✅ Inscription réussie mais échec d'enregistrement d'appareil
- ✅ Erreur réseau

### Tests de Conversations

#### get_conversations_usecase_test.dart
- ✅ Récupération réussie de la liste des conversations
- ✅ Liste vide quand aucune conversation n'existe
- ✅ Échec de récupération
- ✅ Erreur réseau
- ✅ Erreur de cache

#### get_conversation_history_usecase_test.dart
- ✅ Récupération réussie de l'historique des messages
- ✅ Liste vide quand aucun message n'existe
- ✅ Échec de récupération
- ✅ Erreur réseau
- ✅ Erreur de cache

#### send_message_usecase_test.dart
- ✅ Envoi de message réussi
- ✅ Échec quand le destinataire n'a pas d'appareils
- ✅ Échec de récupération des appareils
- ✅ Échec d'envoi WebSocket
- ✅ Utilisation du premier appareil quand plusieurs appareils existent

### Tests de Dispositifs

#### register_device_usecase_test.dart
- ✅ Enregistrement d'appareil réussi
- ✅ Échec d'enregistrement
- ✅ Erreur réseau
- ✅ Appareil déjà enregistré

## Bonnes Pratiques

Les tests suivent le pattern AAA (Arrange-Act-Assert) :
- **Arrange** : Configuration des mocks et des données de test
- **Act** : Exécution de la méthode à tester
- **Assert** : Vérification des résultats et des interactions

Chaque test vérifie également :
- Le résultat retourné (Success/Failure)
- Les appels aux repositories (avec `verify`)
- Qu'aucun appel supplémentaire n'est fait (avec `verifyNoMoreInteractions`)

## Dépannage

### Erreur "MockXXX is not defined"
Vous devez générer les mocks :
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Erreur de dépendances
Assurez-vous que toutes les dépendances sont installées :
```bash
flutter pub get
```

### Cache build_runner
En cas de problème, nettoyez le cache :
```bash
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

## Ajout de Nouveaux Tests

Pour ajouter un nouveau test :

1. Créez un fichier `xxx_test.dart` dans le bon répertoire
2. Ajoutez l'annotation `@GenerateMocks([Repository1, Repository2])`
3. Importez le fichier mock : `import 'xxx_test.mocks.dart';`
4. Écrivez vos tests en suivant le pattern AAA
5. Générez les mocks avec `build_runner`
6. Exécutez les tests

## Ressources

- [Documentation Flutter Testing](https://docs.flutter.dev/testing)
- [Mockito Package](https://pub.dev/packages/mockito)
- [Clean Architecture Testing Best Practices](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
