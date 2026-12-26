# L2J Academy — SwiftUI natif

Vraie app Apple en SwiftUI, pour L2J seul. Noir et blanc, fond noir par défaut,
Liquid Glass natif iOS/macOS 26. Même projet pour iPhone et Mac (app Mac native,
pas simulateur ni version iPad).

## Contenu

- 9 matières, 45 leçons (5 par matière), 135 questions de quiz, 135 flashcards
  — repris de la version React (`data.json` embarqué dans l'app).
- Accueil « Bonjour L2J », série de jours, XP, niveau (Curieux → Légende du Bac),
  recherche, grille des matières, « Continuer à apprendre ».
- Leçon / Quiz / Flashcards par leçon, profil avec progression par matière.
- XP : +20 leçon lue, +10 bonne réponse (une fois par question). Série +1 au
  premier gain du jour. Progression sauvegardée sur l'iPhone (UserDefaults),
  zéro au départ. Aucun classement.
- Bouton rond lune/soleil en haut à droite pour le mode clair/sombre.
- Barre du bas Apprendre / Profil : TabView native, automatiquement en
  Liquid Glass sur iOS 26.

## Liquid Glass

`Glass.swift` utilise `glassEffect(.regular)` et `.interactive()` d'iOS/macOS 26
quand le SDK et le système le permettent. Sinon (iOS 17–25, macOS 14–25 ou Xcode plus ancien),
repli automatique en verre dépoli `.ultraThinMaterial`. Le garde-fou
`#if compiler(>=6.2)` permet de compiler même sans le SDK iOS 26.

## Ouvrir dans Xcode

Ouvrir `L2JAcademy.xcodeproj`.

- **iPhone** : destination ton iPhone (ou un simulateur), puis Play. iOS 17 minimum.
- **Mac** : destination **My Mac**, puis Play. Vraie app macOS native
  (macOS 14 minimum), fenêtre redimensionnable, Réglages aussi dans le menu
  L2JAcademy > Réglages (⌘,). Notifications macOS comprises.

Identifiant `com.l2j.academy` sur les deux. Progression séparée entre
iPhone et Mac (UserDefaults local à chaque appareil).

## IPA sans Xcode (GitHub Actions)

Le workflow `.github/workflows/build-ipa.yml` fabrique un IPA **non signé**
sur un runner macOS gratuit (dépôt public = minutes illimitées) :

1. Pousser ce dossier sur un dépôt GitHub public.
2. Onglet **Actions** → « Build IPA non signé (L2J Academy Swift) » → **Run workflow**
   (ou pousser sur `main`, ça lance tout seul).
3. Quand c'est vert, télécharger l'artefact `L2J-Academy-Swift-unsigned-ipa`
   (contient `L2J-Academy-Swift-unsigned.ipa`, gardé 30 jours).
4. Installer avec **Sideloadly** (site officiel uniquement) : brancher l'iPhone,
   glisser l'IPA, identifiant Apple saisi **dans Sideloadly seulement**,
   puis sur l'iPhone : Réglages → Général → VPN et gestion de l'appareil →
   Faire confiance.

Limites compte Apple gratuit : signature valable **7 jours** (réinstaller
ensuite), 3 apps max par ce biais. La progression de cette app est séparée
de celle du site Vercel.

Note runner : `macos-26` donne Xcode 26 / SDK iOS 26, nécessaire pour le vrai
Liquid Glass. Si le runner n'est pas disponible, passer à `macos-15` :
l'app compile quand même, avec le verre dépoli de repli.
