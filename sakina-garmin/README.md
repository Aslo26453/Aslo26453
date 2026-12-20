# Sakina — santé, sommeil et Sunnah sur Garmin Fenix 8

Application Connect IQ (langage Monkey C) pour **Fenix 8 Solar 51 mm**.
Elle lit les données santé de la montre, les résume dans un tableau de bord
et donne des conseils pratiques accompagnés d'un hadith authentique ou d'un
verset, avec sa référence. **Les conseils sont en arabe** par défaut
(le français reste disponible dans les réglages).

![Les 7 pages dans le simulateur Garmin (Fenix 8 Solar 51 mm)](docs/simulateur-fr.png)

![Interface et conseils en arabe dans le simulateur](docs/simulateur-ar.png)

**Langue** : sur la montre, dans Sakina, **maintiens le bouton UP (bouton du milieu à gauche)** → menu **Réglages** → **Langue**.
Arabe par défaut pour toute l'interface (police Noto Naskh Arabic de la montre, lecture de
droite à gauche) et les conseils ; français en option.

Captures prises dans le simulateur Connect IQ officiel (Fenix 8 Solar 51 mm, position
Chebli, données simulées). Chaque texte est mesuré à l'exécution et, s'il ne tient pas
dans le cercle de l'écran, passe en petite police puis est raccourci : rien ne déborde,
même avec une taille de texte agrandie dans les réglages de la montre.

![Aperçu des écrans (maquette)](docs/apercu.png)

![Conseils en arabe avec la police Amiri](docs/apercu-amiri.png)

![Page des données](docs/apercu-arabe.png)

