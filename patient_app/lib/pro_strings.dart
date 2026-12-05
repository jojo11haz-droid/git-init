import 'pro_state.dart';
import 'strings.dart';

/// Strings for the professional side's tools (client tools, caseload
/// insights, settings and the owner's tools), in English and French. French
/// is gender-neutral and uses "vous", like the rest of the app.
extension ProStrings on S {
  // In the professional's field's words (client, patient, player…).
  String _t(String en, String fr) => fieldWord(isFr ? fr : en);

  // ---- Shared ----
  String get tCopy => _t('Copy', 'Copier');
  String get tCopied => _t('Copied', 'Copié');
  String get tSave => _t('Save', 'Enregistrer');
  String get tSaved => _t('Saved', 'Enregistré');
  String get tCancel => _t('Cancel', 'Annuler');
  String get tDelete => _t('Delete', 'Supprimer');
  String get tAdd => _t('Add', 'Ajouter');
  String get tEdit => _t('Edit', 'Modifier');
  String get tRetry => _t('Try again', 'Réessayer');
  String get tRefresh => _t('Refresh', 'Actualiser');
  String get tNothingYet => _t('Nothing here yet.', 'Rien ici pour le moment.');
  String get tWorking => _t('Working…', 'En cours…');
  String get tGenerate => _t('Generate', 'Générer');
  String get tAiDraft => _t('Draft note: review and edit before using',
      'Brouillon de note : à relire et modifier avant usage');
  String get tNeedsData => _t(
      'Not enough check-ins with AI summaries on yet. Once the client sends a few more, this fills in.',
      "Pas encore assez de suivis avec les résumés IA activés. Après quelques suivis de plus, cette section se remplit.");
  String get tAreYouSure => _t('Are you sure?', 'Êtes-vous sûr·e?');
  String get tOpenOnWebsite => _t('Open on the website', 'Ouvrir sur le site');

  // ---- Client tools ----
  String get tTools => _t('Tools', 'Outils');
  String get tPrep => _t('Session prep', 'Préparation de séance');
  String get tPrepTalking => _t('Talking points', 'Points à aborder');
  String get tPrepWatch => _t('Worth a closer look', 'À surveiller');
  String get tSignature => _t('Signature read', 'Lecture signature');
  String get tNote => _t('Progress note', 'Note de suivi');
  String get tNoteFindings => _t('Your session findings (optional)',
      'Vos observations de séance (facultatif)');
  String get tNoteFindingsHint => _t(
      'What you saw or did in session. Between combines it with the check-ins.',
      'Ce que vous avez observé ou fait en séance. Between le combine avec les suivis.');
  String get tNoteDraft => _t('Draft the note', 'Rédiger la note');
  String get tReport => _t('Report / letter', 'Rapport / lettre');
  String get tReportKind => _t('Kind', 'Type');
  String get tReportRecipient => _t('Addressed to (optional)', 'Destinataire (facultatif)');
  String tReportKindName(String k) {
    switch (k) {
      case 'discharge':
        return _t('Discharge summary', 'Résumé de fin de suivi');
      case 'referral':
        return _t('Letter to another professional', 'Lettre à un·e autre professionnel·le');
      case 'insurer':
        return _t('Report for an insurer', 'Rapport pour un assureur');
      case 'school':
        return _t('Letter to a school or workplace', 'Lettre à une école ou un employeur');
      default:
        return _t('Progress report', 'Rapport d’évolution');
    }
  }

  String get tReportDraft => _t('Draft the report', 'Rédiger le rapport');
  // What the between-session program is called in this field (the
  // website's hepKind / HEP_WORDS): exercises, practices, habits, daily
  // recovery practices, strategies or home practice.
  String get _hep {
    final f = S.proField;
    if (const ['physio', 'kinesiology', 'osteo', 'occupational', 'sports', 'fitness'].contains(f)) return 'exercise';
    if (f == 'nutrition') return 'habit';
    if (f == 'speech') return 'speech';
    if (f == 'recovery') return 'recovery';
    if (f == 'schools') return 'school';
    return 'practice';
  }

  String _hw(Map<String, List<String>> m) {
    final v = m[_hep] ?? m['practice']!;
    return isFr ? v[1] : v[0];
  }

