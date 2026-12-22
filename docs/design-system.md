# Design system

Règle unique : **un écran choisit un rôle, jamais une valeur.** Les couleurs,
tailles de texte et rayons ne s'écrivent que dans `lib/config/theme/`.
`test/theme/tokens_usage_test.dart` échoue si un écran y déroge.

## Tokens

| Besoin | Source | Accès |
|---|---|---|
| Surfaces, texte, remplissages | `ColorScheme` | `context.colorScheme` |
| Couleurs sans rôle Material | `AppColors` | `context.appColors` |
| Texte | `TextTheme` (Poppins, embarquée) | `context.textTheme` |
| Espacement (base 4) | `AppSpacing` | 4, 8, 12, 16, 20, 24, 32 |
| Rayons | `AppRadius` | 8 badge · 12 contrôle · 16 carte et bouton · 24 grande surface |
| Icônes | `AppIconSize` | 16, 20, 24, 48 |
| Durées | `AppDurations` | défilement, snackbar |

### Couleurs à retenir

| Rôle | Usage |
|---|---|
| `scaffoldBackgroundColor` | Fond de page. Vient du thème : ne pas le passer au `Scaffold` |
| `surfaceContainer` | Cartes, barre du bas, feuilles, dialogues |
| `surfaceContainerHigh` | Badges et puces |
| `onSurface` / `onSurfaceVariant` | Texte principal / secondaire. Pas d'opacité à la main |
| `primary` + `onPrimary` | Remplissage : bouton, FAB, sélection |
| `appColors.accent` | La marque **en avant-plan** : icône, lien, onglet actif |
| `appColors.category(c)` | Icône de catégorie. Jamais un fond sous du texte |

### Échelle typographique

| Rôle | Taille / graisse | Usage |
|---|---|---|
| `displayLarge` | 60 / 700 | Minuteur |
| `displaySmall` | 36 / 700 | Titre d'onglet |
| `headlineSmall` | 24 / 600 | Titre d'une tâche en édition |
| `titleLarge` | 18 / 700 | Barre d'app, section, dialogue |
| `titleMedium` | 16 / 600 | Titre de carte, bouton |
| `bodyLarge` · `bodyMedium` · `bodySmall` | 16 · 14 · 12 / 400 | Corps |
| `labelLarge` · `labelSmall` | 14 / 600 · 12 / 500 | Puce · badge |

## Composants (`lib/widgets/`)

| Composant | Quand l'utiliser | États et variantes |
|---|---|---|
| `TaskCard` | Toute tâche affichée en ligne | à faire, terminée, en retard (`isOverdue`) ; avec ou sans note et heure |
| `AppButton` | Action avec libellé | `primary`, `secondary` ; normal, chargement, désactivé |
| `CategoryChip` | Choisir ou filtrer une catégorie | sélectionnée ou non ; `null` = toutes |
| `CategoryIcon` | Montrer une catégorie | — |
| `PickerButton` | Valeur qui ouvre un sélecteur | effaçable avec `onCleared` |
| `TaskForm` | Créer ou modifier une tâche | bouton en chargement ; heure facultative |
| `AppBadge` | Métadonnée courte, non cliquable | avec ou sans icône |
| `SectionHeader` | Titre de section | avec ou sans nombre, avec ou sans `action` |
| `AppCard` | Une information et son titre | avec ou sans sous-titre |
| `ActivityHeatmap` | Activité par jour sur 12 mois | jour choisi, aujourd'hui |
| `EmptyState` | Zone vide ou en erreur | défaut, `.error` |
| `AppAlert` (`utils/`) | Retour à l'utilisateur | `showMessage`, `showUndo`, `showError`, `confirmDelete` |

### `TaskCard`

| Propriété | Type | Description |
|---|---|---|
| `task` | `Task` | La tâche |
| `onTap` | `VoidCallback` | Ouvre la tâche |
| `onToggle` | `VoidCallback` | Change son état terminé |

Accessibilité : deux cibles distinctes d'au moins 48 px ; l'état est annoncé par
« Mark as done » / « Mark as not done » ; la catégorie est annoncée par son nom,
la couleur n'est donc jamais seule à porter l'information.

```dart
TaskCard(
  task: task,
  onTap: () => context.push(RouteLocation.modifyTask, extra: task),
  onToggle: () => ref
      .read(taskProvider.notifier)
      .updateTask(task.copyWith(isCompleted: !task.isCompleted)),
)
```

### `AppButton`

| Propriété | Type | Défaut | Description |
|---|---|---|---|
| `label` | `String` | requis | Verbe + objet : « Create Task » |
| `onPressed` | `VoidCallback?` | requis | `null` désactive |
| `icon` | `IconData?` | `null` | Remplacée par l'indicateur pendant le chargement |
| `isLoading` | `bool` | `false` | Ignore les appuis |
| `variant` | `AppButtonVariant` | `primary` | Un seul `primary` par écran |

## Motifs

- **Écriture qui échoue** : `HomeScreen` affiche l'erreur de `taskProvider`, quel
  que soit l'écran. L'écran appelant vérifie `taskProvider.error` avant
  d'annoncer un succès ou de se fermer. À la création, `createTask` renvoie si la
  tâche est enregistrée : c'est ce qui ferme l'écran, pour ne pas créer de doublon
  quand seule la relecture échoue.
- **Assistant** : une panne s'affiche dans la conversation, avec un message qui
  dit quoi faire, jamais l'exception. Une création est confirmée par `AppAlert`,
  d'après l'enregistrement et non d'après la réponse du modèle.
- **Terminer une tâche** : toujours `toggleTask`, qui propose « Undo ».
- **Accueil** : toujours aujourd'hui. `DayPlan` place chaque tâche à un seul
  endroit : en retard, prochaine, ou reste du jour.
- **Statistiques** : calculées par `ActivityStats`. Le texte constate un écart
  sans le juger : pas de rouge, pas de « série perdue ».
- **Suppression** : toujours `AppAlert.confirmDelete`.
- **Bouton icône seul** : toujours un `tooltip`, lu par les lecteurs d'écran.
- **Icônes** : Material uniquement.
- **Langue de l'interface** : anglais.
- **Focus** : sombre dans les deux thèmes, volontairement. C'est la seule exception.

## Ajouter ou changer un token

1. Chercher d'abord un rôle `ColorScheme` existant.
2. Sinon, l'ajouter à `AppColors` en clair **et** en sombre.
3. Ajouter sa paire à `test/theme/contrast_test.dart` (4,5:1 texte, 3:1 icône).
