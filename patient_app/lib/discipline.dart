import 'app_state.dart';

/// What the check-in is flavoured for, derived from the patient's clinician.
/// Stage 1 uses this to pick the theme chips and the "send to …" wording per
/// category, mirroring betweenpsych.com. (The body pain map comes in stage 2.)
enum CheckInKind { mind, body, nutrition, recovery, neuro, speech, school }

class DisciplineProfile {
  const DisciplineProfile(this.kind, this.themes, this.providerKey, this.field);

  final CheckInKind kind;
  final List<String> themes;

  /// Key for the person this check-in goes to (localised in strings), or null
  /// for a solo account with no clinician.
  final String? providerKey;

  /// The website's field key behind this check-in (therapy, physio,
  /// kinesiology, osteo, occupational, sports, fitness, nutrition, recovery,
  /// schools, neuropsych, speech). Picks the guided questions and the scale.
  final String field;

  bool get isBody => kind == CheckInKind.body;

  /// Physical rehab (physio, kinesiology, osteopathy, occupational therapy):
  /// the check-in score is PAIN (1 = mild, 10 = worst), not mood — same rule
  /// as painMode() on the website. A solo "Body" tracker counts as physio.
  bool get isPainScale =>
      const {'physio', 'kinesiology', 'osteo', 'occupational'}.contains(field);
}

/// Physical / "muscle" disciplines (vs. mental-health ones). Used to pick
/// field-appropriate emergency copy, mirroring the website.
bool isPhysicalKind(CheckInKind k) =>
    k == CheckInKind.body || k == CheckInKind.nutrition;

// The check-in topics per field, exactly the website's COMPOSER_TAGS, saved
// as shown (so a professional reads the same word the person tapped).
const _mindThemes = [
  'Sleep', 'Work', 'Conflict', 'Craving', 'Panic', 'Family', 'Win', 'Social',
  'Health', 'Money', 'Loneliness', 'Anger',
];
// Physio, kinesiology, osteopathy and personal training: physical.
const _bodyThemes = [
  'Soreness', 'Stiffness', 'Fatigue', 'Injury', 'Sleep', 'Mobility', 'Training load', 'Stress',
];
// Sports blends body and mind.
const _sportsThemes = [
  'Soreness', 'Fatigue', 'Injury', 'Sleep', 'Pressure', 'Confidence', 'Motivation', 'Stress',
];
// Occupational therapy is about daily function, not training load.
const _otThemes = [
  'Daily tasks', 'Self-care', 'Soreness', 'Stiffness', 'Fatigue', 'Sleep', 'Mobility', 'Stress',
];
const _nutritionThemes = [
  'Sleep', 'Meals', 'Digestion', 'Cravings', 'Hydration', 'Energy', 'Win', 'Social',
  'Health', 'Snacking', 'Stress', 'Habits',
];
const _recoveryThemes = [
  'Sleep', 'Cravings', 'Triggers', 'Meetings', 'Conflict', 'Relationships', 'Win', 'Social',
  'Health', 'Money', 'Loneliness', 'Anger',
];
// Neuropsychology: cognition and mood, no body.
const _neuroThemes = [
  'Focus', 'Memory', 'Mental fatigue', 'Word-finding', 'Overwhelm', 'Sleep', 'Mood', 'Headache',
];
// Speech therapy: home practice and real speaking moments, no body.
const _speechThemes = [
  'Home practice', 'Fluency', 'Clarity', 'Word-finding', 'Voice', 'Confidence', 'Frustration', 'Swallowing',
];
const _schoolThemes = [
  'Sleep', 'School', 'Homework', 'Tests', 'Friends', 'Home life', 'Worry', 'Win',
  'Health', 'Loneliness', 'Anger', 'Conflict',
];

