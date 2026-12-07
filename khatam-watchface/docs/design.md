# Khatam — décisions de conception

## But
Un cadran pour fenix 8 AMOLED (454×454) centré sur les heures de prière, avec des emplacements
de données interchangeables, des alertes de prière et des azkar. Texte en anglais et en arabe, heure en 24 h.

## Ce qui a été décidé avec l'utilisateur
- Style retenu pour la version 1 : Khatam (étoile à huit branches, huit emplacements).
  Les styles Mihrab, Ufuq et Kufi sont maquettés et viendront ensuite.
- Compte à rebours toujours visible, dans une couleur différente de la couleur du thème.
- Nom de la prière en anglais et en arabe, y compris en mode toujours allumé.
- Pas d'iqama.
- Mode nuit rouge : date, heure, prochaine prière, temps restant.
- Alertes de prière et azkar dans un thème à part (bleu nuit pour la prière, vert pour les azkar).
- Pas d'application compagnon : pas de vibration.

## Approches écartées
- Polices système pour l'arabe : Garmin ne lie pas les lettres. Retenu : mots pré-dessinés
  (polices bitmap pour ce qui doit suivre la couleur du thème, images pour les azkar).
- Vibration : interdite aux cadrans et aux services d'arrière-plan.
- Heures de prière récupérées en ligne : calcul local retenu, sans téléphone.

## Limites connues
- Mémoire d'un cadran sur cette montre : 128 Ko.
- Toujours allumé : une mise à jour par minute, peu de pixels allumés.
- Alertes et azkar apparaissent au premier regard pendant leur fenêtre, pour la durée réglée.
- Réglages depuis le téléphone : seulement pour une installation via le store Connect IQ.
