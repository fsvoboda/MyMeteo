# MyMeteo

Un widget pour l'écran CarPlay (et l'écran d'accueil de l'iPhone), en petite taille, lisible de loin : texte blanc sur fond noir, gros caractères, rien sur quoi appuyer.

## Ce qu'il affiche

1. **Votre commune** (suivie par le GPS) : nom de la commune, température, icône du temps, et pluie à venir dans les 3 prochaines heures (probabilité et quantité).
2. **Votre région** : la météo de la ville principale de la région où vous êtes (par exemple Rennes pour la Bretagne). Les 13 régions métropolitaines, la Corse et les départements d'outre-mer sont prévus.
3. **La France** : l'alerte de vigilance la plus forte du jour, sur fond jaune, orange ou rouge, avec le phénomène (vent, orages, canicule...). S'il n'y en a pas : « Pas de vigilance ».

Le widget se rafraîchit environ toutes les 20 minutes (iOS reste libre de décaler). Si le réseau ou la position manquent, il garde le dernier affichage connu et une petite horloge jaune apparaît à côté du nom de la commune.

Sources : Open-Meteo (météo, gratuit, sans clé) et Meteoalarm (vigilance, public, sans clé). Aucun compte à créer.

## Second widget : « MyMéteo Thème »

En plus du widget « MyMéteo », l'extension propose un second widget, **MyMéteo Thème** (petite taille uniquement), pensé pour l'écran CarPlay : gros caractères, fort contraste, rien sur quoi appuyer. Le premier widget ne change pas.

Il affiche, sur une image illustrée en fond :