/// The three guided questions of the "answer questions" mode for each field,
/// the website's COMPOSE_Q (French in plain, gender-neutral "vous" wording).
const Map<String, List<List<String>>> _questions = {
  'therapy': [
    ['What stood out since last time?', "Qu'est-ce qui a retenu votre attention depuis la dernière fois ?"],
    ['What was hard?', "Qu'est-ce qui a été difficile ?"],
    ['What helped or felt good?', "Qu'est-ce qui a aidé ou fait du bien ?"],
  ],
  'sports': [
    ['How did your head feel in training or competition?', "Comment vous sentiez-vous dans votre tête à l'entraînement ou en compétition ?"],
    ['What added pressure or threw you off?', "Qu'est-ce qui a ajouté de la pression ou vous a fait perdre vos repères ?"],
    ['What felt strong or in your control?', "Qu'est-ce qui vous a semblé solide ou sous contrôle ?"],
  ],
  'recovery': [
    ['How have the cravings or urges been since last time?', 'Comment ont été les envies ou les pulsions depuis la dernière fois ?'],
    ['What was a hard moment and how did you get through it?', "Quel a été un moment difficile, et comment l'avez-vous traversé ?"],
    ['What helped you stay on track?', "Qu'est-ce qui vous a permis de rester sur la bonne voie ?"],
  ],
  'schools': [
    ['How have things been at school since last time?', "Comment ça s'est passé à l'école depuis la dernière fois ?"],
    ['What felt stressful or hard?', "Qu'est-ce qui a été stressant ou difficile ?"],
    ['What went well or helped?', "Qu'est-ce qui a bien été ou vous a été utile ?"],
  ],
  'fitness': [
    ['How did your training go since last time?', 'Comment se sont passés vos entraînements depuis la dernière fois ?'],
    ['What felt tough or held you back?', "Qu'est-ce qui a été dur ou a freiné vos progrès ?"],
    ['What felt strong or went well?', "Qu'est-ce qui vous a semblé solide ou a bien été ?"],
  ],
  'physio': [
    ['How has the pain been since last time?', 'Comment va la douleur depuis la dernière fois ?'],
    ['What made it better or worse?', "Qu'est-ce qui l'a améliorée ou aggravée ?"],
    ['How did your exercises go?', 'Comment se sont passés vos exercices ?'],
  ],
  'kinesiology': [
    ['How has movement felt since last time?', 'Comment se sont passés vos mouvements depuis la dernière fois ?'],
    ['What made moving easier or harder?', "Qu'est-ce qui a rendu le mouvement plus facile ou plus difficile ?"],
    ['How did your exercises go?', 'Comment se sont passés vos exercices ?'],
  ],
  'osteo': [
    ['How has your body felt since last time?', "Comment s'est senti votre corps depuis la dernière fois ?"],
    ['What made things better or worse?', "Qu'est-ce qui a amélioré ou aggravé les choses ?"],
    ['How did things feel day to day?', "Comment ça s'est passé au quotidien ?"],
  ],
  'occupational': [
    ['How did your daily activities go since last time?', 'Comment se sont passées vos activités quotidiennes depuis la dernière fois ?'],
    ['What was tiring or hard to manage?', "Qu'est-ce qui a été fatigant ou difficile à gérer ?"],
    ['What helped you get things done?', "Qu'est-ce qui vous a permis d'accomplir vos tâches ?"],
  ],
  'neuropsych': [
    ['How were your focus and memory since last time?', 'Comment étaient votre concentration et votre mémoire depuis la dernière fois ?'],
    ['When did mental fatigue hit hardest?', 'Quand la fatigue mentale a-t-elle été la plus forte ?'],
    ['How has your mood been?', 'Comment a été votre humeur ?'],
  ],
  'speech': [
    ['How did your practice go since last time?', 'Comment se sont passés vos exercices depuis la dernière fois ?'],
    ['When was speaking hardest?', 'Quand la parole a-t-elle été le plus difficile ?'],
    ['What went well when you spoke?', "Qu'est-ce qui a bien marché quand vous avez parlé ?"],
  ],
  'nutrition': [
    ['How did eating go since last time?', "Comment s'est passée l'alimentation depuis la dernière fois ?"],
    ['What was hard around food or energy?', "Qu'est-ce qui a été difficile côté nourriture ou énergie ?"],
    ['What felt good or worked well?', "Qu'est-ce qui a fait du bien ou a bien fonctionné ?"],
  ],
};

/// Premium journaling packs for someone on their own, as on the website
/// (COMPOSE_PACKS): an alternative question set for one check-in.
const List<String> kJournalPacks = ['gratitude', 'stress', 'sleep', 'wins'];
const Map<String, List<List<String>>> _packs = {
  'gratitude': [
    ['What are you grateful for today?', "Qu'est-ce qui vous inspire de la gratitude aujourd'hui ?"],
    ['Who or what made today a little better?', 'Qui ou quoi a rendu la journée un peu meilleure ?'],
    ['What is one thing you want to remember?', 'Quelle est une chose dont vous voulez vous souvenir ?'],
  ],
  'stress': [
    ['What is weighing on you right now?', "Qu'est-ce qui vous pèse en ce moment ?"],
    ['Where do you feel it in your body?', 'Où le ressentez-vous dans votre corps ?'],
    ['What is one small thing that could ease it?', "Quelle petite chose pourrait l'alléger ?"],
  ],
  'sleep': [
    ['How did you sleep last night?', 'Comment avez-vous dormi la nuit dernière ?'],
    ['What was on your mind at bedtime?', "Qu'aviez-vous en tête au coucher ?"],
    ['What could make tonight calmer?', "Qu'est-ce qui rendrait cette nuit plus calme ?"],
  ],
  'wins': [
    ['What went well today, big or small?', "Qu'est-ce qui a bien été aujourd'hui, petit ou grand ?"],
    ['What did you do that you are proud of?', "Qu'avez-vous fait qui vous donne de la fierté ?"],
    ['What helped you get there?', "Qu'est-ce qui vous a permis d'y arriver ?"],
  ],
};

