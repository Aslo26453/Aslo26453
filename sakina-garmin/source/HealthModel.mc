import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;

// Lit toutes les données santé disponibles sur la montre et calcule les scores.
//
// Note : Garmin n'expose PAS le score / les phases de sommeil aux applis Connect IQ.
// La nuit est donc estimée à partir de ce qui est lisible : recharge de la
// Body Battery, FC et stress nocturnes, sur la fenêtre de sommeil du profil.
class HealthModel {
    // Instantané
    var hrNow = null;
    var restHr = null;
    var restHrAvg = null;
    var bbNow = null;
    var stressNow = null;
    var spo2 = null;
    var resp = null;

    // Activité
    var steps = null;
    var stepGoal = null;
    var calories = null;
    var floors = null;
    var distKm = null;
    var imWeek = null;
    var imWeekGoal = null;
    var recoveryH = null;

    // Nuit
    var bedSec = 81000;   // 22:30 par défaut
    var wakeSec = 23400;  // 06:30 par défaut
    var nightStart = 0;
    var nightEnd = 0;
    var nightMin = 0;
    var nightOngoing = false;
    var bbNightMin = null;
    var bbWake = null;
    var bbGain = null;
    var hrNight = null;
    var hrNightMin = null;
    var stressNight = null;

    // Données supplémentaires
    var imDay = null;
    var floorsDown = null;
    var metersUp = null;
    var moveBar = null;
    var vo2Run = null;
    var vo2Bike = null;
    var weightKg = null;
    var heightCm = null;
    var age = null;
    var tempC = null;
    var pressureHpa = null;
    var elevM = null;
    var steps7 = null;      // moyenne de pas sur les 7 derniers jours

    // Valeurs publiées par la montre (complications) : tout ce que Garmin expose.
    var complications = [];  // [[libellé, valeur], ...]
    var garminSleep = null;  // score de sommeil Garmin s'il est publié
    var garminHrv = null;    // VFC (HRV) si publiée
    var sleepFromGarmin = false;

    // Scores 0-100
    var sleepScore = null;
    var dayScore = null;

    function initialize() {
    }

    function refresh() as Void {
        readActivity();
        readProfile();
        readSensors();
        readHistory();
        readComplications();
        readNight();
        computeScores();
    }

    // ---------------------------------------------------------------- lecture

