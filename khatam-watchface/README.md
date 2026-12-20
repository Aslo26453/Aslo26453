# Khatam — cadran prière pour Garmin fenix 8 (AMOLED 47 / 51 mm)

Cadran Connect IQ centré sur les heures de prière, construit autour d'une étoile à huit branches.

## Ce que fait la version 1

- **Cadran actif** : heure 24 h, date et date hégirienne, prochaine prière en anglais et en arabe, compte à rebours dans une couleur à part, arc du jour découpé en cinq prières.
- **Appui long sur une complication** : ouvre l'écran Garmin correspondant (pas, cardio, Body Battery, météo, stress, calories, batterie, coucher du soleil, notifications).
- **Huit emplacements de données** dans les branches de l'étoile : pas, cardio, Body Battery, température, stress, calories, batterie, coucher du soleil, notifications, ou vide.
- **Toujours allumé** : date, météo, heure fine, prochaine prière, compte à rebours, avec décalage anti-marquage.
- **Mode nuit** : tout en rouge (selon le mode sommeil de la montre, d'Isha à Fajr, ou heures choisies).
- **Alertes de prière** (visuelles) : écran dédié X minutes avant et à l'heure de la prière.
- **Azkar** (visuels) : 26 textes (zikr, ayah, dua, hadith), tirés au hasard ou à la suite, à la fréquence choisie. Par défaut en **bande en bas de l'écran** (l'heure reste visible) ; plein écran au choix dans le menu.
- **Quatre styles dans le même cadran** : Khatam (étoile), Mihrab (arche), Ufuq (horizon), Kufi (liste), au choix dans le menu.
- **Alertes et azkar** : ils disparaissent d'eux-mêmes après la durée choisie (5 à 20 s) ; un **appui long** sur l'écran les ferme tout de suite. Garmin ne transmet pas le toucher simple ni le glissement à un cadran.
- **Position automatique** : le cadran prend la position la plus récente entre le dernier point GPS de la montre et la position envoyée par le téléphone avec la météo. Dès que tu t'es déplacé d'environ 2 km, ou que le fuseau horaire change, les horaires sont recalculés.
- Les heures de prière sont calculées sur la montre à partir de sa dernière position connue (14 méthodes de calcul ; par défaut la méthode algérienne du ministère des Affaires religieuses, Fajr 18° et Isha 17°).

Un cadran Garmin ne peut ni vibrer ni sonner : alertes et azkar s'affichent quand on regarde la montre.

## État

Le projet **compile sans erreur** pour `fenix847mm` (fenix 8 AMOLED 47 et 51 mm) avec le SDK Connect IQ 9.3.0.
Il **n'a pas encore été exécuté** dans le simulateur ni sur une montre : le premier essai réel reste à faire.

## Installer sur la montre (sans passer par le store)

1. Brancher la montre en USB sur un ordinateur.
2. Copier `dist/khatam.prg` dans le dossier `GARMIN/APPS` de la montre.
3. Débrancher, puis choisir le cadran « Khatam Prayer » sur la montre.

Tous les réglages se font **sur la montre** : maintenir le cadran appuyé, puis ouvrir la personnalisation du cadran.
L'application Connect IQ du téléphone n'affiche les réglages que pour les cadrans installés depuis le store.

## Compiler

```
java -jar <sdk>/bin/monkeybrains.jar -o bin/khatam.prg -f monkey.jungle -y <cle_developpeur.der> -d fenix847mm
```

## Régénérer les images arabes

L'affichage de texte de Garmin ne sait pas lier les lettres arabes ; tout le texte arabe est donc dessiné à l'avance.

```
node tools/gen_icons.js
python3 tools/gen_assets.py ReemKufi.ttf NotoNaskhArabic.ttf
```

La liste des azkar est dans `tools/gen_assets.py` (`AZKAR`). **Elle doit être relue avant diffusion.**

## Organisation

- `source/PrayerCalc.mc` : heures de prière et date hégirienne.
- `source/KhatamView.mc` : affichage des cinq écrans et logique des alertes.
- `source/AzkarData.mc` : généré.
- `resources/settings` : réglages exposés au téléphone.
- `docs/design.md` : ce qui a été décidé et pourquoi.