1. **L'heure**, en gros, en rouge profond sur un bandeau clair. Les secondes sont affichées et elle avance toute seule.
2. **La date** en toutes lettres (par exemple « 6 décembre »), qui change à minuit.
3. **Les prévisions sur trois jours** (aujourd'hui, demain, après-demain) pour la commune suivie par le GPS : jour abrégé, petite icône du temps, température maximale puis minimale.

Comme le premier widget, il garde les dernières prévisions connues si le réseau ou la position manquent (et ne les garde que si vous êtes resté au même endroit). Les jours déjà passés disparaissent d'eux-mêmes.

### Où déposer vos images de fond

- Dossier : `Widget/Themes.xcassets/ThemeFond1.imageset/`
- Nom : `ThemeFond1` (par exemple `ThemeFond1.png`). Le plus simple : ouvrir le projet dans Xcode, ouvrir `Widget/Themes.xcassets`, et glisser votre image dans la case « Universal » de `ThemeFond1`.
- Taille conseillée : image carrée d'environ 720 x 720 pixels (au minimum 480 x 480). Les parties importantes au centre : le haut est couvert par l'heure et le bas par les prévisions.
- Vos images ne sont pas envoyées dans le dépôt public (elles sont ignorées par git), seul le fichier de description du dossier l'est.
- L'image s'affiche en couleurs réelles, y compris sur CarPlay (où le widget est teinté : l'heure y passe en blanc sur bandeau sombre).
- Sans image, le widget affiche un fond dégradé du bleu nuit au bleu glacier.
- Pour changer la couleur de l'heure ou le nom de l'image : `Widget/ThemeWidgetView.swift`, tout en haut (`ThemeStyle`).

## Troisième widget : « Prochain événement PUOE »

Un widget en petite taille, pensé pour l'écran CarPlay : gros caractères, fort contraste, rien sur quoi appuyer. Les deux autres widgets ne changent pas.

### Ce qu'il retient dans votre calendrier

- Les événements dont le titre **commence par « PUOE »** (majuscules ou minuscules, espaces au début ignorés) : mariages comme rendez-vous de mariage.
- Le prochain d'entre eux, aujourd'hui ou dans les 24 mois à venir.
- Un événement du jour reste affiché jusqu'à minuit, même terminé, pour garder l'heure dorée en vue. S'il y en a un autre le même jour qui n'est pas terminé, c'est lui qui est affiché.

### Ce qu'il affiche, par ordre d'importance

1. Le compte à rebours en très gros : « J-12 », « Demain » ou « Aujourd'hui ».
2. Le titre, sans « PUOE » ni le tiret, les deux-points ou la barre qui suivent (s'il ne reste rien : « PUOE »).
3. La date (avec l'année à la place du jour de la semaine si ce n'est pas l'année en cours), l'heure sauf pour un événement « journée entière », puis la ville.
4. La météo du jour J sur place (icône et température maximale), seulement quand la date est à moins de 16 jours.
5. L'heure dorée du soir sur place : du moment où le soleil est bas (6° au-dessus de l'horizon) jusqu'à son coucher. Les heures sont celles réglées sur votre iPhone.

Si la place manque, les dernières informations de la liste disparaissent en premier. Sans lieu dans l'événement (ou si le lieu n'est pas reconnu), il n'y a ni ville, ni météo, ni heure dorée.

### Autorisation et messages

Ouvrez MyMeteo et appuyez sur **Autoriser le calendrier**, puis choisissez l'accès complet (nécessaire pour lire les événements). MyMeteo ne modifie rien dans votre calendrier.

- « Ouvrez MyMétéo pour autoriser le calendrier » : l'accès n'est pas accordé.
- « Aucun événement PUOE » : aucun événement « PUOE » trouvé.
- Si le calendrier ne peut pas être lu (iPhone verrouillé, par exemple), le widget garde le dernier événement connu, avec une petite horloge. À défaut : « Calendrier indisponible ».

Le widget se rafraîchit environ toutes les heures : un événement ajouté ou modifié n'apparaît donc pas immédiatement (ouvrir MyMeteo accélère la mise à jour).

Confidentialité : le texte ou la position du lieu est envoyé au service de cartes d'Apple pour trouver la ville, et la position seule à Open-Meteo pour la météo. Les titres de vos événements restent sur l'iPhone.

## Quatrième widget : « Lumière du jour »

Un widget en petite taille, pensé pour l'écran CarPlay : gros caractères, fort contraste, rien sur quoi appuyer. Les trois autres widgets ne changent pas.

### Ce qu'il affiche

1. **La commune** où vous êtes (suivie par le GPS).
2. **Le prochain moment**, avec un grand décompte qui avance tout seul : « Lever dans », « Fin dorée dans » (pendant l'heure dorée du matin), « Heure dorée dans » ou « Coucher dans ».
3. **Les heures de lever et de coucher** du soleil, au format « 8h42 », à l'heure de votre iPhone.
4. **Les heures dorées** du matin (du lever jusqu'à ce que le soleil soit à 6° au-dessus de l'horizon) et du soir (de 6° jusqu'au coucher). Si la place manque, seule celle en cours ou à venir est gardée.

Une fois le soleil couché, le widget montre les heures du lendemain et l'annonce (« Demain · lever dans »). Là où le soleil ne se lève ou ne se couche pas (régions polaires), il l'indique ou met un tiret à la place de l'heure manquante.

### Position et mises à jour

Les heures sont calculées sur l'iPhone : aucune connexion n'est nécessaire pour elles (seul le nom de la commune est demandé au service de cartes d'Apple). Elles sont précises à une ou deux minutes près, sans tenir compte du relief ni des nuages.

Le widget vérifie la position environ toutes les heures. Si elle manque, il garde la dernière connue, avec une petite horloge à côté du nom. Il utilise la même autorisation de position que les autres widgets.

## Installation (Xcode, compte Apple gratuit)

Prérequis : un Mac avec Xcode 26 et un iPhone sous iOS 26.

1. Installer XcodeGen (une seule fois) : `brew install xcodegen`.
2. Dans le dossier `MeteoCarPlay`, lancer : `xcodegen generate`. Cela crée `MeteoCarPlay.xcodeproj`. Ouvrir ce fichier dans Xcode.
3. **Changer le Bundle Identifier** (sans cela Apple refuse, l'identifiant du dépôt est déjà pris par son auteur) :
   - Cliquer sur le projet `MeteoCarPlay` en haut à gauche, cible **MeteoCarPlay** puis onglet *Signing & Capabilities*. Mettre par exemple `fr.votrenom.MeteoCarPlay`.
   - Cible **MeteoCarPlayWidget** : mettre le même identifiant suivi de `.Widget`, par exemple `fr.votrenom.MeteoCarPlay.Widget`. Il doit commencer exactement par l'identifiant de l'app.
4. **Choisir votre Personal Team** dans *Team*, pour les deux cibles. Astuce : pour ne pas le refaire à chaque `xcodegen generate`, créer un fichier `project.local.yml` (ignoré par git) contenant `settings:` puis `  base:` puis `    DEVELOPMENT_TEAM: VOTRE_ID_EQUIPE`. Si la liste est vide : Xcode > Réglages > Comptes, ajouter votre identifiant Apple.
5. **Brancher l'iPhone** au Mac par câble, le déverrouiller et accepter « Faire confiance à cet ordinateur ». Le choisir dans la barre du haut de Xcode (à la place du simulateur).
6. **Activer le mode développeur** sur l'iPhone : Réglages > Confidentialité et sécurité > Mode développeur, activer, redémarrer l'iPhone et confirmer.
7. Cliquer sur **Lancer** (le triangle) dans Xcode. Au premier lancement, si l'iPhone refuse d'ouvrir l'app : Réglages > Général > VPN et gestion de l'appareil, faire confiance à votre profil développeur.
8. Dans l'app, appuyer sur **Autoriser la position** puis choisir « Lors de l'utilisation de l'app » (ou « Autoriser pendant l'utilisation »). Pour le widget « Prochain événement PUOE », appuyer aussi sur **Autoriser le calendrier**.
9. **Ajouter le widget à l'écran d'accueil CarPlay** : sur l'iPhone, ajouter le widget « MyMeteo » (petite taille) à l'écran d'accueil comme n'importe quel widget ; il apparaît aussi sur CarPlay dans la vue des widgets (réglages d'affichage de CarPlay : Réglages > Général > CarPlay > votre voiture, et glisser vers l'écran des widgets dans la voiture).
10. **Réinstaller tous les 7 jours** : avec un compte gratuit, l'app expire au bout de 7 jours. Rebrancher l'iPhone et relancer depuis Xcode (le triangle). Vos réglages sont conservés.

## Tester avec CarPlay Simulator

1. Dans Xcode : menu Xcode > Open Developer Tool > **Simulator**, puis dans le Simulator : I/O > External Displays > **CarPlay**. (Selon les versions, l'application « CarPlay Simulator » des *Additional Tools for Xcode* sert aussi.)
2. Lancer l'app sur un simulateur iPhone (la position se règle dans le Simulator : Features > Location).
3. Sur l'écran CarPlay, ouvrir la vue des widgets pour voir le rendu. Ajoutez d'abord le widget dans l'iPhone simulé.

Remarque : le simulateur ne remplace pas un vrai essai en voiture (luminosité, distance de lecture, position GPS réelle).

## Clé Météo-France (facultatif, vide)

Le fichier `Packages/MeteoCore/Sources/MeteoCore/Config.swift` contient `meteoFranceAPIKey`, laissé vide. La vigilance marche déjà sans clé via Meteoalarm ; ce champ est réservé au cas où vous voudriez plus tard brancher l'API officielle de Météo-France (clé gratuite sur portail-api.meteofrance.fr). Pour l'instant, le remplir ne change rien.

## Vérifier la logique sans Xcode

Dans `Packages/MeteoCore` : `swift test` (49 tests : lecture d'Open-Meteo, prévisions sur trois jours, lecture des alertes, choix de la ville de région, textes affichés, choix du prochain événement, calcul du lever, du coucher et des heures dorées, prochain moment de lumière).

## Limites à connaître

- Un widget ne peut pas être « en direct » : iOS décide du moment exact des mises à jour. Prévoir quelques minutes de retard.
- Le widget lit la position avec l'autorisation « pendant l'utilisation » ; si vous la retirez, il affiche le dernier état connu.
- La vigilance vient du flux Meteoalarm : elle peut ne pas être identique, à la minute près, à vigilance.meteofrance.fr.
