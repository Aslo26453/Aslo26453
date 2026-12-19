# Sakina — santé, sommeil et Sunnah sur Garmin Fenix 8

Application Connect IQ (langage Monkey C) pour **Fenix 8 Solar 51 mm**.
Elle lit les données santé de la montre, les résume dans un tableau de bord
et donne des conseils pratiques accompagnés d'un hadith authentique ou d'un
verset, avec sa référence. **Les conseils sont en arabe** par défaut
(le français reste disponible dans les réglages).

![Aperçu des écrans](docs/apercu.png)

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
| **Plus de données** | VO2max (course / vélo), VFC (HRV) si la montre la publie, minutes intensives du jour, pas moyens sur 7 jours, température, pression, altitude. **START** ouvre la liste **Toutes les données** |
| **Prières** | Les 5 prières et le Shourouq, le **milieu de la nuit** (fin du temps conseillé pour Isha) et le **début du dernier tiers** (qiyam) |
| **Conseils** | Les conseils du jour, triés selon tes données (en arabe, de droite à gauche) |

### Toutes les données
Depuis la page *Plus de données*, START ouvre une liste défilante (HAUT/BAS) de
**tout ce que la montre donne à une application** : une quarantaine de valeurs
lues directement (activité, profil, capteurs, historiques), puis **chaque
valeur publiée par la montre** sous forme de « complication », marquée `»`.
Selon le firmware, on y trouve par exemple le score de sommeil Garmin, la VFC,
l'état d'entraînement, l'acclimatation, les calories actives, etc. Sakina ne
choisit pas : elle affiche tout ce que la montre publie.

Chaque conseil comporte deux écrans : le **constat santé** (avec tes chiffres),
puis la **Sunnah** et sa référence (Bukhari, Muslim, Abu Dawud, Tirmidhi, ou
hadith authentifié par al-Albani).

Un **aperçu (glance)** dans la liste des widgets affiche aussi l'énergie, le
stress et la prochaine prière.

### Comment les conseils sont choisis
- Nuit faible (score < 60 ou recharge < 30) : se coucher tôt après Isha, la qaylula (sieste), le witr avant de dormir.
- Réveil du profil après le lever du soleil : rappel de Fajr et de la baraka du matin.
- Body Battery basse : le tasbih de Fatima (33/33/34) au coucher, réduire l'effort.
- Stress élevé : dhikr (Coran 13:28), invocation contre le souci, la prière qui repose.
- FC de repos supérieure de 5 bpm à ta moyenne : « Ton corps a un droit sur toi ».
- Activité faible : le croyant fort, marcher vers la mosquée. Activité bonne : la régularité.
- Bonne récupération : le dernier tiers de la nuit, avec son heure.
- Toujours présents : adab du coucher (ablutions, côté droit), Ayat al-Kursi et al-Mu'awwidhat, ne pas dormir sur le ventre, boire, la santé comme bienfait.

## Le sommeil : ce que la montre permet vraiment

Garmin **ne donne pas accès aux phases de sommeil** (profond, léger, paradoxal)
aux applications Connect IQ. Le **score de sommeil Garmin** n'est lisible que si
le firmware le publie en complication : dans ce cas, Sakina l'utilise tel quel
(la page Sommeil affiche « score Garmin »). Sinon, Sakina **estime** la nuit à partir de ce qu'elle peut lire, sur la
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
Sur le téléphone : Garmin Connect > Appareil > Applications Connect IQ >
Sakina > Réglages.
- **Langue des conseils** : arabe (par défaut) ou français.
- **Méthode de calcul** : Ligue Islamique Mondiale (par défaut), Umm al-Qura, UOIF, Maroc, Égypte, ISNA.
- **Asr** : majorité des savants (ombre = 1×) ou hanafite (2×).
- **Objectif de sommeil** : 5 à 10 h.
- **Position manuelle** : latitude et longitude, si tu ne veux pas utiliser le GPS.

> **Police arabe.** Les titres, hadiths, références et libellés sont dessinés
> avec la police **Amiri** (naskh classique), intégrée à l'application sous
> forme d'images : ils s'affichent de la même façon sur toutes les montres.
> Seul le conseil santé, qui contient tes valeurs du jour, utilise la police
> de la montre. Si des carrés y apparaissent, mets la montre en arabe ou
> choisis le français dans les réglages de Sakina.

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
  AllDataView.mc   liste de toutes les données, complications comprises
  ArabicArt.mc     images Amiri des textes arabes (généré par tools/arabic_art.py)
  Glance.mc        aperçu dans la liste des widgets
  UI.mc            anneaux, lignes, retour à la ligne adapté à l'écran rond
  Loc.mc, Cfg.mc   position et réglages
resources/         textes, réglages, icône, images des textes arabes
tools/             générateur des images arabes et police Amiri
```
