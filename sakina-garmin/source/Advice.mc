import Toybox.Lang;

// Moteur de conseils : choisit les conseils selon les données, puis les traduit
// (arabe par défaut, français en option dans les réglages).
// Chaque conseil renvoyé = [catégorie, titre, conseil santé, texte Sunnah, référence, clé].
module Advice {
    enum {
        CAT_SLEEP,
        CAT_STRESS,
        CAT_HEART,
        CAT_ACT,
        CAT_NIGHT,
        CAT_GEN
    }

    const CAT_COLORS = [0x55AAFF, 0xFFAA55, 0xFF5555, 0x55FF55, 0xAA55FF, 0xFFAA00];
    const CAT_FR = ["SOMMEIL", "STRESS", "COEUR", "ACTIVITÉ", "NUIT & PRIÈRE", "SANTÉ"];
    const CAT_AR = ["النوم", "التوتر", "القلب", "النشاط", "الليل والصلاة", "الصحة"];

    function isArabic() as Boolean {
        return Cfg.get("adviceLang", 0) != 1;
    }

    function catName(cat) as String {
        return isArabic() ? CAT_AR[cat] : CAT_FR[cat];
    }

    // Libellés de l'écran de lecture.
    function label(key as Symbol) as String {
        var ar = isArabic();
        if (key == :advice) { return ar ? "نصيحة" : "CONSEIL"; }
        if (key == :sunnah) { return ar ? "من السنة" : "SUNNAH"; }
        if (key == :next) { return ar ? "التالي: من السنة" : "suite : la Sunnah"; }
        return "";
    }

    function str(v) as String {
        return (v == null) ? "--" : v.toString();
    }

    // Remplace {0}, {1}... par les valeurs.
    function fill(s as String, args) as String {
        if (args == null) {
            return s;
        }
        for (var i = 0; i < args.size(); i++) {
            var tag = "{" + i + "}";
            var idx = s.find(tag);
            while (idx != null) {
                s = s.substring(0, idx) + str(args[i]) + s.substring(idx + tag.length(), s.length());
                idx = s.find(tag);
            }
        }
        return s;
    }

