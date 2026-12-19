import Toybox.Lang;
import Toybox.WatchUi;

// Généré par tools/arabic_art.py : ne pas modifier à la main.
// Textes arabes fixes rendus en images avec la police Amiri (licence OFL).
module ArabicArt {
    function cat(i as Number) {
        return [Rez.Drawables.AR_CAT0, Rez.Drawables.AR_CAT1, Rez.Drawables.AR_CAT2, Rez.Drawables.AR_CAT3, Rez.Drawables.AR_CAT4, Rez.Drawables.AR_CAT5][i];
    }

    // [titre, titre de liste, texte de la Sunnah, référence] pour un conseil.
    function ids(key as Symbol) {
        if (key == :adab) { return [Rez.Drawables.AR_ADAB_T, Rez.Drawables.AR_ADAB_L, Rez.Drawables.AR_ADAB_S, Rez.Drawables.AR_ADAB_R]; }
        if (key == :blessing) { return [Rez.Drawables.AR_BLESSING_T, Rez.Drawables.AR_BLESSING_L, Rez.Drawables.AR_BLESSING_S, Rez.Drawables.AR_BLESSING_R]; }
        if (key == :calm) { return [Rez.Drawables.AR_CALM_T, Rez.Drawables.AR_CALM_L, Rez.Drawables.AR_CALM_S, Rez.Drawables.AR_CALM_R]; }
        if (key == :dinner) { return [Rez.Drawables.AR_DINNER_T, Rez.Drawables.AR_DINNER_L, Rez.Drawables.AR_DINNER_S, Rez.Drawables.AR_DINNER_R]; }
        if (key == :drink) { return [Rez.Drawables.AR_DRINK_T, Rez.Drawables.AR_DRINK_L, Rez.Drawables.AR_DRINK_S, Rez.Drawables.AR_DRINK_R]; }
        if (key == :early) { return [Rez.Drawables.AR_EARLY_T, Rez.Drawables.AR_EARLY_L, Rez.Drawables.AR_EARLY_S, Rez.Drawables.AR_EARLY_R]; }
        if (key == :hamm) { return [Rez.Drawables.AR_HAMM_T, Rez.Drawables.AR_HAMM_L, Rez.Drawables.AR_HAMM_S, Rez.Drawables.AR_HAMM_R]; }
        if (key == :hrHigh) { return [Rez.Drawables.AR_HRHIGH_T, Rez.Drawables.AR_HRHIGH_L, Rez.Drawables.AR_HRHIGH_S, Rez.Drawables.AR_HRHIGH_R]; }
        if (key == :kursi) { return [Rez.Drawables.AR_KURSI_T, Rez.Drawables.AR_KURSI_L, Rez.Drawables.AR_KURSI_S, Rez.Drawables.AR_KURSI_R]; }
        if (key == :lastThird) { return [Rez.Drawables.AR_LASTTHIRD_T, Rez.Drawables.AR_LASTTHIRD_L, Rez.Drawables.AR_LASTTHIRD_S, Rez.Drawables.AR_LASTTHIRD_R]; }
        if (key == :lowAct) { return [Rez.Drawables.AR_LOWACT_T, Rez.Drawables.AR_LOWACT_L, Rez.Drawables.AR_LOWACT_S, Rez.Drawables.AR_LOWACT_R]; }
        if (key == :lowEnergy) { return [Rez.Drawables.AR_LOWENERGY_T, Rez.Drawables.AR_LOWENERGY_L, Rez.Drawables.AR_LOWENERGY_S, Rez.Drawables.AR_LOWENERGY_R]; }
        if (key == :morning) { return [Rez.Drawables.AR_MORNING_T, Rez.Drawables.AR_MORNING_L, Rez.Drawables.AR_MORNING_S, Rez.Drawables.AR_MORNING_R]; }
        if (key == :mosque) { return [Rez.Drawables.AR_MOSQUE_T, Rez.Drawables.AR_MOSQUE_L, Rez.Drawables.AR_MOSQUE_S, Rez.Drawables.AR_MOSQUE_R]; }
        if (key == :qaylula) { return [Rez.Drawables.AR_QAYLULA_T, Rez.Drawables.AR_QAYLULA_L, Rez.Drawables.AR_QAYLULA_S, Rez.Drawables.AR_QAYLULA_R]; }
        if (key == :regular) { return [Rez.Drawables.AR_REGULAR_T, Rez.Drawables.AR_REGULAR_L, Rez.Drawables.AR_REGULAR_S, Rez.Drawables.AR_REGULAR_R]; }
        if (key == :salat) { return [Rez.Drawables.AR_SALAT_T, Rez.Drawables.AR_SALAT_L, Rez.Drawables.AR_SALAT_S, Rez.Drawables.AR_SALAT_R]; }
        if (key == :sources) { return [Rez.Drawables.AR_SOURCES_T, Rez.Drawables.AR_SOURCES_L, Rez.Drawables.AR_SOURCES_S, Rez.Drawables.AR_SOURCES_R]; }
        if (key == :spo2) { return [Rez.Drawables.AR_SPO2_T, Rez.Drawables.AR_SPO2_L, Rez.Drawables.AR_SPO2_S, Rez.Drawables.AR_SPO2_R]; }
        if (key == :stomach) { return [Rez.Drawables.AR_STOMACH_T, Rez.Drawables.AR_STOMACH_L, Rez.Drawables.AR_STOMACH_S, Rez.Drawables.AR_STOMACH_R]; }
        if (key == :wakeLate) { return [Rez.Drawables.AR_WAKELATE_T, Rez.Drawables.AR_WAKELATE_L, Rez.Drawables.AR_WAKELATE_S, Rez.Drawables.AR_WAKELATE_R]; }
        if (key == :witr) { return [Rez.Drawables.AR_WITR_T, Rez.Drawables.AR_WITR_L, Rez.Drawables.AR_WITR_S, Rez.Drawables.AR_WITR_R]; }
        return null;
    }

    function label(key as Symbol) {
        if (key == :advice) { return Rez.Drawables.AR_LBL_ADVICE; }
        if (key == :sunnah) { return Rez.Drawables.AR_LBL_SUNNAH; }
        if (key == :next) { return Rez.Drawables.AR_LBL_NEXT; }
        return null;
    }

    // Charge une image ; null si elle manque, pour revenir aux polices de la montre.
    function load(id) {
        if (id == null) { return null; }
        try {
            return WatchUi.loadResource(id);
        } catch (e) {
            return null;
        }
    }
}