  String get tProgram => _hw(const {
        'exercise': ['Home exercise program', "Programme d'exercices à domicile"],
        'practice': ['Between-session practice', 'Pratique entre les séances'],
        'habit': ['Habits to practise', 'Habitudes à pratiquer'],
        'recovery': ['Daily recovery practices', 'Pratiques de rétablissement quotidiennes'],
        'school': ['Strategies to practise', 'Stratégies à pratiquer'],
        'speech': ['Home practice program', 'Programme de pratique à la maison'],
      });
  bool get tProgramIsExercise => _hep == 'exercise';
  String get tExtApp => _t('Their exercises are in another app', 'Ses exercices sont dans une autre application');
  String get tExtAppName => _t('App name, e.g. Wibbi', "Nom de l'application, p. ex. Wibbi");
  String get tExtAppMeta => _t(
      'Their check-in asks whether they did their exercises (yes / some / no) instead of listing them.',
      'Son suivi demande si les exercices ont été faits (oui / en partie / non) au lieu de les lister.');
  String get tExtAppStats => _t('Did their exercises (last 2 weeks)', 'Exercices faits (2 dernières semaines)');
  String tAdherence(int n, int of) => _t('Done in $n of $of check-ins (2 weeks)', 'Fait dans $n suivis sur $of (2 semaines)');
  String get tProgramEmpty => _t('No items in the program yet.', 'Aucun élément dans le programme pour le moment.');
  String get tExerciseName => _hw(const {
        'exercise': ['Exercise name', "Nom de l'exercice"],
        'practice': ['Practice name', 'Nom de la pratique'],
        'habit': ['Habit', 'Habitude'],
        'recovery': ['Practice name', 'Nom de la pratique'],
        'school': ['Strategy', 'Stratégie'],
        'speech': ['Practice activity', 'Activité de pratique'],
      });
  String get tExerciseDesc => _t('Description for the client', 'Description pour la personne suivie');
  String get tExerciseDose => _hw(const {
        'exercise': ['Dose, e.g. 3 x 10', 'Dosage, p. ex. 3 x 10'],
        'practice': ['How often, e.g. daily, 5 min', 'Fréquence, p. ex. chaque jour, 5 min'],
        'habit': ['How often, e.g. daily', 'Fréquence, p. ex. chaque jour'],
        'recovery': ['How often, e.g. every evening', 'Fréquence, p. ex. chaque soir'],
        'school': ['When, e.g. before homework', 'Quand, p. ex. avant les devoirs'],
        'speech': ['How often, e.g. 10 min, 5 days a week', 'Fréquence, p. ex. 10 min, 5 jours par semaine'],
      });
  String get tAddItem => _hw(const {
        'exercise': ['Add exercise', "Ajouter l'exercice"],
        'practice': ['Add practice', 'Ajouter la pratique'],
        'habit': ['Add habit', "Ajouter l'habitude"],
        'recovery': ['Add practice', 'Ajouter la pratique'],
        'school': ['Add strategy', 'Ajouter la stratégie'],
        'speech': ['Add activity', 'Ajouter une activité'],
      });
  String get tSuggest => _hw(const {
        'exercise': ['Suggest exercises', 'Suggérer des exercices'],
        'practice': ['Suggest practices', 'Suggérer des pratiques'],
        'habit': ['Suggest habits', 'Suggérer des habitudes'],
        'recovery': ['Suggest practices', 'Suggérer des pratiques'],
        'school': ['Suggest strategies', 'Suggérer des stratégies'],
        'speech': ['Suggest home practice', 'Suggérer de la pratique à la maison'],
      });
  String get tSuggestGoal => _hw(const {
        'exercise': ['Goal or area, e.g. knee pain on stairs, early stage', 'Objectif ou zone, p. ex. douleur au genou dans les escaliers, début'],
        'practice': ['Goal, e.g. worry at night, low motivation', 'Objectif, p. ex. inquiétudes le soir, peu de motivation'],
        'habit': ['Goal, e.g. more energy in the afternoon', "Objectif, p. ex. plus d'énergie l'après-midi"],
        'recovery': ['Goal, e.g. cravings in the evening', 'Objectif, p. ex. envies le soir'],
        'school': ['Goal, e.g. focus during homework', 'Objectif, p. ex. concentration pendant les devoirs'],
        'speech': ['Goal, e.g. /s/ in conversation, fluency on the phone', 'Objectif, p. ex. le /s/ en conversation, la fluidité au téléphone'],
      });
  String get tReview => _t('Review the program', 'Revoir le programme');
  String get tApply => _t('Apply', 'Appliquer');
  String tReviewAction(String a) {
    switch (a) {
      case 'progress':
        return _t('Progress', 'Progresser');
      case 'ease':
        return _t('Ease off', 'Alléger');
      case 'add':
        return _t('Add', 'Ajouter');
      case 'remove':
        return _t('Remove', 'Retirer');
      default:
        return a;
    }
  }

  String get tCaution => _t('Caution', 'Prudence');
  String get tPlanQuestions => _t('Check-in questions', 'Questions de suivi');
  String get tPlanQuestionsLead => _t(
      'Up to 3 short questions the client answers in each check-in. Write or paste your plan and Between suggests them.',
      'Jusqu’à 3 courtes questions auxquelles la personne répond à chaque suivi. Écrivez ou collez votre plan et Between les suggère.');
  String get tPlan => _t('Plan', 'Plan');
  String get tQuestion => _t('Question', 'Question');
  String get tTopics => _t('Topics to discuss', 'Sujets à aborder');
  String get tTopicsLead => _t('What the client wants to bring up next session.',
      'Ce que la personne veut aborder à la prochaine séance.');
  String get tDiscussed => _t('Discussed', 'Abordé');
  String get tDocuments => _t('Documents', 'Documents');
  String get tFromClient => _t('From the client', 'De la personne suivie');
  String get tFromYou => _t('From you', 'De vous');
  String get tHealth => _t('Health', 'Santé');
  String get tHealthLead => _t('Shared from Apple Health or Health Connect, last 30 days.',
      'Partagé depuis Santé d’Apple ou Health Connect, 30 derniers jours.');
  String get tSleep => _t('Sleep', 'Sommeil');
  String get tSteps => _t('Steps', 'Pas');
  String get tRestingHr => _t('Resting HR', 'FC au repos');
  String get tMindful => _t('Mindful', 'Pleine conscience');
  String get tEncouragement => _t('Encouragement', 'Encouragement');
  String get tEncouragementLead => _t(
      'A short, warm message based on their recent check-ins. Edit it, then send.',
      'Un court message chaleureux basé sur leurs suivis récents. Modifiez-le, puis envoyez-le.');
  String get tSend => _t('Send', 'Envoyer');
  String get tSent => _t('Sent', 'Envoyé');
  String get tPolish => _t('Improve wording', 'Améliorer la formulation');
  String get tViewPhoto => _t('View photo', 'Voir la photo');
  String get tDeleteCheckIn => _t('Delete this check-in', 'Supprimer ce suivi');
  String get tDeleteCheckInBody => _t(
      'It is removed from your view and the client’s history. This can’t be undone.',
      'Il est retiré de votre vue et de l’historique de la personne. Impossible d’annuler.');
  String get tClientOptions => _t('Options', 'Options');
  String get tCheckInMode => _t('Check-in mode', 'Mode de suivi');
  String tCheckInModeName(String m) {
    switch (m) {
      case 'questions':
        return _t('Questions only', 'Questions seulement');
      case 'free':
        return _t('Free text or voice only', 'Texte libre ou voix seulement');
      default:
        return _t('Their choice', 'Au choix');
    }
  }

  String get tNewInvite => _t('New invite code', "Nouveau code d'invitation");
  String get tNewInviteBody => _t(
      'Signs them out everywhere and gives a new one-time code. Their history is kept.',
      'Les déconnecte partout et donne un nouveau code à usage unique. Leur historique est conservé.');
  String get tRemoveClient => _t('Remove from your list', 'Retirer de votre liste');
  String get tRemoveClientBody => _t(
      'They can no longer sign in or send check-ins. You can still view and download their record for 14 days.',
      'La personne ne peut plus se connecter ni envoyer de suivis. Vous pouvez encore consulter et télécharger son dossier pendant 14 jours.');
  String get tSessionRecording => _t('Session recording and export',
      'Enregistrement de séance et exportation');
  String get tSessionRecordingBody => _t(
      'Recording a session, the signed consent form and the full record download are on the website, on a computer.',
      'L’enregistrement de séance, le formulaire de consentement signé et le téléchargement du dossier complet sont sur le site, à l’ordinateur.');