    // first : null = ordre par défaut, sinon tableau de catégories à mettre en tête.
    function build(m as HealthModel, pt, first) as Array {
        var list = [];  // [catégorie, clé, valeurs]
        var now = Prayer.nowHours();
        var morning = (pt != null) ? (now >= pt[0] && now < pt[2]) : (now >= 5 && now < 12);
        var evening = (pt != null) ? (now >= pt[4] || now < pt[0]) : (now >= 19 || now < 5);

        var sleep = m.sleepScore;
        var rq = m.rechargeQuality();
        var poorSleep = (sleep != null && sleep < 60) || (rq != null && rq < 0.5);
        var lowEnergy = (m.bbNow != null && m.bbNow < 35);
        // Stress retenu : la plus haute des deux mesures disponibles (maintenant, nuit).
        var stress = m.stressNow;
        if (m.stressNight != null && (stress == null || m.stressNight > stress)) { stress = m.stressNight; }
        var highStress = (m.stressNow != null && m.stressNow >= 50) || (m.stressNight != null && m.stressNight >= 35);
        var hrHigh = (m.restHr != null && m.restHrAvg != null && m.restHr >= m.restHrAvg + 5);
        var nightHrGap = (m.hrNight != null && m.restHr != null) ? m.hrNight - m.restHr : null;
        var act = m.activityRatio();
        var lowAct = (act != null && act < 0.5);
        var bed = m.idealBedtime(pt);
        var goalMin = Cfg.get("sleepGoal", 8).toFloat() * 60.0;
        // Minutes manquantes : seulement une fois la nuit terminée.
        var shortMin = (!m.nightOngoing && m.nightMin > 0) ? goalMin - m.nightMin : null;
        var wakeLate = (pt != null && m.wakeSec / 3600.0 > pt[1] - 0.25);

        // Chaque conseil n'apparaît que si une mesure le justifie.
        // Le dernier nombre est la priorité : plus l'écart est grand, plus le conseil monte.

        // Sommeil
        if (poorSleep) {
            add(list, CAT_SLEEP, :early, [sleep, m.bbGain, (bed != null) ? Prayer.fmt(bed) : null],
                (sleep != null) ? 120 - sleep : 70);
        }
        if (shortMin != null && shortMin >= 60) {
            add(list, CAT_SLEEP, :qaylula, [Prayer.fmtDur(m.nightMin / 60.0), Cfg.get("sleepGoal", 8)],
                50 + shortMin / 10);
        }
        if (wakeLate) {
            add(list, CAT_SLEEP, :wakeLate, [Prayer.fmt(m.wakeSec / 3600.0), Prayer.fmt(pt[0]), Prayer.fmt(pt[1])], 70);
        }
        if (sleep != null && sleep >= 60 && sleep < 75) {
            add(list, CAT_SLEEP, :adab, [sleep, m.stressNight], 40 + (75 - sleep));
        }
        if (m.stressNight != null && m.stressNight >= 25) {
            add(list, CAT_SLEEP, :kursi, [m.stressNight], 30 + m.stressNight);
        }
        if (nightHrGap != null && nightHrGap >= 8) {
            add(list, CAT_SLEEP, :stomach, [m.hrNight, m.restHr], 40 + nightHrGap);
        }

        // Énergie
        if (lowEnergy) {
            add(list, CAT_GEN, :lowEnergy, [m.bbNow], 85 - m.bbNow);
        }
        if (morning && m.bbNow != null && (poorSleep || wakeLate || m.bbNow < 50)) {
            add(list, CAT_GEN, :morning, [m.bbNow], 45);
        }

        // Stress
        if (highStress) {
            add(list, CAT_STRESS, :calm, [stress], 20 + stress);
            if (stress >= 60) {
                add(list, CAT_STRESS, :hamm, [stress], stress);
            }
            if (m.hrNow != null && m.restHr != null && m.hrNow >= m.restHr + 15) {
                add(list, CAT_STRESS, :salat, [m.hrNow, m.restHr], 50);
            }
        }

        // Coeur
        if (hrHigh) {
            add(list, CAT_HEART, :hrHigh, [m.restHr, m.restHrAvg], 70 + (m.restHr - m.restHrAvg) * 2);
        }
        if (m.spo2 != null && m.spo2 < 92) {
            add(list, CAT_HEART, :spo2, [m.spo2], 100);
        }

        // Activité
        if (lowAct && m.steps != null && m.stepGoal != null) {
            add(list, CAT_ACT, :lowAct, [m.steps, m.stepGoal], 60 - (act * 40).toNumber());
            if (m.steps7 != null && m.stepGoal != null && m.steps7 < m.stepGoal) {
                add(list, CAT_ACT, :mosque, [m.steps7], 35);
            }
        } else if (act != null && act >= 1.0) {
            add(list, CAT_ACT, :regular, [m.steps, m.imWeek], 20);
        }
        if (m.imDay != null && m.steps != null && (m.imDay >= 30 || (act != null && act >= 1.0))) {
            add(list, CAT_GEN, :drink, [m.imDay, m.steps], 25);
        }

        // Nuit
        var nt = Prayer.night(pt);
        if (nt != null) {
            if ((poorSleep || lowEnergy) && evening && m.bbNow != null) {
                add(list, CAT_NIGHT, :witr, [m.bbNow], 55);
            } else if (!poorSleep && sleep != null && sleep >= 75 && m.bbNow != null && m.bbNow >= 50) {
                add(list, CAT_NIGHT, :lastThird, [Prayer.fmt(nt[1]), sleep], 30);
            }
        }
        if (evening && nightHrGap != null && nightHrGap >= 5) {
            add(list, CAT_GEN, :dinner, [m.hrNight, m.restHr], 35 + nightHrGap);
        }

        // Bonne journée, ou aucune mesure hors norme : un seul message.
        if ((m.dayScore != null && m.dayScore >= 80) || list.size() == 0) {
            add(list, CAT_GEN, :blessing, [m.dayScore], 10);
        }

        // Du plus urgent au moins urgent.
        list = sortByPriority(list);

        if (first != null) {
            list = prioritize(list, first);
        }

        // Traduction
        var tbl = isArabic() ? AdviceText.ar() : AdviceText.fr();
        var out = [];
        for (var i = 0; i < list.size(); i++) {
            var t = tbl[list[i][1]];
            if (t != null) {
                var a = list[i][2];
                out.add([list[i][0], fill(t[0], a), fill(t[1], a), fill(t[2], a), t[3], list[i][1]]);
            }
        }
        return out;
    }

    function add(list as Array, cat, key as Symbol, args, prio) as Void {
        list.add([cat, key, args, prio]);
    }

    // Tri par priorité décroissante (tri par insertion : la liste est courte).
    function sortByPriority(list as Array) as Array {
        for (var i = 1; i < list.size(); i++) {
            var cur = list[i];
            var j = i - 1;
            while (j >= 0 && list[j][3] < cur[3]) {
                list[j + 1] = list[j];
                j--;
            }
            list[j + 1] = cur;
        }
        return list;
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