    private function readActivity() as Void {
        var info = ActivityMonitor.getInfo();
        if (info == null) {
            return;
        }
        steps = info.steps;
        stepGoal = info.stepGoal;
        calories = info.calories;
        if (info.distance != null) {
            distKm = info.distance / 100000.0;
        }
        if (info has :floorsClimbed) {
            floors = info.floorsClimbed;
        }
        if (info has :activeMinutesWeek && info.activeMinutesWeek != null) {
            imWeek = info.activeMinutesWeek.total;
        }
        if (info has :activeMinutesWeekGoal) {
            imWeekGoal = info.activeMinutesWeekGoal;
        }
        if (info has :activeMinutesDay && info.activeMinutesDay != null) {
            imDay = info.activeMinutesDay.total;
        }
        if (info has :floorsDescended) {
            floorsDown = info.floorsDescended;
        }
        if (info has :metersClimbed && info.metersClimbed != null) {
            metersUp = info.metersClimbed.toNumber();
        }
        if (info has :moveBarLevel) {
            moveBar = info.moveBarLevel;
        }
        if (info has :timeToRecovery) {
            recoveryH = info.timeToRecovery;
        }
        if (info has :respirationRate) {
            resp = info.respirationRate;
        }
        if (info has :stressScore && info.stressScore != null && info.stressScore >= 0) {
            stressNow = info.stressScore;
        }

        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentHeartRate != null) {
            hrNow = ai.currentHeartRate;
        }
        if (hrNow == null && (ActivityMonitor has :getHeartRateHistory)) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            if (it != null) {
                var s = it.next();
                if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                    hrNow = s.heartRate;
                }
            }
        }
    }

    private function readProfile() as Void {
        var p = UserProfile.getProfile();
        if (p == null) {
            return;
        }
        if (p.restingHeartRate != null && p.restingHeartRate > 0) {
            restHr = p.restingHeartRate;
        }
        if (p has :averageRestingHeartRate && p.averageRestingHeartRate != null && p.averageRestingHeartRate > 0) {
            restHrAvg = p.averageRestingHeartRate;
        }
        if (p has :vo2maxRunning && p.vo2maxRunning != null && p.vo2maxRunning > 0) {
            vo2Run = p.vo2maxRunning;
        }
        if (p has :vo2maxCycling && p.vo2maxCycling != null && p.vo2maxCycling > 0) {
            vo2Bike = p.vo2maxCycling;
        }
        if (p.weight != null && p.weight > 0) {
            weightKg = p.weight / 1000.0;
        }
        if (p.height != null && p.height > 0) {
            heightCm = p.height;
        }
        if (p.birthYear != null && p.birthYear > 1900) {
            age = Gregorian.info(Time.now(), Time.FORMAT_SHORT).year - p.birthYear;
        }
        if (p.sleepTime != null) {
            bedSec = p.sleepTime.value();
        }
        if (p.wakeTime != null) {
            wakeSec = p.wakeTime.value();
        }
    }

    private function history(kind as Symbol, period) {
        if (!(Toybox has :SensorHistory)) {
            return null;
        }
        var opts = { :period => period, :order => SensorHistory.ORDER_OLDEST_FIRST };
        if (kind == :bb && (SensorHistory has :getBodyBatteryHistory)) {
            return SensorHistory.getBodyBatteryHistory(opts);
        }
        if (kind == :stress && (SensorHistory has :getStressHistory)) {
            return SensorHistory.getStressHistory(opts);
        }
        if (kind == :hr && (SensorHistory has :getHeartRateHistory)) {
            return SensorHistory.getHeartRateHistory(opts);
        }
        if (kind == :spo2 && (SensorHistory has :getOxygenSaturationHistory)) {
            return SensorHistory.getOxygenSaturationHistory(opts);
        }
        if (kind == :temp && (SensorHistory has :getTemperatureHistory)) {
            return SensorHistory.getTemperatureHistory(opts);
        }
        if (kind == :press && (SensorHistory has :getPressureHistory)) {
            return SensorHistory.getPressureHistory(opts);
        }
        if (kind == :elev && (SensorHistory has :getElevationHistory)) {
            return SensorHistory.getElevationHistory(opts);
        }
        return null;
    }

    // Dernière valeur valide des `maxAgeSec` dernières secondes.
    private function latest(kind as Symbol, maxAgeSec as Number) {
        var it = history(kind, new Time.Duration(maxAgeSec));
        if (it == null) {
            return null;
        }
        var last = null;
        var s = it.next();
        while (s != null) {
            if (s.data != null && s.data >= 0) {
                last = s.data;
            }
            s = it.next();
        }
        return last;
    }

    private function readSensors() as Void {
        var bb = latest(:bb, 3 * 3600);
        if (bb != null) {
            bbNow = bb.toNumber();
        }
        if (stressNow == null) {
            var st = latest(:stress, 2 * 3600);
            if (st != null) {
                stressNow = st.toNumber();
            }
        }
        var ox = latest(:spo2, 24 * 3600);
        if (ox != null && ox > 0) {
            spo2 = ox.toNumber();
        }
        var tp = latest(:temp, 3 * 3600);
        if (tp != null) {
            tempC = tp;
        }
        var pr = latest(:press, 3 * 3600);
        if (pr != null && pr > 0) {
            pressureHpa = (pr / 100.0 + 0.5).toNumber();   // Pa -> hPa
        }
        var el = latest(:elev, 3 * 3600);
        if (el != null) {
            elevM = el.toNumber();
        }
    }

    // Moyenne des pas sur les jours précédents (historique de la montre, 7 jours max).
    private function readHistory() as Void {
        if (!(ActivityMonitor has :getHistory)) {
            return;
        }
        var hist = ActivityMonitor.getHistory();
        if (hist == null || hist.size() == 0) {
            return;
        }
        var sum = 0;
        var n = 0;
        for (var i = 0; i < hist.size(); i++) {
            if (hist[i] != null && hist[i].steps != null) {
                sum += hist[i].steps;
                n += 1;
            }
        }
        steps7 = (n > 0) ? sum / n : null;
    }

    // Lit toutes les valeurs que la montre publie (API Complications, firmware récent).
    // Sert aussi à récupérer le vrai score de sommeil et la VFC quand Garmin les publie.
    private function readComplications() as Void {
        complications = [];
        garminSleep = null;
        garminHrv = null;
        if (!(Toybox has :Complications) || !(Complications has :getComplications)) {
            return;
        }
        try {
            var it = Complications.getComplications();
            var c = (it != null) ? it.next() : null;
            while (c != null) {
                var label = (c.longLabel != null) ? c.longLabel : c.shortLabel;
                var v = c.value;
                if (label != null && v != null) {
                    var vs = (v instanceof Float || v instanceof Double) ? v.format("%.1f") : v.toString();
                    if (c.unit != null) {
                        vs += " " + c.unit.toString();
                    }
                    complications.add([label, vs]);

                    var low = label.toLower();
                    var isNum = (v instanceof Number) || (v instanceof Float) || (v instanceof Double) || (v instanceof Long);
                    if (isNum && garminSleep == null && v >= 0 && v <= 100
                        && (low.find("sleep") != null || low.find("sommeil") != null || low.find("نوم") != null)) {
                        garminSleep = v.toNumber();
                    }
                    if (isNum && garminHrv == null
                        && (low.find("hrv") != null || low.find("vfc") != null)) {
                        garminHrv = v.toNumber();
                    }
                }
                c = it.next();
            }
        } catch (e) {
        }
    }

    // Fenêtre de nuit : coucher (profil) -> réveil (profil), ou -> maintenant si en cours.
    private function readNight() as Void {
        var now = Time.now().value();
        var today = Time.today().value();
        var start = (bedSec > wakeSec) ? today - 86400 + bedSec : today + bedSec;
        var end = today + wakeSec;
        nightOngoing = false;
        if (now < end) {
            end = now;
            nightOngoing = true;
        }
        if (start >= end) {
            start = end - 8 * 3600;
        }
        nightStart = start;
        nightEnd = end;
        nightMin = (end - start) / 60;

        var period = new Time.Duration(now - start + 600);
        var s = null;
        var t = 0;
        var v = 0;

        // Body Battery : minimum de la nuit puis valeur au réveil
        bbNightMin = null;
        bbWake = null;
        var it = history(:bb, period);
        if (it != null) {
            s = it.next();
            while (s != null) {
                if (s.data != null && s.when != null) {
                    t = s.when.value();
                    if (t >= start && t <= end) {
                        v = s.data.toNumber();
                        if (bbNightMin == null || v < bbNightMin) {
                            bbNightMin = v;
                        }
                        bbWake = v;
                    }
                }
                s = it.next();
            }
        }
        bbGain = (bbNightMin != null && bbWake != null) ? bbWake - bbNightMin : null;

        // FC nocturne : moyenne et minimum
        hrNight = null;
        hrNightMin = null;
        var sum = 0;
        var n = 0;
        it = history(:hr, period);
        if (it != null) {
            s = it.next();
            while (s != null) {
                if (s.data != null && s.data > 0 && s.data < 250 && s.when != null) {
                    t = s.when.value();
                    if (t >= start && t <= end) {
                        v = s.data.toNumber();
                        sum += v;
                        n += 1;
                        if (hrNightMin == null || v < hrNightMin) {
                            hrNightMin = v;
                        }
                    }
                }
                s = it.next();
            }
        }
        if (n > 0) {
            hrNight = (sum.toFloat() / n + 0.5).toNumber();
        }

        // Stress nocturne moyen
        stressNight = null;
        sum = 0;
        n = 0;
        it = history(:stress, period);
        if (it != null) {
            s = it.next();
            while (s != null) {
                if (s.data != null && s.data >= 0 && s.data <= 100 && s.when != null) {
                    t = s.when.value();
                    if (t >= start && t <= end) {
                        sum += s.data.toNumber();
                        n += 1;
                    }
                }
                s = it.next();
            }
        }
        if (n > 0) {
            stressNight = (sum.toFloat() / n + 0.5).toNumber();
        }
    }

    // ---------------------------------------------------------------- scores

    static function clamp(v, lo, hi) {
        if (v < lo) { return lo; }
        if (v > hi) { return hi; }
        return v;
    }

    private function computeScores() as Void {
        // --- Sommeil estimé
        var sum = 0.0;
        var w = 0.0;
        if (bbGain != null) {
            sum += 40 * clamp(bbGain / 60.0, 0.0, 1.0) * 100;
            w += 40;
        }
        if (stressNight != null) {
            sum += 25 * clamp((50 - stressNight) / 35.0, 0.0, 1.0) * 100;
            w += 25;
        }
        if (hrNight != null && restHr != null) {
            sum += 15 * clamp((15 - (hrNight - restHr)) / 13.0, 0.0, 1.0) * 100;
            w += 15;
        }
        sleepFromGarmin = false;
        if (garminSleep != null) {
            // Score officiel Garmin disponible : on l'utilise tel quel.
            sleepScore = garminSleep;
            sleepFromGarmin = true;
        } else if (w > 0) {
            var goal = Cfg.get("sleepGoal", 8).toFloat() * 60.0;
            var r = nightMin / goal;
            var d = (r >= 1.0) ? 100.0 : clamp((r - 0.5) / 0.5, 0.0, 1.0) * 100;
            sum += 20 * d;
            w += 20;
            sleepScore = (sum / w + 0.5).toNumber();
        } else {
            sleepScore = null;
        }

        // --- État du jour
        sum = 0.0;
        w = 0.0;
        if (bbNow != null) {
            sum += 35 * bbNow;
            w += 35;
        }
        if (sleepScore != null) {
            sum += 25 * sleepScore;
            w += 25;
        }
        if (stressNow != null) {
            sum += 15 * clamp(100 - (stressNow - 25) * 2, 0, 100);
            w += 15;
        }
        if (restHr != null && restHrAvg != null) {
            sum += 10 * clamp((7 - (restHr - restHrAvg)) / 7.0, 0.0, 1.0) * 100;
            w += 10;
        }
        var act = activityRatio();
        if (act != null) {
            sum += 15 * act * 100;
            w += 15;
        }
        dayScore = (w > 0) ? (sum / w + 0.5).toNumber() : null;
    }

    // 0..1 : moitié pas du jour, moitié minutes intensives de la semaine (au prorata du jour).
    function activityRatio() {
        var parts = 0;
        var total = 0.0;
        if (steps != null && stepGoal != null && stepGoal > 0) {
            total += clamp(steps.toFloat() / stepGoal, 0.0, 1.0);
            parts += 1;
        }
        var exp = imExpected();
        if (imWeek != null && exp != null && exp > 0) {
            total += clamp(imWeek / exp, 0.0, 1.0);
            parts += 1;
        }
        return (parts > 0) ? total / parts : null;
    }

    // Minutes intensives attendues à ce jour de la semaine (semaine du lundi).
    function imExpected() {
        var goal = (imWeekGoal != null && imWeekGoal > 0) ? imWeekGoal : 150;
        var dow = Gregorian.info(Time.now(), Time.FORMAT_SHORT).day_of_week; // 1 = dimanche
        var idx = (dow + 5) % 7 + 1;                                           // lundi = 1
        return goal * idx / 7.0;
    }

    static function verdict(score) as String {
        if (score == null) { return "--"; }
        if (score >= 80) { return "Excellent"; }
        if (score >= 65) { return "Bon"; }
        if (score >= 50) { return "Moyen"; }
        return "Faible";
    }

    // Coucher conseillé : assez tôt pour dormir l'objectif avant Fajr,
    // mais pas avant Isha + 30 min (on ne dort pas avant Isha).
    function idealBedtime(pt) {
        if (pt == null) { return null; }
        var goal = Cfg.get("sleepGoal", 8).toFloat();
        var byGoal = pt[0] + 24.0 - goal - 0.25;
        var minBed = pt[5] + 0.5;
        return (byGoal > minBed) ? byGoal : minBed;
    }
}