  // ---- Caseload insights ----
  String get tInsights => _t('Insights', 'Aperçus');
  String get tNeedsToday => _t('Needs you today', "Ont besoin de vous aujourd'hui");
  String get tNeedsNone => _t('No one needs a look right now.', 'Personne à surveiller pour le moment.');
  String get tNeedsEmail => _t('Morning email with this list', 'Courriel du matin avec cette liste');
  String get tAlerts => _t('Safety alerts', 'Alertes de sécurité');
  String get tAlertsNone => _t('No alerts.', 'Aucune alerte.');
  String get tMarkViewed => _t('Mark viewed', 'Marquer comme vue');
  String get tViewed => _t('Viewed', 'Vue');
  String get tDigest => _t('Caseload digest', 'Synthèse des suivis');
  String get tDigestPriorities => _t('Who to see first', 'Qui voir en premier');
  String get tOutcomes => _t('Outcomes', 'Résultats');
  String get tImproving => _t('Improving', 'En progrès');
  String get tSteady => _t('Steady', 'Stable');
  String get tDeclining => _t('Declining', 'En baisse');
  String get tTracking => _t('Still tracking', 'Suivi en cours');
  String get tMostImproved => _t('Most improved', 'Plus grande amélioration');
  String get tNeedsSupport => _t('Might need support', 'Pourraient avoir besoin de soutien');
  String get tTimeSaved => _t('Time saved', 'Temps gagné');
  String get tTimeSavedEmpty => _t('Time saved will show here', "Le temps gagné s'affichera ici");
  String tLast30(String label) => _t('$label in the last 30 days', '$label dans les 30 derniers jours');
  /// The website's "time saved" words (SAVED_WORDS), singular or plural.
  String tTimeKind(String k, int n) {
    const w = {
      'note': [['chart note', 'chart notes'], ['note de dossier', 'notes de dossier']],
      'scribe': [['session written up', 'sessions written up'], ['séance rédigée', 'séances rédigées']],
      'prep': [['session brief', 'session briefs'], ['résumé de séance', 'résumés de séance']],
      'encourage': [['message drafted', 'messages drafted'], ['message rédigé', 'messages rédigés']],
      'digest': [['caseload summary', 'caseload summaries'], ['résumé de clientèle', 'résumés de clientèle']],
      'needs_email': [['morning triage email', 'morning triage emails'], ['courriel de tri du matin', 'courriels de tri du matin']],
      'program_item': [['program item written', 'program items written'], ['élément de programme rédigé', 'éléments de programme rédigés']],
      'summary': [['check-in summarized', 'check-ins summarized'], ['suivi résumé', 'suivis résumés']],
      'report': [['report drafted', 'reports drafted'], ['rapport rédigé', 'rapports rédigés']],
      'program_review': [['program review', 'program reviews'], ['révision de programme', 'révisions de programme']],
    };
    final e = w[k];
    if (e == null) return '$n × $k';
    return '$n ${e[isFr ? 1 : 0][n == 1 ? 0 : 1]}';
  }

  String get tAiOn => _t('AI summaries: on', 'Résumés IA : activés');
  String get tAiOff => _t('AI summaries: off', 'Résumés IA : désactivés');
  String get tConsentTitle => _t('Patient consent', 'Consentement de la personne');
  String get tConsentBody => _t(
      'Their check-ins are shared with you as short summaries. With AI summaries on, an AI model analyzes what they send to write the summary and find patterns over time (mood, themes, timing). They can turn it off anytime and still send check-ins.',
      "Ses suivis vous sont transmis sous forme de courts résumés. Avec les résumés IA activés, un modèle d'IA analyse ce que la personne envoie pour rédiger le résumé et repérer des tendances (humeur, thèmes, moments). Elle peut les désactiver en tout temps et continuer d'envoyer ses suivis.");
  String get tConsentConfirm => _t(
      'I confirm this patient has been shown the above, understands how their check-ins are used and processed and has consented to AI analysis (they can withdraw this anytime).',
      "Je confirme que cette personne a vu ce qui précède, comprend comment ses suivis sont utilisés et traités, et a consenti à l'analyse par IA (elle peut se rétracter en tout temps).");
  String get tEnableAi => _t('Enable AI summaries', 'Activer les résumés IA');
  String get tDisableAi => _t('Turn off AI summaries', 'Désactiver les résumés IA');

  // ---- Trends (the website's insight cards on a client's page) ----
  String scoreWord(num n, bool pain) {
    if (pain) {
      if (n <= 2) return _t('Minimal', 'Minimale');
      if (n <= 4) return _t('Mild', 'Légère');
      if (n <= 6) return _t('Moderate', 'Modérée');
      if (n <= 8) return _t('High pain', 'Élevée');
      return _t('Severe', 'Sévère');
    }
    if (n <= 2) return _t('Very low', 'Très bas');
    if (n <= 4) return _t('Low', 'Bas');
    if (n <= 6) return _t('Okay', 'Correct');
    if (n <= 8) return _t('Good', 'Bon');
    return _t('Great', 'Excellent');
  }

  String get tTrends => _t('Trends', 'Tendances');
  String tAvgLabel(bool pain) => pain ? _t('avg pain', 'douleur moy.') : _t('avg mood', 'humeur moy.');
  String tAverage(bool pain) => pain ? _t('Average pain', 'Douleur moyenne') : _t('Average mood', 'Humeur moyenne');
  String tDirection(bool pain) => pain ? _t('Pain trend', 'Tendance de la douleur') : _t('Mood direction', "Direction de l'humeur");
  String tRange(bool pain) => pain ? _t('Pain range', 'Amplitude de la douleur') : _t('Mood range', "Amplitude de l'humeur");
  String get tAvgSoFar => _t('avg so far, more check-ins reveal the trend', "moyenne jusqu'ici, d'autres suivis révéleront la tendance");
  String get tVsEarlier => _t('vs earlier check-ins', 'vs suivis précédents');
  String get tEasing => _t('easing', 'en baisse');
  String get tImprovingW => _t('improving', 'en progrès');
  String get tWorsening => _t('worsening', 'en hausse');
  String get tDecliningW => _t('declining', 'en baisse');
  String get tSteadyW => _t('holding steady', 'stable');
  String get tMostRecent => _t('most recent', 'le plus récent');
  String get tRhythm => _t('Check-in rhythm', 'Rythme des suivis');
  String get tSeveralADay => _t('several a day', 'plusieurs par jour');
  String get tWeek => _t('week', 'sem.');
  String get tDaysApart => _t('days apart', "jours d'intervalle");
  String get tLastW => _t('last', 'dernier');
  String get tLastCheckIn => _t('Last check-in', 'Dernier suivi');
  String get tOnFile => _t('on file', 'au dossier');
  String get tRecurring => _t('Recurring themes', 'Thèmes récurrents');
  String get tAlso => _t('also', 'aussi');
  String tCheckInsN(int n) => n == 1 ? _t('check-in', 'suivi') : _t('check-ins', 'suivis');
  String get tSinceLastSession => _t('since last session', 'depuis la dernière séance');
  String get tMostCommonTheme => _t('most common theme:', 'thème le plus fréquent :');

