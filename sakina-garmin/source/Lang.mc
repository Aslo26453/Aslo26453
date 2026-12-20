import Toybox.Lang;

// Langue de l'interface : arabe par défaut (réglage « Langue » = adviceLang), français sinon.
// Les chaînes sont écrites en français dans le code et traduites ici.
module L {
    var _ar = null;
    var _d = null;

    function ar() as Boolean {
        if (_ar == null) {
            _ar = (Cfg.get("adviceLang", 0) != 1);
        }
        return _ar;
    }

    // À appeler quand les réglages changent.
    function reset() as Void {
        _ar = null;
        _d = null;
    }

    function t(s as String) as String {
        if (!ar()) {
            return s;
        }
        if (_d == null) {
            _d = table();
        }
        var v = _d[s];
        return (v != null) ? v : s;
    }

    function table() as Dictionary {
        return {
            "ÉTAT DU JOUR" => "حالة اليوم",
            "Nuit" => "النوم",
            "BB" => "طاقة",
            "Stress" => "التوتر",
            "Pas" => "خطوات",
            "START : conseils" => "START : النصائح",
            "SOMMEIL" => "النوم",
            "nuit en cours" => "الليلة جارية",
            "nuit estimée" => "تقدير الليلة",
            "Recharge BB" => "شحن البطارية",
            "FC nuit" => "نبض الليل",
            "Stress nuit" => "توتر الليل",
            "Fenêtre" => "فترة النوم",
            "Coucher idéal" => "النوم المثالي",
            "COEUR & STRESS" => "القلب والتوتر",
            "bpm maintenant" => "نبضة/د الآن",
            "moy" => "متوسط",
            "moy " => "متوسط ",
            "min " => "أدنى ",
            "FC repos" => "نبض الراحة",
            "Body Battery" => "بطارية الجسم",
            "Respiration" => "التنفس",
            "rpm" => "نفَس/د",
            "bpm" => "نبضة/د",
            "ACTIVITÉ" => "النشاط",
            "pas / " => "خطوة / ",
            "Intensité sem." => "الشدة/الأسبوع",
            "Calories" => "السعرات",
            "kcal" => "سعرة",
            "Étages" => "الطوابق",
            "Distance" => "المسافة",
            "km" => "كم",
            "Récupération" => "التعافي",
            "h" => "س",
            "min" => "د",
            "m" => "م",
            "PRIÈRES" => "الصلوات",
            "Milieu de la nuit" => "منتصف الليل",
            "Dernier tiers" => "الثلث الأخير",
            "dans " => "بعد ",
            "Position inconnue. Fais un relevé GPS (lance une activité en extérieur) ou saisis latitude/longitude dans les réglages Connect IQ." => "الموقع غير معروف. شغّل نشاطاً في الخارج لالتقاط GPS أو أدخل خط العرض والطول في إعدادات Connect IQ.",
            "AUTRES DONNÉES" => "بيانات أخرى",
            "Dénivelé +" => "الصعود",
            "Intensité jour" => "شدة اليوم",
            "Pas moy. 7 j" => "متوسط الخطوات ٧ أيام",
            "Température" => "الحرارة",
            "Pression" => "الضغط",
            "Altitude" => "الارتفاع",
            "valeurs" => "قيمة",
            "CONSEILS" => "النصائح",
            "START : lire" => "START : قراءة",
            "FC actuelle" => "النبض الآن",
            "FC repos moy. 7 j" => "متوسط نبض الراحة",
            "FC nuit moy." => "متوسط نبض الليل",
            "FC nuit min" => "أدنى نبض الليل",
            "BB min nuit" => "أدنى طاقة ليلاً",
            "BB au réveil" => "الطاقة عند الاستيقاظ",
            "Score sommeil" => "درجة النوم",
            "(estimé)" => "(تقديرية)",
            "(Garmin)" => "(Garmin)",
            "Fenêtre sommeil" => "فترة النوم",
            "Objectif pas" => "هدف الخطوات",
            "Étages montés" => "طوابق صعوداً",
            "Étages descendus" => "طوابق نزولاً",
            "Intensité semaine" => "شدة الأسبوع",
            "Objectif intensité" => "هدف الشدة",
            "Barre d'inactivité" => "شريط الخمول",
            "VO2max course" => "VO2max جري",
            "VO2max vélo" => "VO2max دراجة",
            "Poids" => "الوزن",
            "kg" => "كغ",
            "Taille" => "الطول",
            "cm" => "سم",
            "Âge" => "العمر",
            "ans" => "سنة",
            "État du jour" => "حالة اليوم",
            "TOUT" => "كل البيانات",
            "aucune" => "لا شيء",
            "Repos" => "راحة",
            "Bas" => "منخفض",
            "Moyen" => "متوسط",
            "Élevé" => "مرتفع",
            "Excellent" => "ممتاز",
            "Bon" => "جيد",
            "Faible" => "ضعيف"
        };
    }
}