String journalPackLabel(String k, bool isFr) {
  const en = {'gratitude': 'Gratitude', 'stress': 'Stress', 'sleep': 'Sleep', 'wins': 'Wins'};
  const fr = {'gratitude': 'Gratitude', 'stress': 'Stress', 'sleep': 'Sommeil', 'wins': 'Réussites'};
  return (isFr ? fr : en)[k] ?? k;
}

List<String>? packQuestions(String? pack, bool isFr) =>
    _packs[pack]?.map((q) => isFr ? q[1] : q[0]).toList();

/// The guided questions for this check-in, localised. The home screen
/// stitches the answers into one check-in sent with inputMode:'questions'.
List<String> questionsFor(DisciplineProfile p, bool isFr) =>
    (_questions[p.field] ?? _questions['therapy']!)
        .map((q) => isFr ? q[1] : q[0])
        .toList();

/// What someone on their own chose to keep track of, as on the website's
/// "What do you want to keep track of?": mind, body, sport or eating. Set by
/// AppState (remembered on this device).
String soloTrack = 'mind';
const List<String> kSoloTracks = ['mind', 'body', 'sport', 'eating'];

String soloTrackLabel(String t, bool isFr) {
  const en = {'mind': 'Mind', 'body': 'Body', 'sport': 'Sport', 'eating': 'Eating'};
  const fr = {'mind': 'Esprit', 'body': 'Corps', 'sport': 'Sport', 'eating': 'Alimentation'};
  return (isFr ? fr : en)[t] ?? t;
}

DisciplineProfile _soloProfile(String track) {
  switch (track) {
    case 'body': // the website maps Body to physio: pain score + body map
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, null, 'physio');
    case 'sport':
      return const DisciplineProfile(CheckInKind.body, _sportsThemes, null, 'sports');
    case 'eating':
      return const DisciplineProfile(CheckInKind.nutrition, _nutritionThemes, null, 'nutrition');
    default:
      return const DisciplineProfile(CheckInKind.mind, _mindThemes, null, 'therapy');
  }
}

DisciplineProfile profileFor(Patient p) {
  final acct = p.clinicianAccountType; // therapist|coach|mentor|school|trainer|null
  final disc = p.clinicianDiscipline; // physio|kinesiology|osteo|occupational|neuropsych|speech|nutrition|sports|null

  // Solo / self-serve: no clinician behind them; follows what they track.
  if (acct == null || acct.isEmpty) return _soloProfile(soloTrack);

  switch (acct) {
    case 'coach':
      switch (disc) {
        case 'nutrition':
          return const DisciplineProfile(CheckInKind.nutrition, _nutritionThemes, 'nutritionist', 'nutrition');
        case 'neuropsych':
          return const DisciplineProfile(CheckInKind.neuro, _neuroThemes, 'neuropsychologist', 'neuropsych');
        case 'speech':
          return const DisciplineProfile(CheckInKind.speech, _speechThemes, 'speech-language pathologist', 'speech');
        case 'kinesiology':
          return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'kinesiologist', 'kinesiology');
        case 'osteo':
          return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'osteopath', 'osteo');
        case 'occupational':
          return const DisciplineProfile(CheckInKind.body, _otThemes, 'occupational therapist', 'occupational');
        case 'sports':
          return const DisciplineProfile(CheckInKind.body, _sportsThemes, 'coach', 'sports');
        default: // physio
          return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'physio', 'physio');
      }
    case 'trainer':
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'trainer', 'fitness');
    case 'mentor':
      return const DisciplineProfile(CheckInKind.recovery, _recoveryThemes, 'mentor', 'recovery');
    case 'school':
      return const DisciplineProfile(CheckInKind.school, _schoolThemes, 'teacher', 'schools');
    case 'therapist':
    default:
      return const DisciplineProfile(CheckInKind.mind, _mindThemes, 'therapist', 'therapy');
  }
}