  String get tAddFromPhoto => _t('Add from a photo of a list', "Ajouter à partir d'une photo de liste");
  String get tAddFromPhotoSub => _t('A printed schedule or a handwritten list. Only first names are kept.',
      'Un horaire imprimé ou une liste écrite à la main. Seuls les prénoms sont conservés.');
  String get tAddFromList => _t('Paste or type a list of names', 'Coller ou écrire une liste de noms');
  String get tImportChartsWeb => _t('Charts and lists from your clinic software', 'Dossiers et listes de votre logiciel de clinique');
  String get tImportChartsWebSub => _t('On the website: import every chart at once, with each main concern filled in.',
      'Sur le site : importez tous les dossiers d’un coup, avec le motif principal de chacun rempli.');
  String get proBringIn => _t('Bring your clients in', 'Ajoutez vos clients');
  // Charts a clinic setup brought in, waiting until the professional confirms.
  String tChartsWaiting(int charts, int people) => isFr
      ? '$charts ${fieldWord(charts == 1 ? 'dossier importé attend' : 'dossiers importés attendent')} d’être lus (${tPeopleCount(people)})'
      : '$charts imported chart${charts == 1 ? ' is' : 's are'} waiting to be read (${tPeopleCount(people)})';
  String get tChartsWaitingSub => _t(
      'Once you confirm, Between reads each chart and writes the main concern and key facts in your private note for that patient. Nothing is sent to your patients.',
      'Dès que vous confirmez, Between lit chaque dossier et inscrit le motif principal et les faits importants dans votre note privée pour ce patient. Rien n’est envoyé à vos patients.');
  String get tChartsConfirm => _t(
      'I confirm these patients agreed that their file can be read by Between’s AI to prepare my notes.',
      'Je confirme que ces patients ont accepté que leur dossier soit lu par l’IA de Between pour préparer mes notes.');
  String get tChartsRead => _t('Read the charts', 'Lire les dossiers');
  String tChartsReading(int n) => isFr
      ? '$n dossiers en cours de lecture. Les notes apparaîtront dans les prochaines minutes.'
      : '$n charts are being read. Notes appear over the next few minutes.';
  String get tListHint => _t('One name per line', 'Un nom par ligne');
  String get tTakePhoto => _t('Take a photo', 'Prendre une photo');
  String get tChoosePhoto => _t('Choose a photo', 'Choisir une photo');
  String get tAddDocPhoto => _t('Add a document (photo)', 'Ajouter un document (photo)');
  String get tDocReviewing => _t('Uploading and reviewing…', 'Téléversement et lecture…');
  String get tDocHelp => _t(
      'Forms, referrals or notes for this client. Between reviews each one and gives you a starting summary. PDFs can be added on the website.',
      'Formulaires, références ou notes pour cette personne. Between lit chaque document et vous en donne un premier résumé. Les PDF peuvent être ajoutés sur le site web.');
  String get tContinue => _t('Continue', 'Continuer');
  String get tNoNamesFound => _t('No names found in that photo. Try a clearer one, or type them.',
      'Aucun nom trouvé sur cette photo. Essayez une photo plus nette, ou écrivez-les.');
  String tReviewNames(int n) => _t('$n names found', '$n noms trouvés');
  String get tReviewNamesLead => _t('Untick anyone you don’t want to add. Each gets their own invite code.',
      'Décochez les personnes à ne pas ajouter. Chacune reçoit son propre code d’invitation.');
  String tAddedN(int n) => _t(n == 1 ? '1 person added' : '$n people added', n == 1 ? '1 personne ajoutée' : '$n personnes ajoutées');
  String tAddedCapped(int n) => _t('$n added: your plan’s limit was reached.', '$n ajoutées : la limite de votre forfait est atteinte.');

  String get tFindings => _t('Findings', 'Constats');
  String get tAssessment => _t('Assessment', 'Évaluation');
  String get tPlanSec => _t('Plan', 'Plan');
  String get tDictateHint => _t('Tip: tap the microphone on your keyboard to dictate.',
      'Astuce : touchez le micro de votre clavier pour dicter.');
  String get tPdf => _t('Save as PDF or print', 'Enregistrer en PDF ou imprimer');

  String get tCopyEmr => _t('Copy summary for EMR', 'Copier le résumé pour votre dossier');
  String get tDraftAi => _t('Draft with AI', "Rédiger avec l'IA");
  String get tUndo => _t('Undo', 'Annuler');