*(maquettes aux proportions de l'écran 280×280 ; le rendu réel utilise les polices Garmin)*

## Les écrans

Les boutons HAUT et BAS (ou un balayage) changent de page. START ouvre les
conseils liés à la page affichée. RETOUR quitte l'application.

| Page | Contenu |
|---|---|
| **État du jour** | Score global sur 100 (Body Battery, sommeil, stress, FC de repos, activité), avec la nuit, la Body Battery, le stress, les pas et la prochaine prière |
| **Sommeil** | Score de la nuit, recharge Body Battery, FC nocturne (moyenne et minimum), stress nocturne, fenêtre de sommeil, **coucher idéal** calculé à partir d'Isha, de Fajr et de ton objectif de sommeil |
| **Coeur & stress** | FC actuelle, FC de repos comparée à ta moyenne sur 7 jours, Body Battery, stress, SpO2, respiration |
| **Activité** | Pas et objectif, minutes intensives de la semaine (comparées au prorata du jour), calories, étages, distance, temps de récupération |
| **Plus de données** | VO2max (course / vélo), dénivelé positif, minutes intensives du jour, pas moyens sur 7 jours, température, pression, altitude. **START** ouvre la liste **Toutes les données** |
| **Prières** | Les 5 prières et le Shourouq, le **milieu de la nuit** (fin du temps conseillé pour Isha) et le **début du dernier tiers** (qiyam) |
| **Conseils** | Les conseils du jour, triés selon tes données (en arabe, de droite à gauche) |

### Toutes les données
Depuis la page *Plus de données*, START ouvre une liste défilante (HAUT/BAS) de
**tout ce que la montre donne à une application** : une quarantaine de valeurs
(activité, profil, capteurs, historiques).

> Garmin réserve aux **cadrans de montre** la lecture des « complications »
> (score de sommeil Garmin, VFC, état d'entraînement...). Une application comme
> Sakina n'y a pas accès : le compilateur refuse cette permission.

Chaque conseil comporte deux écrans : le **constat santé** (avec tes chiffres),
puis la **Sunnah** et sa référence (Bukhari, Muslim, Abu Dawud, Tirmidhi, ou
hadith authentifié par al-Albani).

Un **aperçu (glance)** dans la liste des widgets affiche aussi la Body Battery (BB), le
stress et la prochaine prière.

### Comment les conseils sont choisis
Un conseil n'apparaît **que si une de tes mesures le justifie**, et il cite
cette mesure. Les conseils sont triés du plus urgent au moins urgent : plus
l'écart à la norme est grand, plus le conseil monte.

| Mesure | Seuil | Conseil (Sunnah) |
|---|---|---|
| Score de nuit ou recharge Body Battery | < 60 ou < +30 | se coucher tôt après Isha (heure conseillée) |
| Durée de nuit | 1 h de moins que l'objectif | la qaylula |
| Réveil du profil | après le lever du soleil | Fajr et la baraka du matin |
| Score de nuit | 60 à 74 | adab du coucher |
| Stress pendant le sommeil | ≥ 25 | Ayat al-Kursi avant de dormir |
| FC nocturne comparée à la FC de repos | + 8 bpm | dormir sur le côté droit, pas sur le ventre |
| FC nocturne, le soir | + 5 bpm | dîner léger |
| Body Battery | < 35 | tasbih de Fatima, réduire l'effort |
| Le matin, après une mauvaise nuit ou avec Body Battery < 50 | | le réveil et les ablutions |
| Stress (le plus haut entre maintenant et la nuit) | ≥ 50 (≥ 35 la nuit) | dhikr ; à 60 et plus, invocation contre le souci |
| FC actuelle avec stress élevé | + 15 bpm sur le repos | la prière qui repose |
| FC de repos comparée à ta moyenne de 7 jours | + 5 bpm | « Ton corps a un droit sur toi » |
| SpO2 | < 92 % | voir un médecin si ça persiste |
| Pas comparés au prorata de l'objectif | < 50 % | marcher ; moyenne sur 7 jours sous l'objectif : marcher vers la mosquée |
| Objectif de pas atteint | ≥ 100 % | la régularité |
| Minutes intensives du jour ou objectif atteint | ≥ 30 min | adab de la boisson |
| Le soir, mauvaise nuit ou Body Battery < 35 | | le witr avant de dormir |
| Nuit ≥ 75 et Body Battery ≥ 50 | | le dernier tiers de la nuit, avec son heure |
| État du jour | ≥ 80 | les deux bienfaits (santé et temps libre) |

Si aucune mesure n'est hors norme, un seul message s'affiche, celui des deux
bienfaits.

## Le sommeil : ce que la montre permet vraiment

Garmin **ne donne pas accès aux phases de sommeil** (profond, léger, paradoxal)
aux applications Connect IQ, ni à son **score de sommeil** (réservé aux cadrans).
Sakina **estime** donc la nuit à partir de ce qu'elle peut lire, sur la
fenêtre « heure de coucher → heure de réveil » de ton profil utilisateur
(Garmin Connect > Profil > Heures de sommeil) :

| Indicateur | Poids | Logique |
|---|---|---|
| Recharge Body Battery | 40 % | valeur au réveil moins le minimum de la nuit (+60 = 100 %) |
| Stress nocturne moyen | 25 % | ≤ 15 = 100 %, ≥ 50 = 0 % |
| FC nocturne comparée à la FC de repos | 15 % | écart ≤ 2 bpm = 100 %, ≥ 15 bpm = 0 % |
| Durée de la fenêtre comparée à l'objectif | 20 % | réglable de 5 à 10 h |

**Règle utile :** mets dans ton profil Garmin tes vraies heures de coucher et
de lever. Toute l'analyse de la nuit en dépend.

## Installation

### 1. Outils (une seule fois)
1. Installe **Visual Studio Code** et l'extension **Monkey C** (Garmin).
2. Installe le **SDK Connect IQ** avec le *SDK Manager* (developer.garmin.com/connect-iq/sdk),
   puis télécharge dans le SDK Manager l'appareil **fenix 8 Solar 51mm**.
3. Dans VS Code : `Ctrl+Shift+P` > **Monkey C: Generate a Developer Key**.

### 2. Tester dans le simulateur
Ouvre le dossier `sakina-garmin` dans VS Code, puis **Run > Start Debugging**
et choisis `fenix8solar51mm`. Dans le simulateur, le menu *Simulation* permet
d'injecter des données (FC, Body Battery, position...).

### 3. Installer sur ta montre
```bash
monkeyc -d fenix8solar51mm -f monkey.jungle -o bin/Sakina.prg -y /chemin/vers/developer_key.der
```
Branche la Fenix 8 en USB et copie `bin/Sakina.prg` dans le dossier
`GARMIN/APPS/` de la montre. Sur Mac, il faut un client MTP comme
*OpenMTP*. Débranche : Sakina apparaît dans la liste des applications.

> Si ta montre est une **Fenix 8 Pro** ou une **AMOLED 47 mm**, ajoute-la avec
> `Monkey C: Edit Products` dans VS Code. La mise en page s'adapte à toutes
> les tailles d'écran rondes.

### 4. Réglages
**Sur la montre** (le plus simple) : ouvre Sakina, puis **maintiens le
bouton UP** (milieu gauche, comme pour le menu de la montre). Le menu
**Réglages** s'ouvre : appuie sur START sur une ligne pour changer sa valeur,
puis BACK pour revenir. L'écran change tout de suite.

![Menu Réglages](docs/reglages.png)

> Une application copiée à la main (.prg) n'a **pas** de page de réglages
> dans Garmin Connect : cette page n'existe que pour les applications
> installées depuis le Connect IQ Store. C'est pour ça que les réglages sont
> dans la montre.

Réglages disponibles :
- **Langue** (interface et conseils) : arabe (par défaut) ou français.
- **Méthode de calcul** : Ligue Islamique Mondiale (par défaut), Umm al-Qura, UOIF, Maroc, Égypte, ISNA.
- **Asr** : majorité des savants (ombre = 1×) ou hanafite (2×).
- **Objectif de sommeil** : 5 à 10 h.
- **Position manuelle** : latitude et longitude (seulement via Garmin Connect si l'app vient du Store ; sinon la position GPS de la dernière activité est utilisée).

> **Police arabe.** Les titres, hadiths, références et libellés sont dessinés
> avec la police **Amiri** (naskh classique), intégrée à l'application sous
> forme d'images : ils s'affichent de la même façon sur toutes les montres.
> Le reste du texte arabe utilise la police Noto Naskh Arabic de la montre.

Sans position manuelle, Sakina prend la position de la dernière activité,
puis le GPS, puis la météo, et garde la dernière position connue.

## Sources religieuses

Tous les textes affichés sont des versets ou des hadiths **authentiques**, avec
leur référence : Bukhari, Muslim, et les hadiths authentifiés par al-Albani
(Abu Dawud, Tirmidhi, Sahih al-Jami'). L'application **ne prête aucune parole
aux savants**. Pour approfondir les adab du sommeil et de la santé :
- **Cheikh Ibn Uthaymin** : *Sharh Riyad as-Salihin*, livre des convenances du sommeil ;
- **Cheikh Ibn Baz** : ses fatawa (binbaz.org.sa) ;
- **Cheikh Ferkous** : ses fatawa et conseils (ferkous.com).

Les horaires de prière sont calculés par la montre (précision d'environ 1 à 2 min).
En cas de doute, suis le calendrier de ta mosquée.

## Police Amiri

Les images des textes arabes sont générées par `tools/arabic_art.py`
(Python 3 avec Pillow et libraqm) à partir de `source/AdviceText.mc`. Relance-le
après avoir modifié un texte arabe :
```bash
python3 tools/arabic_art.py        # écran 280 px (Fenix 8 51 mm)
python3 tools/arabic_art.py 260    # autre diamètre d'écran
```
Amiri est de Khaled Hosny, sous licence SIL Open Font License 1.1
(`tools/fonts/OFL.txt`).

## Avertissement
Sakina donne des **indications** tirées des capteurs. Ce n'est ni un avis
médical, ni une fatwa. Pour ta santé, consulte un médecin. Pour ta religion,
demande à un savant.

## Structure du code
```
source/
  SakinaApp.mc     point d'entrée (application + aperçu)
  HealthModel.mc   lecture des capteurs, analyse de la nuit, scores
  Prayer.mc        calcul astronomique des prières, milieu et dernier tiers de la nuit
  Advice.mc        moteur de conseils (choix selon tes données)
  AdviceText.mc    textes des conseils en arabe et en français, avec références
  MainView.mc      tableau de bord (7 pages) et navigation
  AdviceView.mc    lecture des conseils (santé puis Sunnah)
  AllDataView.mc   liste de toutes les données
  ArabicArt.mc     images Amiri des textes arabes (généré par tools/arabic_art.py)
  Glance.mc        aperçu dans la liste des widgets
  UI.mc            anneaux, lignes, retour à la ligne adapté à l'écran rond
  Loc.mc, Cfg.mc   position et réglages
resources/         textes, réglages, icône, images des textes arabes
tools/             générateur des images arabes et police Amiri
```
