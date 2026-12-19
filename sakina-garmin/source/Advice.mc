import Toybox.Lang;

// Moteur de conseils : santé + Sunnah.
// Chaque conseil = [catégorie, titre, constat/conseil santé, texte Sunnah, référence].
// Hadiths authentiques uniquement (Bukhari, Muslim, ou authentifiés par al-Albani).
// Pas de citation inventée attribuée aux savants : voir la carte "Sources".
module Advice {
    enum {
        CAT_SLEEP,
        CAT_STRESS,
        CAT_HEART,
        CAT_ACT,
        CAT_NIGHT,
        CAT_GEN
    }

    const CAT_NAMES = ["SOMMEIL", "STRESS", "COEUR", "ACTIVITÉ", "NUIT & PRIÈRE", "SANTÉ"];
    const CAT_COLORS = [0x55AAFF, 0xFFAA55, 0xFF5555, 0x55FF55, 0xAA55FF, 0xFFAA00];

    function item(cat, title, health, sunnah, ref) as Array {
        return [cat, title, health, sunnah, ref];
    }

    // first : null = ordre par défaut, sinon tableau de catégories à mettre en tête.
    function build(m as HealthModel, pt, first) as Array {
        var list = [];
        var now = Prayer.nowHours();
        var morning = (pt != null) ? (now >= pt[0] && now < pt[2]) : (now >= 5 && now < 12);
        var evening = (pt != null) ? (now >= pt[4] || now < pt[0]) : (now >= 19 || now < 5);

        var poorSleep = (m.sleepScore != null && m.sleepScore < 60) || (m.bbGain != null && m.bbGain < 30);
        var lowEnergy = (m.bbNow != null && m.bbNow < 35);
        var highStress = (m.stressNow != null && m.stressNow >= 50) || (m.stressNight != null && m.stressNight >= 35);
        var hrHigh = (m.restHr != null && m.restHrAvg != null && m.restHr >= m.restHrAvg + 5);
        var act = m.activityRatio();
        var lowAct = (act != null && act < 0.5);
        var bed = m.idealBedtime(pt);

        // ----------------------------------------------------------- SOMMEIL
        if (poorSleep) {
            var h = "Récupération nocturne faible";
            if (m.bbGain != null) { h += " (Body Battery +" + m.bbGain + ")"; }
            h += ". " + ((bed != null) ? "Vise un coucher vers " + Prayer.fmt(bed) + ", peu après Isha." : "Couche-toi plus tôt, à heure fixe.");
            list.add(item(CAT_SLEEP, "Se coucher tôt", h,
                "Le Prophète (saws) détestait dormir avant Isha et discuter après.",
                "Bukhari 568, Muslim 647"));
            list.add(item(CAT_SLEEP, "La sieste (qaylula)",
                "Nuit courte : une sieste de 10 à 20 min en début d'après-midi restaure la vigilance sans gêner la nuit.",
                "\"Faites la sieste, car les diables ne la font pas.\"",
                "Sahih al-Jami' 4431 (al-Albani)"));
        }

        if (pt != null && m.wakeSec != null) {
            var wakeH = m.wakeSec / 3600.0;
            if (wakeH > pt[1] - 0.25) {
                list.add(item(CAT_SLEEP, "Réveil après Fajr",
                    "Ton réveil du profil (" + Prayer.fmt(wakeH) + ") est trop tard : Fajr " + Prayer.fmt(pt[0]) + ", lever du soleil " + Prayer.fmt(pt[1]) + ". Avance ton coucher.",
                    "\"Ô Allah, bénis ma communauté dans ses matinées.\"",
                    "Abu Dawud 2606, Tirmidhi 1212 (sahih)"));
            }
        }

        list.add(item(CAT_SLEEP, "Les adab du coucher",
            "Rituel régulier, chambre sombre et fraîche, pas d'écran 30 min avant : le sommeil vient plus vite.",
            "Fais tes ablutions, allonge-toi sur le côté droit et dis : \"Allahumma aslamtu nafsi ilayk...\"",
            "Bukhari 247, Muslim 2710"));

        list.add(item(CAT_SLEEP, "Protection de la nuit",
            "Calmer l'esprit avant de dormir réduit les réveils nocturnes.",
            "Ayat al-Kursi au coucher : un gardien d'Allah reste avec toi jusqu'au matin. Puis souffle dans tes mains avec al-Ikhlas, al-Falaq et an-Nas.",
            "Bukhari 2311, Bukhari 5017"));

        list.add(item(CAT_SLEEP, "Pas sur le ventre",
            "Dormir sur le ventre tord la nuque et gêne la respiration.",
            "Voyant un homme allongé sur le ventre, le Prophète (saws) dit : \"C'est une position qu'Allah n'aime pas.\"",
            "Abu Dawud 5040 (sahih, al-Albani)"));

        // ----------------------------------------------------------- ÉNERGIE
        if (lowEnergy) {
            list.add(item(CAT_GEN, "Énergie basse",
                "Body Battery à " + m.bbNow + ". Allège l'effort aujourd'hui, hydrate-toi et privilégie une nuit complète.",
                "Au coucher : 33 SubhanAllah, 33 Alhamdulillah, 34 Allahu Akbar. \"C'est meilleur pour vous qu'un serviteur.\"",
                "Bukhari 3705, Muslim 2727"));
        }
        if (morning) {
            list.add(item(CAT_GEN, "Bien commencer la journée",
                "Lumière du jour et mouvement dès le matin calent ton horloge biologique.",
                "Au réveil : évoque Allah, fais tes ablutions et prie. Les trois noeuds de Shaytan se défont et tu deviens énergique.",
                "Bukhari 1142, Muslim 776"));
        }

        // ----------------------------------------------------------- STRESS
        if (highStress) {
            var sv = (m.stressNow != null) ? m.stressNow : m.stressNight;
            list.add(item(CAT_STRESS, "Apaiser le coeur",
                "Stress élevé (" + sv + "). Respire lentement 2 min : inspire 4 s, expire 6 s.",
                "\"N'est-ce point par l'évocation d'Allah que se tranquillisent les coeurs ?\"",
                "Coran 13:28"));
            list.add(item(CAT_STRESS, "Invocation contre le souci",
                "Nommer son inquiétude et la confier aide à lâcher prise.",
                "\"Allahumma inni a'udhu bika minal-hammi wal-hazan, wal-'ajzi wal-kasal...\"",
                "Bukhari 6369"));
            list.add(item(CAT_STRESS, "La prière repose",
                "Une pause de quelques minutes fait redescendre la fréquence cardiaque.",
                "\"Ô Bilal, fais l'appel à la prière : repose-nous par elle.\"",
                "Abu Dawud 4985 (sahih, al-Albani)"));
        }

        // ----------------------------------------------------------- COEUR
        if (hrHigh) {
            list.add(item(CAT_HEART, "FC de repos élevée",
                "FC repos " + m.restHr + " contre " + m.restHrAvg + " en moyenne : fatigue, stress ou début de maladie. Allège l'entraînement.",
                "\"Ton corps a un droit sur toi.\"",
                "Bukhari 1975"));
        }
        if (m.spo2 != null && m.spo2 < 92) {
            list.add(item(CAT_HEART, "SpO2 basse",
                "SpO2 à " + m.spo2 + " %. Vérifie au repos ; si ça persiste ou avec essoufflement, consulte un médecin.",
                "\"Allah n'a pas fait descendre de maladie sans faire descendre son remède.\"",
                "Bukhari 5678"));
        }

        // ----------------------------------------------------------- ACTIVITÉ
        if (lowAct) {
            var s = (m.steps != null) ? m.steps + " pas" : "Peu d'activité";
            if (m.stepGoal != null) { s += " sur " + m.stepGoal; }
            list.add(item(CAT_ACT, "Bouger davantage",
                s + ". Une marche de 20 min après Asr ou Maghrib suffit à relancer la journée.",
                "\"Le croyant fort est meilleur et plus aimé d'Allah que le croyant faible, et dans chacun il y a du bien.\"",
                "Muslim 2664"));
            list.add(item(CAT_ACT, "Marcher vers la mosquée",
                "Aller à pied à la prière ajoute des pas sans effort supplémentaire.",
                "Chaque pas vers la mosquée efface un péché et élève d'un degré.",
                "Muslim 666"));
        } else if (act != null) {
            list.add(item(CAT_ACT, "Régularité",
                "Bonne activité, continue ainsi. La constance compte plus que l'intensité.",
                "\"Les actes les plus aimés d'Allah sont les plus réguliers, même s'ils sont peu nombreux.\"",
                "Bukhari 6464, Muslim 783"));
        }

        // ----------------------------------------------------------- NUIT
        var nt = Prayer.night(pt);
        if (nt != null) {
            if (poorSleep || lowEnergy) {
                list.add(item(CAT_NIGHT, "Le witr avant de dormir",
                    "Récupération faible : prie le witr avant de te coucher plutôt que de veiller.",
                    "Abu Hurayra : mon ami (saws) m'a recommandé de prier le witr avant de dormir.",
                    "Bukhari 1178, Muslim 721"));
            } else {
                list.add(item(CAT_NIGHT, "Le dernier tiers",
                    "Bonne récupération. Dernier tiers de la nuit dès " + Prayer.fmt(nt[1]) + " : moment idéal pour quelques rak'at.",
                    "Allah descend au ciel le plus proche au dernier tiers de la nuit : \"Qui M'invoque, que Je lui réponde ?\"",
                    "Bukhari 1145, Muslim 758"));
            }
        }

        // ----------------------------------------------------------- GÉNÉRAL
        if (evening) {
            list.add(item(CAT_GEN, "Dîner léger",
                "Dîner 2 à 3 h avant le coucher, sans excès : digestion et sommeil s'améliorent.",
                "\"Un tiers pour la nourriture, un tiers pour la boisson, un tiers pour la respiration.\"",
                "Tirmidhi 2380 (sahih)"));
        }
        list.add(item(CAT_GEN, "Bien boire",
            "Bois régulièrement de l'eau dans la journée, surtout après l'effort.",
            "Le Prophète (saws) buvait en trois fois, en respirant hors du récipient.",
            "Muslim 2028"));
        list.add(item(CAT_GEN, "Deux bienfaits",
            "Ta santé est un capital : protège-la avant d'en avoir besoin.",
            "\"Deux bienfaits dont beaucoup de gens sont lésés : la santé et le temps libre.\"",
            "Bukhari 6412"));

        list.add(item(CAT_GEN, "Sources",
            "Indications estimées à partir des capteurs : ce n'est pas un avis médical.",
            "Hadiths de Bukhari, Muslim et authentifiés par al-Albani. À approfondir avec Ibn Baz, Ibn Uthaymin (Sharh Riyad as-Salihin) et Cheikh Ferkous.",
            "Demande conseil à un savant"));

        return (first != null) ? prioritize(list, first) : list;
    }

    // Met les catégories demandées en tête, en conservant l'ordre interne.
    function prioritize(list as Array, cats as Array) as Array {
        var head = [];
        var rest = [];
        for (var i = 0; i < list.size(); i++) {
            if (cats.indexOf(list[i][0]) >= 0) {
                head.add(list[i]);
            } else {
                rest.add(list[i]);
            }
        }
        return head.addAll(rest);
    }
}