  /// The website's buildEmrSummary: a plain-text summary to paste into an EMR.
  String emrSummary(String name, List<ProCheckIn> items, bool pain, String Function(String) tag) {
    String d(DateTime t) {
      const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      const fr = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juill.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
      return isFr ? '${t.day} ${fr[t.month - 1]} ${t.year}' : '${en[t.month - 1]} ${t.day}, ${t.year}';
    }

    String nf(num v) => isFr ? v.toStringAsFixed(1).replaceAll('.', ',') : v.toStringAsFixed(1);
    final list = items.toList()..sort((a, b) => a.at.compareTo(b.at));
    final n = list.length;
    final rated = list.where((c) => c.mood != null).toList();
    final avg = rated.isEmpty ? null : rated.map((c) => c.mood!).reduce((a, b) => a + b) / rated.length;
    final counts = <String, int>{};
    for (final c in list) {
      for (final t in c.tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final top = (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
        .take(3)
        .map((e) => '${tag(e.key)} (${e.value}×)')
        .toList();
    final risk = list.where((c) => c.risk).length;
    final lbl = tAvgLabel(pain);
    final lines = <String>[
      _t('Between | between-session check-in summary', 'Between | résumé des suivis entre les séances'),
      '${_t('Patient:', 'Patient :')} $name',
      if (n > 0) '${_t('Period:', 'Période :')} ${d(list.first.at)}–${d(list.last.at)} ($n ${tCheckInsN(n)})',
      if (avg != null) '${lbl[0].toUpperCase()}${lbl.substring(1)}: ${scoreWord(avg, pain)} (${nf(avg)}/10)',
      if (top.isNotEmpty) '${_t('Top themes:', 'Thèmes principaux :')} ${top.join(', ')}',
      if (risk > 0) '${_t('Flagged:', 'Signalé :')} $risk ${tCheckInsN(risk)} ${_t('with a possible safety concern', 'avec une possible préoccupation de sécurité')}',
      '',
      _t('Recent check-ins:', 'Suivis récents :'),
      for (final c in list.reversed.take(5))
        () {
          final score = c.mood != null ? ' · ${pain ? _t('pain', 'douleur') : _t('mood', 'humeur')} ${c.mood}/10' : '';
          final flag = c.risk ? ' · ${_t('flagged', 'signalé(s)')}' : '';
          var sum = c.summary.replaceAll(RegExp(r'\s+'), ' ').trim();
          if (sum.length > 220) sum = '${sum.substring(0, 217)}…';
          final tags = c.tags.isEmpty ? '' : ' [${c.tags.map(tag).join(', ')}]';
          return '- ${d(c.at)}$score$flag: $sum$tags';
        }(),
      '',
      _t('Generated by Between (betweenpsych.com). Shared with patient consent. Not a clinical or crisis record.',
          "Généré par Between (betweenpsych.com). Partagé avec le consentement de la personne. N'est pas un dossier clinique ou de crise."),
    ];
    return lines.join('\n');
  }

  String get tCopyInvite => _t('Copy invite message', "Copier le message d'invitation");

  /// The website's composeInviteMessage, in the field's words: a ready-to-send
  /// text with the sign-up link (code already in it) and the code itself.
  String inviteMessage(String code) {
    final f = S.proField;
    final hi = isFr
        ? (f == 'sports'
            ? "Bonjour, j'ai configuré Between pour qu'on puisse faire des suivis entre les entraînements, les matchs et les tournois."
            : f == 'schools'
                ? "Bonjour, j'ai configuré Between pour qu'on puisse faire des suivis entre nos rencontres."
                : "Bonjour, j'ai configuré Between pour qu'on puisse faire des suivis entre nos séances.")
        : (f == 'sports'
            ? 'Hi, I set up Between so we can check in between practices, games and tournaments.'
            : f == 'schools'
                ? 'Hi, I set up Between so we can check in between our check-ins.'
                : f == 'fitness'
                    ? 'Hi, I set up Between so we can check in between our training sessions.'
                    : 'Hi, I set up Between so we can check in between our sessions.');
    final link = 'https://betweenpsych.com/?invite=${Uri.encodeComponent(code)}';
    return isFr
        ? "$hi\n\nTouchez pour commencer : $link\n\nVotre code d'invitation est $code (il est déjà dans le lien). Vous créerez votre propre mot de passe, et vos suivis vous restent privés.\n\nBetween n'est pas un service de crise, en cas d'urgence, composez le 988 ou le 911."
        : "$hi\n\nTap to get started: $link\n\nYour invite code is $code (it's already in the link). You'll create your own password and your check-ins stay private to you.\n\nBetween isn't a crisis service, in an emergency, call 988 or 911.";
  }

  String get tLogo => _t('Logo', 'Logo');
  String get tLogoChoose => _t('Choose a logo', 'Choisir un logo');
  String get tLogoRemove => _t('Remove the logo', 'Retirer le logo');
  String get tLogoHint => _t('PNG, JPG or WebP, under 300 KB.', 'PNG, JPG ou WebP, moins de 300 Ko.');
  String get tAccent => _t('Accent colour', "Couleur d'accent");
  String get tPremiumOnly => _t('The clinic name, logo and colour show with Premium. Your welcome note is free.',
      'Le nom de la clinique, le logo et la couleur s’affichent avec Premium. Le mot d’accueil est gratuit.');

  String get tSuggestFromPlan => _t('Suggest from the plan', 'Suggérer à partir du plan');
  String get tSaveQuestions => _t('Save questions', 'Enregistrer les questions');
  String get tProgramShort => _t('Program', 'Programme');

  /// "today", "yesterday" or "3 days ago", as the website's agoLabel.
  String tAgo(DateTime t) {
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;
    if (d <= 0) return _t('today', "aujourd'hui");
    if (d == 1) return _t('yesterday', 'hier');
    return _t('$d days ago', 'il y a $d jours');
  }

  String get tInClinicToday => _t('In clinic today', "En clinique aujourd'hui");
  String tPeopleCount(int n) => isFr ? '$n ${n == 1 ? 'personne' : 'personnes'}' : '$n ${n == 1 ? 'person' : 'people'}';

  // ---- Settings ----
  String get tWelcomeCard => _t('Welcome card', 'Carte de bienvenue');
  String get tWelcomeCardLead => _t(
      'What your clients see at the top of their app. The clinic name shows with Premium.',
      'Ce que vos clients voient en haut de leur application. Le nom de la clinique s’affiche avec Premium.');
  String get tClinicName => _t('Clinic name', 'Nom de la clinique');
  String get tWelcomeNote => _t('Welcome note', 'Mot d’accueil');
  String get tCalendar => _t('Calendar link', 'Lien de calendrier');
  String get tCalendarLead => _t(
      'Paste the private calendar (iCal) link from your booking software. Between fills in each client’s next session.',
      'Collez le lien de calendrier privé (iCal) de votre logiciel de rendez-vous. Between remplit la prochaine séance de chaque client.');
  String get tCalendarConnect => _t('Connect calendar', 'Connecter le calendrier');
  String get tCalendarSync => _t('Refresh now', 'Actualiser');
  String get tCalendarDisconnect => _t('Disconnect', 'Déconnecter');
  String tCalendarStatus(String host, int? matched, int? events) => _t(
      'Connected to $host${matched != null ? ' · $matched of ${events ?? 0} upcoming matched' : ''}',
      'Connecté à $host${matched != null ? ' · $matched sur ${events ?? 0} à venir associés' : ''}');
  String get tCalWhere => _t('Where’s my calendar link? Pick your software:',
      'Où est mon lien de calendrier ? Choisissez votre logiciel :');
  String get tCalChoose => _t('Choose…', 'Choisir…');
  String get tCalOther => _t('Other software', 'Autre logiciel');
  String get tCalDemo => _t('See how it works with a sample calendar',
      'Voir comment ça marche avec un calendrier d’exemple');
  String get tCalPrivacyH => _t('What Between reads, and privacy', 'Ce que Between lit, et confidentialité');
  String get tCalPrivacy => _t(
      'Between reads the next 14 days, matches each visit’s title to your clients’ first names, and sets their next session. Cancelled visits are skipped and nothing else from your calendar is kept. The link is stored encrypted and refreshed every few hours; you can disconnect it anytime.',
      'Between lit les 14 prochains jours, associe le titre de chaque rendez-vous au prénom de vos clients et fixe leur prochaine séance. Les rendez-vous annulés sont ignorés et rien d’autre de votre calendrier n’est conservé. Le lien est chiffré et actualisé toutes les quelques heures; vous pouvez le déconnecter en tout temps.');

  /// The steps for one booking software (the same as the website's).
  List<String> tCalSteps(String? sw) {
    const gEn = 'In Google Calendar on a computer: Settings, your calendar, then “Secret address in iCal format”. Copy it.';
    const gFr = 'Dans Google Agenda sur un ordinateur : Paramètres, votre agenda, puis « Adresse secrète au format iCal ». Copiez-la.';
    final g = _t(gEn, gFr);
    final copy = _t('Copy the link.', 'Copiez le lien.');
    final List<String> steps;
    switch (sw) {
      case 'jane':
        steps = [
          _t('In Jane, open your staff profile and find the calendar subscription link (iCal).',
              'Dans Jane, ouvrez votre profil d’employé et trouvez le lien d’abonnement au calendrier (iCal).'),
          _t('Under Privacy & Sharing, let the link show patient names: Between matches each visit by first name.',
              'Sous Confidentialité et partage, permettez que le lien affiche le nom des patients : Between associe chaque visite par prénom.'),
          copy,
        ];
      case 'cliniko':
        steps = [
          _t('In Cliniko, go to Settings and connect Cliniko to an external calendar. Cliniko gives you a calendar link.',
              'Dans Cliniko, allez dans Settings et connectez Cliniko à un calendrier externe. Cliniko vous donne un lien de calendrier.'),
          _t('In Settings, Patient privacy, choose to show the first name in the external calendar.',
              'Dans Settings, Patient privacy, choisissez d’afficher le prénom dans le calendrier externe.'),
          copy,
        ];
      case 'gorendezvous':
        steps = [
          _t('In GOrendezvous, connect your Google account so your appointments sync to Google Calendar.',
              'Dans GOrendezvous, connectez votre compte Google pour que vos rendez-vous se synchronisent avec Google Agenda.'),
          g,
        ];
      case 'simplepractice':
        steps = [
          _t('In SimplePractice, go to Settings, Scheduling and inquiries, Calendar, and turn on calendar sync.',
              'Dans SimplePractice, allez dans Settings, Scheduling and inquiries, Calendar, et activez la synchronisation du calendrier.'),
          _t('For Name display format, pick one that includes the client’s first name.',
              'Pour Name display format, choisissez un format qui inclut le prénom.'),
          _t('Copy the Calendar URL.', 'Copiez le Calendar URL.'),
        ];
      case 'practicebetter':
        steps = [
          _t('In Practice Better, go to Settings, 3rd Party Integrations, and link Google Calendar.',
              'Dans Practice Better, allez dans Settings, 3rd Party Integrations, et liez Google Agenda.'),
          g,
        ];
      case 'zanda':
        steps = [
          _t('In Zanda, open your practitioner profile, Calendar Sync, and connect Google Calendar. Leave client names on (don’t de-identify).',
              'Dans Zanda, ouvrez votre profil de praticien, Calendar Sync, et connectez Google Agenda. Laissez les noms des clients (ne pas dépersonnaliser).'),
          g,
        ];
      case 'owl':
        return [
          _t('Owl Practice’s calendar link hides client names, so Between can’t tell who each visit is for.',
              'Le lien de calendrier d’Owl Practice cache le nom des clients : Between ne peut donc pas savoir à qui est chaque visite.'),
          _t('On the website, use Import & export, Import a schedule, with a Session Export file from Owl.',
              'Sur le site Web, utilisez Importer et exporter, Importer un horaire, avec un fichier Session Export d’Owl.'),
        ];
      case 'google':
        steps = [g];
      case 'outlook':
        steps = [
          _t('In Outlook on the web: Settings, Calendar, Shared calendars, Publish a calendar, with “Can view all details”.',
              'Dans Outlook sur le Web : Paramètres, Calendrier, Calendriers partagés, Publier un calendrier, avec « Peut afficher tous les détails ».'),
          _t('Copy the ICS link.', 'Copiez le lien ICS.'),
        ];
      case 'other':
        steps = [
          _t('In your software’s settings, look for “calendar sync”, “iCal”, “subscribe” or “external calendar”, and copy that link (it starts with https:// or webcal://).',
              'Dans les paramètres de votre logiciel, cherchez « synchronisation du calendrier », « iCal », « s’abonner » ou « calendrier externe », et copiez ce lien (il commence par https:// ou webcal://).'),
          _t('If it can only sync to Google Calendar, connect it there first. $gEn',
              'S’il ne se synchronise qu’avec Google Agenda, connectez-le d’abord. $gFr'),
          _t('Make sure the visits show the client’s first name.', 'Assurez-vous que les visites affichent le prénom du client.'),
        ];
      default:
        return const [];
    }
    return [
      ...steps,
      _t('Paste it in the box above and tap Connect calendar.',
          'Collez-le dans la case ci-dessus et touchez Connecter le calendrier.'),
    ];
  }

  String get tIntegrations => _t('Integrations demo', 'Démo des intégrations');
  String get tTeam => _t('Team', 'Équipe');
  String get tTeamMember => _t('You are part of a practice.', 'Vous faites partie d’une pratique.');
  String get tTeamInvite => _t('Invite a colleague', 'Inviter un·e collègue');
  String get tTeamEmail => _t('Their email', 'Leur courriel');
  String get tTeamPending => _t('Invited', 'Invité·e');
  String get tTeamRevoke => _t('Cancel invite', "Annuler l'invitation");
  String tTeamSeats(int used, int? cap) =>
      _t('$used${cap != null ? ' of $cap' : ''} seats used', '$used${cap != null ? ' sur $cap' : ''} places utilisées');
  String get tTwoStep => _t('Two-step sign-in', 'Connexion en deux étapes');
  String get tTwoStepScan => _t('Setting up on another device, like a tablet? Scan this QR code with its authenticator app.',
      'Vous configurez un autre appareil, comme une tablette? Balayez ce code QR avec son application d’authentification.');
  String get tTwoStepKey => _t('Or type this setup key in the app. Keep it somewhere safe: it lets you add your account to a new phone.',
      'Ou entrez cette clé de configuration dans l’application. Gardez-la en lieu sûr : elle permet d’ajouter votre compte sur un nouveau téléphone.');
  String get tBackupCodes => _t('Your backup codes', 'Vos codes de secours');
  String get tBackupCodesLead => _t(
      'Each one works once, instead of the 6-digit code, if you lose your phone. Save them now (in a password manager, or write them down): they won’t be shown again.',
      'Chacun fonctionne une seule fois, à la place du code à 6 chiffres, si vous perdez votre téléphone. Enregistrez-les maintenant (dans un gestionnaire de mots de passe, ou notez-les) : ils ne seront plus affichés.');
  String get tBackupSaved => _t('I saved them', 'Je les ai enregistrés');
  String get tBackupNew => _t('Make new backup codes', 'Nouveaux codes de secours');
  String get tCodeOrBackup => _t('Code from your app, or a backup code', 'Code de votre application, ou code de secours');
  String tBackupLeft(int n) => n > 0
      ? _t('Backup codes: $n left.', 'Codes de secours : il en reste $n.')
      : _t('You have no backup codes left: make new ones below.', 'Vous n’avez plus de codes de secours : créez-en de nouveaux ci-dessous.');
  String get tTwoStepOn => _t('On', 'Activée');
  String get tTwoStepOff => _t('Off', 'Désactivée');
  String get tTwoStepSetup => _t(
      'Tap the button to add Between to your authenticator app (Google Authenticator, 1Password…), then enter the 6-digit code it shows.',
      'Touchez le bouton pour ajouter Between à votre application d’authentification (Google Authenticator, 1Password…), puis entrez le code à 6 chiffres affiché.');
  String get tOpenAuthenticator => _t('Open in authenticator app', "Ouvrir dans l'application d'authentification");
  String get tCode => _t('6-digit code', 'Code à 6 chiffres');
  String get tTurnOn => _t('Turn on', 'Activer');
  String get tTurnOff => _t('Turn off', 'Désactiver');
  String get tPassword => _t('Change password', 'Changer le mot de passe');
  String get tPasswordSent => _t('Check your email for a link to set a new password.',
      'Consultez vos courriels : un lien vous permet de choisir un nouveau mot de passe.');
  String get tBillingWeb => _t('Billing and plan', 'Facturation et forfait');
  String get tImportWeb => _t('Import and export', 'Importer et exporter');
  String get tImportWebHint => _t('Client lists, charts from your clinic software, your calendar link. On the website.',
      'Listes de clients, dossiers tirés de votre logiciel de clinique, lien de calendrier. Sur le site.');

  // ---- Owner tools ----
  String get tAdmin => _t('Owner tools', 'Outils de propriétaire');
  String get tPreviewPatient => _t('Preview the patient view', 'Aperçu de la vue patient');
  String get tPreviewIndividual => _t('Preview the individual view', 'Aperçu de la vue individuelle');
  String get tPreviewLead => _t('Preview the patient side of the product. Nothing there is saved or sent.',
      'Aperçu du côté patient du produit. Rien n’y est enregistré ni envoyé.');
  String get tOverview => _t('Overview', 'Aperçu');
  String get tLicence => _t('Licence review', 'Vérification des permis');
  String get tVerify => _t('Verify', 'Vérifier');
  String get tUnverify => _t('Unverify', 'Retirer la vérification');
  String get tVerified => _t('Verified', 'Vérifié');
  String get tPending => _t('Pending', 'En attente');
  String get tOutreach => _t('Outreach', 'Prospection');
  // LinkedIn invitations (the website's LinkedIn tab on the outreach page).
  String get tLiAccept => _t('Did they accept?', 'Ont-ils accepté ?');
  String get tLiAcceptHint => _t('Check LinkedIn. No answer after 3 weeks? Withdraw the invitation there.',
      'Vérifiez dans LinkedIn. Pas de réponse après 3 semaines ? Retirez l’invitation.');
  String get tLiToday => _t('Invite today', 'À inviter aujourd’hui');
  String tLiTodayHint(int sent) => _t(
      '${sent > 0 ? '$sent sent today. ' : ''}10 to 20 a day is plenty. Copy the note, open the profile, send, then tap Invitation sent.',
      '${sent > 0 ? '$sent envoyée${sent > 1 ? 's' : ''} aujourd’hui. ' : ''}10 à 20 par jour, c’est assez. Copiez la note, ouvrez le profil, envoyez, puis touchez Invitation envoyée.');
  String get tLiMore => _t('More to invite', 'Autres à inviter');
  String get tLiMessage => _t('Message them', 'À leur écrire');
  String tLiRecent(int n, int toMsg) => _t(
      '$n accepted on LinkedIn in the last 14 days${toMsg > 0 ? ': $toMsg to message.' : '.'}',
      '$n ${n > 1 ? 'ont accepté' : 'a accepté'} sur LinkedIn ces 14 derniers jours${toMsg > 0 ? ' : $toMsg à qui écrire.' : '.'}');
  String get tLiMessageHint => _t('They accepted. Copy the message, send it in LinkedIn, then tap Messaged.',
      'Ces personnes ont accepté. Copiez le message, envoyez-le dans LinkedIn, puis touchez Message envoyé.');
  String get tLiMessaged => _t('Messaged', 'Message envoyé');
  String get tLiMessagedHint => _t('You sent them a message. If they answer, log it as Replied.',
      'Vous leur avez écrit. En cas de réponse, notez-la comme Répondu.');
  String get tLiMessagedOn => _t('Messaged', 'Message envoyé le');
  String get tLiMessagedBtn => _t('Messaged', 'Message envoyé');
  String get tLiCopyMsg => _t('Copy message', 'Copier le message');
  String get tLiMsgCopied => _t('Message copied. Paste it in LinkedIn.', 'Message copié. Collez-le dans LinkedIn.');
  String get tLiCopyNote => _t('Copy note', 'Copier la note');
  String get tLiProfile => _t('Profile', 'Profil');
  String get tLiSent => _t('Invitation sent', 'Invitation envoyée');
  String get tLiAccepted => _t('They accepted', 'Accepté');
  String get tLiNoteCopied => _t('Note copied. Paste it in LinkedIn.', 'Note copiée. Collez-la dans LinkedIn.');
  String get tEngagement => _t('Engagement', 'Participation');
  String get tSiteStats => _t('Website traffic', 'Trafic du site');
  String get tDemos => _t('Demo requests', 'Demandes de démo');
  String get tContact => _t('Contact messages', 'Messages de contact');
  String get tNotifications => _t('Notifications', 'Notifications');
  String get tBillingCheck => _t('Billing check', 'Vérification de la facturation');
  String get tStorage => _t('Storage', 'Stockage');
  String get tPurge => _t('Clear media older than 12 months', 'Effacer les médias de plus de 12 mois');
  String get tPurgePreview => _t('Preview what would be cleared', 'Voir ce qui serait effacé');
  String get tTests => _t('Test email and SMS', 'Tester courriel et SMS');
  String get tTestEmail => _t('Send a test email', 'Envoyer un courriel test');
  String get tTestSms => _t('Send a test SMS', 'Envoyer un SMS test');
  String get tTestTo => _t('To (blank = your alert address)', 'À (vide = votre adresse d’alerte)');
  String get tLeadAdd => _t('Add a lead', 'Ajouter un contact');
  String get tLeadName => _t('Clinic name', 'Nom de la clinique');
  String get tLeadContact => _t('Contact person', 'Personne-ressource');
  String get tLeadCity => _t('City', 'Ville');
  String get tLeadEmail => _t('Email', 'Courriel');
  String get tLeadPhone => _t('Phone', 'Téléphone');
  String get tLeadWebsite => _t('Website', 'Site web');
  String get tLeadLinkedin => _t('LinkedIn', 'LinkedIn');
  String get tLeadNotes => _t('Notes', 'Notes');
  String get tLeadStatus => _t('Status', 'Statut');
  String get tLeadProfession => _t('Profession', 'Profession');
  String get tLeadLang => _t('Language', 'Langue');
  String get tLeadNext => _t('Next follow-up', 'Prochain suivi');
  String get tLeadLast => _t('Last contact', 'Dernier contact');
  String get tLeadOpener => _t('Write an opening line', "Écrire une phrase d'accroche");
  String get tLeadApollo => _t('What Apollo sent', "Ce qu'Apollo a envoyé");
  String get tLeadApolloOff => _t('Apollo is not connected on the server.', "Apollo n'est pas connecté sur le serveur.");
  String get tLeadSearch => _t('Search leads', 'Chercher un contact');
  String get tAll => _t('All', 'Tous');
  // Booking software detected from each clinic's website (owner outreach).
  String get tSwNone => _t('None found', 'Aucun trouvé');
  String get tSwAny => _t('Any software', 'Tout logiciel');
  String get tSwFilter => _t('Filter by booking software', 'Filtrer par logiciel de rendez-vous');
  String get tSwUnchecked => _t('Not checked', 'Non vérifié');
  String tSwDetect(int n) => _t('Detect booking software ($n)', 'Détecter le logiciel de rendez-vous ($n)');
  String get tSwRecheck => _t('Check all again', 'Tout revérifier');
  String tSwChecking(int done, int total) =>
      _t('Checking websites${total > 0 ? ' $done / $total' : ''}…', 'Vérification des sites${total > 0 ? ' $done / $total' : ''}…');
  String tSwDone(int found, int total) =>
      _t('Booking software found for $found / $total clinics checked.', 'Logiciel de rendez-vous trouvé pour $found / $total cliniques vérifiées.');
  String tOutreachStatus(String k) {
    const en = {
      'to_contact': 'To contact', 'emailed': 'Emailed', 'followup1': 'Follow-up 1',
      'followup2': 'Follow-up 2', 'replied': 'Replied', 'trial': 'Trial',
      'customer': 'Customer', 'not_interested': 'Not interested',
    };
    const fr = {
      'to_contact': 'À contacter', 'emailed': 'Courriel envoyé', 'followup1': 'Relance 1',
      'followup2': 'Relance 2', 'replied': 'A répondu', 'trial': 'Essai',
      'customer': 'Client', 'not_interested': 'Pas intéressé',
    };
    return (isFr ? fr : en)[k] ?? k;
  }

  String tOutreachProfession(String k) {
    const en = {
      'physio': 'Physiotherapy', 'psycho': 'Psychotherapy', 'kinesio': 'Kinesiology',
      'osteo': 'Osteopathy', 'occupational': 'Occupational therapy', 'speech': 'Speech therapy',
      'nutrition': 'Nutrition', 'neuropsych': 'Neuropsychology', 'sports': 'Sports',
      'school': 'School', 'fitness': 'Fitness', 'other': 'Other',
    };
    const fr = {
      'physio': 'Physiothérapie', 'psycho': 'Psychothérapie', 'kinesio': 'Kinésiologie',
      'osteo': 'Ostéopathie', 'occupational': 'Ergothérapie', 'speech': 'Orthophonie',
      'nutrition': 'Nutrition', 'neuropsych': 'Neuropsychologie', 'sports': 'Sport',
      'school': 'École', 'fitness': 'Mise en forme', 'other': 'Autre',
    };
    return (isFr ? fr : en)[k] ?? k;
  }
}

/// Booking software with calendar steps, in the website's order ('' = other).
const Map<String, String> tCalSoftware = {
  'jane': 'Jane',
  'cliniko': 'Cliniko',
  'gorendezvous': 'GOrendezvous',
  'simplepractice': 'SimplePractice',
  'practicebetter': 'Practice Better',
  'zanda': 'Zanda (Power Diary)',
  'owl': 'Owl Practice',
  'google': 'Google Calendar',
  'outlook': 'Outlook',
  'other': '',
};
