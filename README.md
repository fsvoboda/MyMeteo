# MyMeteo

Un widget pour l'écran CarPlay (et l'écran d'accueil de l'iPhone), en petite taille, lisible de loin : texte blanc sur fond noir, gros caractères, rien sur quoi appuyer.

## Ce qu'il affiche

1. **Votre commune** (suivie par le GPS) : nom de la commune, température, icône du temps, et pluie à venir dans les 3 prochaines heures (probabilité et quantité).
2. **Votre région** : la météo de la ville principale de la région où vous êtes (par exemple Rennes pour la Bretagne). Les 13 régions métropolitaines, la Corse et les départements d'outre-mer sont prévus.
3. **La France** : l'alerte de vigilance la plus forte du jour, sur fond jaune, orange ou rouge, avec le phénomène (vent, orages, canicule...). S'il n'y en a pas : « Pas de vigilance ».

Le widget se rafraîchit environ toutes les 20 minutes (iOS reste libre de décaler). Si le réseau ou la position manquent, il garde le dernier affichage connu et une petite horloge jaune apparaît à côté du nom de la commune.

Sources : Open-Meteo (météo, gratuit, sans clé) et Meteoalarm (vigilance, public, sans clé). Aucun compte à créer.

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
8. Dans l'app, appuyer sur **Autoriser la position** puis choisir « Lors de l'utilisation de l'app » (ou « Autoriser pendant l'utilisation »).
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

Dans `Packages/MeteoCore` : `swift test` (18 tests : lecture d'Open-Meteo, lecture des alertes, choix de la ville de région, textes affichés).

## Limites à connaître

- Un widget ne peut pas être « en direct » : iOS décide du moment exact des mises à jour. Prévoir quelques minutes de retard.
- Le widget lit la position avec l'autorisation « pendant l'utilisation » ; si vous la retirez, il affiche le dernier état connu.
- La vigilance vient du flux Meteoalarm : elle peut ne pas être identique, à la minute près, à vigilance.meteofrance.fr.
