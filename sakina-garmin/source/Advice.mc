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

        var poorSleep = (m.sleepScore != null && m.sleepScore < 60) || (m.bbGain != null && m.bbGain < 30);
        var lowEnergy = (m.bbNow != null && m.bbNow < 35);
        var highStress = (m.stressNow != null && m.stressNow >= 50) || (m.stressNight != null && m.stressNight >= 35);
        var hrHigh = (m.restHr != null && m.restHrAvg != null && m.restHr >= m.restHrAvg + 5);
        var act = m.activityRatio();
        var lowAct = (act != null && act < 0.5);
        var bed = m.idealBedtime(pt);

        // Sommeil
        if (poorSleep) {
            list.add([CAT_SLEEP, :early, [m.bbGain, (bed != null) ? Prayer.fmt(bed) : null]]);
            list.add([CAT_SLEEP, :qaylula, null]);
        }
        if (pt != null && m.wakeSec / 3600.0 > pt[1] - 0.25) {
            list.add([CAT_SLEEP, :wakeLate, [Prayer.fmt(m.wakeSec / 3600.0), Prayer.fmt(pt[0]), Prayer.fmt(pt[1])]]);
        }
        list.add([CAT_SLEEP, :adab, null]);
        list.add([CAT_SLEEP, :kursi, null]);
        list.add([CAT_SLEEP, :stomach, null]);

        // Énergie
        if (lowEnergy) {
            list.add([CAT_GEN, :lowEnergy, [m.bbNow]]);
        }
        if (morning) {
            list.add([CAT_GEN, :morning, null]);
        }

        // Stress
        if (highStress) {
            list.add([CAT_STRESS, :calm, [(m.stressNow != null) ? m.stressNow : m.stressNight]]);
            list.add([CAT_STRESS, :hamm, null]);
            list.add([CAT_STRESS, :salat, null]);
        }

        // Coeur
        if (hrHigh) {
            list.add([CAT_HEART, :hrHigh, [m.restHr, m.restHrAvg]]);
        }
        if (m.spo2 != null && m.spo2 < 92) {
            list.add([CAT_HEART, :spo2, [m.spo2]]);
        }

        // Activité
        if (lowAct) {
            list.add([CAT_ACT, :lowAct, [m.steps, m.stepGoal]]);
            list.add([CAT_ACT, :mosque, null]);
        } else if (act != null) {
            list.add([CAT_ACT, :regular, null]);
        }

        // Nuit
        var nt = Prayer.night(pt);
        if (nt != null) {
            if (poorSleep || lowEnergy) {
                list.add([CAT_NIGHT, :witr, null]);
            } else {
                list.add([CAT_NIGHT, :lastThird, [Prayer.fmt(nt[1])]]);
            }
        }

        // Général
        if (evening) {
            list.add([CAT_GEN, :dinner, null]);
        }
        list.add([CAT_GEN, :drink, null]);
        list.add([CAT_GEN, :blessing, null]);
        list.add([CAT_GEN, :sources, null]);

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