// Categories for the in-app preview switcher, split into two groups the way
// the website frames them: using Between on your own, vs. with a professional.
// Each key maps (via profileByKey) to the profile that person would get, so
// previewing shows exactly what their check-in looks like. The individual keys
// use the same theme sets but with no provider, so the button reads "Save
// check-in" rather than "Send to your …".

/// On-your-own flavours — no clinician behind them.
const List<String> kIndividualCategories = [
  'ind_general',
  'ind_body',
  'ind_sport',
  'ind_nutrition',
];

/// With-a-professional flavours — tied to a clinician/coach.
const List<String> kProfessionalCategories = [
  'therapist',
  'physio',
  'kinesiology',
  'osteo',
  'occupational',
  'sports',
  'trainer',
  'nutrition',
  'neuro',
  'speech',
  'recovery',
  'school',
];

/// Human label for a preview category key (localised).
String previewCategoryLabel(String key, bool isFr) {
  const en = {
    'ind_general': 'On my own: Mind',
    'ind_body': 'On my own: Body',
    'ind_sport': 'On my own: Sport',
    'ind_nutrition': 'On my own: Eating',
    'therapist': 'Therapy',
    'physio': 'Physiotherapy',
    'kinesiology': 'Kinesiology',
    'osteo': 'Osteopathy',
    'occupational': 'Occupational therapy',
    'sports': 'Sport psychology',
    'trainer': 'Personal training',
    'nutrition': 'Nutrition coaching',
    'neuro': 'Neuropsychology',
    'speech': 'Speech therapy',
    'recovery': 'Addiction & recovery',
    'school': 'School',
  };
  const fr = {
    'ind_general': 'Seul·e : Esprit',
    'ind_body': 'Seul·e : Corps',
    'ind_sport': 'Seul·e : Sport',
    'ind_nutrition': 'Seul·e : Alimentation',
    'therapist': 'Thérapie',
    'physio': 'Physiothérapie',
    'kinesiology': 'Kinésiologie',
    'osteo': 'Ostéopathie',
    'occupational': 'Ergothérapie',
    'sports': 'Psychologie du sport',
    'trainer': 'Entraînement personnel',
    'nutrition': 'Coaching nutrition',
    'neuro': 'Neuropsychologie',
    'speech': 'Orthophonie',
    'recovery': 'Dépendance et rétablissement',
    'school': 'École',
  };
  return (isFr ? fr : en)[key] ?? key;
}

/// Profile for a preview category key (mirrors profileFor's mappings). The
/// ind_* keys are the solo versions: same themes, no provider.
DisciplineProfile profileByKey(String key) {
  switch (key) {
    // On your own — no clinician, so providerKey is null ("Save check-in").
    case 'ind_body':
      return _soloProfile('body');
    case 'ind_sport':
      return _soloProfile('sport');
    case 'ind_nutrition':
      return _soloProfile('eating');
    case 'ind_general':
      return _soloProfile('mind');
    // With a professional.
    case 'therapist':
      return const DisciplineProfile(CheckInKind.mind, _mindThemes, 'therapist', 'therapy');
    case 'physio':
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'physio', 'physio');
    case 'kinesiology':
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'kinesiologist', 'kinesiology');
    case 'osteo':
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'osteopath', 'osteo');
    case 'occupational':
      return const DisciplineProfile(CheckInKind.body, _otThemes, 'occupational therapist', 'occupational');
    case 'sports':
      return const DisciplineProfile(CheckInKind.body, _sportsThemes, 'coach', 'sports');
    case 'trainer':
      return const DisciplineProfile(CheckInKind.body, _bodyThemes, 'trainer', 'fitness');
    case 'nutrition':
      return const DisciplineProfile(CheckInKind.nutrition, _nutritionThemes, 'nutritionist', 'nutrition');
    case 'recovery':
      return const DisciplineProfile(CheckInKind.recovery, _recoveryThemes, 'mentor', 'recovery');
    case 'neuro':
      return const DisciplineProfile(CheckInKind.neuro, _neuroThemes, 'neuropsychologist', 'neuropsych');
    case 'speech':
      return const DisciplineProfile(CheckInKind.speech, _speechThemes, 'speech-language pathologist', 'speech');
    case 'school':
      return const DisciplineProfile(CheckInKind.school, _schoolThemes, 'teacher', 'schools');
    default:
      return _soloProfile('mind');
  }
}
