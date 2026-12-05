import 'dart:ui' show PlatformDispatcher;

import 'field_words.dart';

/// Language the patient app is shown in. English and Quebec French.
enum AppLang { en, fr }

/// Default to the device/browser language when we haven't stored a choice yet.
AppLang detectInitialLang() {
  final code = PlatformDispatcher.instance.locale.languageCode.toLowerCase();
  return code == 'fr' ? AppLang.fr : AppLang.en;
}

String langCode(AppLang l) => l == AppLang.fr ? 'fr' : 'en';
AppLang langFromCode(String? c) => c == 'fr' ? AppLang.fr : AppLang.en;

/// All user-facing patient-app strings, in both languages. `_(en, fr)` picks
/// the right one for the current language. French uses "vous" throughout, in plain
/// everyday words, the same as betweenpsych.com.
class S {
  const S(this.lang);
  final AppLang lang;

  bool get isFr => lang == AppLang.fr;
  String _(String en, String fr) => isFr ? fr : en;

  /// The signed-in professional's field (therapy, physio, sports…), set by
  /// ProState, so the professional side uses that field's words for people
  /// (client, patient, player, member, student), like the website.
  static String? proField;

  /// [t] with "patient"/"client" in the professional's field's word.
  String fieldWord(String t) => fieldNoun(t, proField, isFr);

  // Shared
  String get logIn => _('Log in', 'Connexion');
  String get continueBtn => _('Continue', 'Continuer');
  String get cancel => _('Cancel', 'Annuler');
  String get done => _('Done', 'Terminé');
  String get close => _('Close', 'Fermer');
  String get email => _('Email', 'Courriel');
  String get password => _('Password', 'Mot de passe');
  String get offlineError => _(
      'Couldn\'t reach Between right now. Check your connection and try again.',
      'Impossible de joindre Between pour le moment. Vérifiez votre connexion et réessayez.');
  String get crisisFooter => _(
      'Between is not a crisis service. If you\'re in immediate danger or thinking about suicide, call or text 988, or call 911.',
      'Between n\'est pas un service de crise. Si vous êtes en danger immédiat ou pensez au suicide, appelez ou textez le 988, ou composez le 911.');
  // Standing support strip for self-serve individuals (no clinician notified).
  String get supportTitle => _("You're not on your own", "De l'aide est là pour vous");
  String get supportText988 => _('Text 988', 'Texter 988');
  String get supportCall988 => _('Call 988', 'Appeler 988');
  String get supportEmergency => _('Emergency 911', 'Urgence 911');

  // Physical / "muscle" disciplines lead with a medical-emergency message and
  // keep a crisis line as a safety net (mirrors the website).
  String get crisisFooterPhysical => _(
      'Between is not a crisis or medical service. If you\'re in severe pain, injured, or it\'s a medical emergency, call 911 or seek urgent care. If you\'re in distress or thinking about harming yourself, call or text 988.',
      'Between n\'est pas un service de crise ni médical. Si vous avez une douleur intense, une blessure ou une urgence médicale, composez le 911 ou consultez sans tarder. Si vous êtes en détresse ou pensez à vous faire du mal, appelez ou textez le 988.');

  // Nutrition: physical-style emergency copy, but about feeling unwell
  // rather than pain or injury.
  String get crisisFooterNutrition => _(
      'Between is not a crisis or medical service. If you feel unwell or it\'s a medical emergency, call 911 or seek urgent care. If you\'re in distress or thinking about harming yourself, call or text 988.',
      'Between n\'est pas un service de crise ni médical. Si vous vous sentez mal ou en cas d\'urgence médicale, composez le 911 ou consultez sans tarder. Si vous êtes en détresse ou pensez à vous faire du mal, appelez ou textez le 988.');

  // Documents (intake paperwork the patient shares, reviewed by AI)
  String get documentsTitle => _('Documents', 'Documents');
  String get documentsTooltip => _('My documents', 'Mes documents');
  String get documentsIntro => _(
      'Documents your clinician has shared with you. Only your clinician can add documents.',
      'Les documents que la personne qui vous suit a partagés avec vous. Elle seule peut ajouter des documents.');
  String get documentsEmpty =>
      _('No documents yet.', 'Aucun document pour l\'instant.');
  String get addDocument => _('Add a document', 'Ajouter un document');
  String get documentUploading => _('Uploading…', 'Téléversement…');
  String get documentReviewing =>
      _('Reviewing the document…', 'Analyse du document…');
  String get documentAdded => _('Document shared.', 'Document partagé.');
  String get documentReviewOff => _(
      'Turn on AI summaries to have Between review documents.',
      'Activez les résumés IA pour que Between examine les documents.');
  String get documentReviewError => _(
      'Between couldn\'t read this one.', 'Between n\'a pas pu lire celui-ci.');
  String get documentReviewPending => _('Reviewing…', 'Analyse en cours…');
  String get documentSharedByYou => _('Shared by you', 'Partagé par vous');
  String get documentAddedByClinician =>
      _('Added by your clinician', 'Ajouté par la personne qui vous suit');
  String get deleteDocumentConfirm =>
      _('Delete this document?', 'Supprimer ce document ?');
  String get deleteAction => _('Delete', 'Supprimer');

  // Welcome
  String get welcomeTagline => _(
      'A quiet place to check in on how you\'re\nreally doing: on your own, or with a pro.',
      'Un endroit tranquille pour faire le point sur\ncomment vous allez vraiment, par vous-même ou avec un pro.');
  String get startOnYourOwn => _('Start on your own', 'Commencer par vous-même');
  String get howItWorks => _('How it works', 'Comment ça marche');
  String get stepCheckTitle => _('Check in, your way', 'Faites le point, à votre façon');
  String get stepCheckBody => _(
      'A quick note, a voice memo, or a few taps, whenever something comes up.',
      'Une note rapide, un mémo vocal ou quelques touches, quand quelque chose survient.');
  String get stepPatternsTitle => _('See your patterns', 'Voyez vos tendances');
  String get stepPatternsBody => _(
      'Your mood and themes take shape over time, so you can spot what helps.',
      'Votre humeur et vos thèmes se dessinent avec le temps, pour repérer ce qui aide.');
  String get stepShareTitle => _('On your own, or with a pro', 'Seul, ou avec un pro');
  String get stepShareBody => _(
      'Keep it private, or share it with a professional who\'s helping you.',
      'Gardez-le privé, ou partagez-le avec la personne qui vous accompagne.');
  // Before sign-in the field isn't known yet, so these stay neutral.
  String get haveInvite =>
      _('I have an invite code', 'J\'ai un code d\'invitation');

  // Feature highlights (mirrors betweenpsych.com)
  String get featuresHead => _('What you get', 'Ce que vous obtenez');
  String get featCheckTitle => _('Check in in seconds', 'Un suivi en quelques secondes');
  String get featCheckBody => _(
      'A few words or a voice memo, the moment something comes up. No forms, no appointment.',
      'Quelques mots ou un mémo vocal, dès que quelque chose survient. Sans formulaire, sans rendez-vous.');
  String get featTrendsTitle => _('See your own trends', 'Voyez vos tendances');
  String get featTrendsBody => _(
      'Your mood and themes take shape over time, so a rough stretch, or real progress, is something you can see.',
      'Votre humeur et vos thèmes se dessinent avec le temps : une mauvaise passe, ou un vrai progrès, devient visible.');
  String get featPrivacyTitle => _('Private by default', 'Privé par défaut');
  String get featPrivacyBody => _(
      'Your entries are yours. AI analysis is opt-in, and you can export or delete your data anytime.',
      'Vos entrées vous appartiennent. L\'analyse par IA est optionnelle, et vous pouvez exporter ou supprimer vos données à tout moment.');
  String get featRemindersTitle => _('Gentle reminders', 'Rappels en douceur');
  String get featRemindersBody => _(
      'An optional nudge on your own schedule. Nothing nagging, just a quiet prompt to check in.',
      'Un rappel optionnel selon votre horaire. Rien d\'insistant, juste une invitation discrète à faire le point.');
  String get featCrisisTitle => _('Help is one tap away', 'De l\'aide à un geste');
  String get featCrisisBody => _(
      'Crisis resources are always one tap away. Between isn\'t a crisis service, and it never leaves you without one.',
      'Les ressources de crise sont toujours à portée. Between n\'est pas un service de crise, et ne vous laisse jamais sans ressource.');
  String get trustLine => _(
      'Built with Canadian privacy law in mind: PIPEDA and Quebec\'s Law 25.',
      'Conçu dans le respect des lois canadiennes sur la vie privée : LPRPDE et la Loi 25 du Québec.');

  // About / Why Between
  String get aboutTitle => _('Why Between', 'Pourquoi Between');
  String get learnMore => _('Learn more about Between', 'En savoir plus sur Between');
  String get faqHead => _('Common questions', 'Questions fréquentes');

  // Plans / Premium (purchased on the website)
  String get seePlans => _('See Premium plans', 'Voir les forfaits Premium');
  String get goPremium => _('Go Premium', 'Passer à Premium');
  String get plansTitle => _('Plans', 'Forfaits');
  // Personalize (Premium individuals)
  String get personalize => _('Personalize', 'Personnaliser');
  String get personalizeLede => _(
      'Pick your colour and choose what shows on your page. This follows you to the website.',
      'Choisissez votre couleur et ce qui s’affiche sur votre page. Ça vous suit sur le site web.');
  String get personalizeLocked => _(
      'With Premium you can pick your colour and choose what shows on your page.',
      'Avec Premium, vous pouvez choisir votre couleur et ce qui s’affiche sur votre page.');
  String get colourLabel => _('Colour', 'Couleur');
  String get onMyPage => _('On my page', 'Sur ma page');
  String get showStreak => _('Show my check-in days', 'Afficher mes jours de suivi');
  String get showReflection =>
      _('Show the weekly reflection', 'Afficher le bilan de la semaine');
  String get showGoals => _('Show my goals', 'Afficher mes objectifs');
  String get seePremium => _('See Premium', 'Voir Premium');
  // iPhone build: Premium features are named, never sold (App Store rule 3.1.1).
  String get premiumFeatureNote =>
      _('This is part of Premium.', 'Cette option fait partie de Premium.');
  String get saveBtn => _('Save', 'Enregistrer');
  String get savedLabel => _('Saved', 'Enregistré');
  String accentName(String k) {
    switch (k) {
      case 'teal': return _('Teal', 'Sarcelle');
      case 'green': return _('Green', 'Vert');
      case 'plum': return _('Plum', 'Prune');
      case 'berry': return _('Berry', 'Petits fruits');
      case 'clay': return _('Clay', 'Terre cuite');
      case 'slate': return _('Slate', 'Ardoise');
      case 'indigo': return _('Indigo', 'Indigo');
      default: return _('Blue', 'Bleu');
    }
  }
  String get plansHeroTitle => _('Go deeper with Premium', 'Allez plus loin avec Premium');
  String get plansHeroBody => _(
      'Start free. Upgrade anytime for unlimited check-ins, guided journaling and the full picture of your patterns.',
      'Commencez gratuitement. Passez à la version supérieure quand vous voulez pour des suivis illimités, du journal guidé et le portrait complet de vos tendances.');
  String get planFreeTier => _('Free', 'Gratuit');
  String get planFreeName => _('Use it on your own', 'Utilisez-le par vous-même');
  String get planPersonalTier => _('Personal', 'Personnel');
  String get planPersonalName => _('Check in for yourself', 'Faites un suivi pour vous');
  String get planPremiumTier => _('Premium', 'Premium');
  String get planPremiumName => _('Journaling with more depth', 'Un journal plus approfondi');
  String get perMonthCad => _('CAD / month', 'CAD / mois');
  String get trial3 => _('3-day free trial', 'Essai gratuit de 3 jours');
  String get annualNote => _(
      'Paid yearly, it\'s even less: about \$9.99/mo on Personal and \$19.99/mo on Premium.',
      'Payé à l\'année, c\'est encore moins : environ 9,99 \$/mois sur Personnel et 19,99 \$/mois sur Premium.');
  String get subscribeOnWeb => _('Choose a plan on betweenpsych.com', 'Choisir un forfait sur betweenpsych.com');
  // Cancelling a paid plan, right in the app.
  String get subActive => _('Your subscription is active.', 'Votre abonnement est actif.');
  String get subCanceling => _(
      'Your subscription ends at the end of your billing period. You keep access until then.',
      "Votre abonnement prend fin à la fin de votre période de facturation. Vous gardez l'accès jusque-là.");
  String get cancelSubscription => _('Cancel subscription', "Annuler l'abonnement");
  String get keepSubscription => _('Keep my subscription', 'Conserver mon abonnement');
  String get cancelSubTitle => _('Cancel your subscription?', 'Annuler votre abonnement?');
  String get cancelSubBody => _(
      'You keep access until the end of your current billing period, and you will not be charged again.',
      'Vous gardez l\'accès jusqu\'à la fin de votre période de facturation en cours, et rien ne vous sera plus facturé.');
  String get subLapsed => _('Your last payment did not go through.',
      "Votre dernier paiement n'a pas été accepté.");
  String get cancelSubBodyLapsed => _(
      'Your subscription ends now and you will not be charged again.',
      'Votre abonnement prend fin maintenant et rien ne vous sera plus facturé.');
  String get managedOnWeb => _(
      'Plans are set up on the website. You\'ll finish securely in your browser, then sign in here with the same email.',
      'Les forfaits se configurent sur le site web. Vous terminerez en toute sécurité dans votre navigateur, puis vous vous connecterez ici avec le même courriel.');
  String get currentPlanFree => _('You\'re on the free plan', 'Vous êtes sur le forfait gratuit');
  String get currentPlanPremium => _('You\'re on Premium. Thank you!', 'Vous êtes sur Premium, merci!');
  String get planStatusLabel => _('Your plan', 'Votre forfait');
  // Plan feature bullets
  List<String> get personalBullets => isFr
      ? const [
          'Jusqu\'à 5 suivis par semaine, par voix ou texte',
          'Vos propres tendances d\'humeur et de thèmes',
          'Privé par défaut, l\'IA est optionnelle',
          'Ressources de crise toujours à portée',
          'Supprimez vos données quand vous voulez',
        ]
      : const [
          'Up to 5 check-ins a week, by voice or text',
          'Your own mood & theme trends',
          'Private by default, AI is opt-in',
          'Crisis resources always one tap away',
          'Delete your data anytime',
        ];
  List<String> get premiumBullets => isFr
      ? const [
          'Suivis illimités, sans limite hebdomadaire',
          'Journal guidé : gratitude, stress, sommeil et réussites',
          'Une réflexion hebdomadaire sur vos tendances',
          'Joignez une photo à n\'importe quelle entrée',
          'La vue des statistiques avancées',
          'Soutien prioritaire par courriel',
        ]
      : const [
          'Unlimited check-ins, no weekly limit',
          'Guided journaling packs for gratitude, stress, sleep and wins',
          'A weekly reflection on your patterns',
          'Attach a photo to any entry',
          'The full advanced-stats view',
          'Priority email support',
        ];

  // Solo (self-serve) signup
  String get soloTitle => _('Create your account', 'Créez votre compte');
  String get soloIntro => _(
      'Use Between on your own to check in on how you\'re doing and watch your own patterns over time. It\'s free to start.',
      'Utilisez Between par vous-même pour faire le point et suivre vos tendances au fil du temps. C\'est gratuit pour commencer.');
  String get yourName => _('Your name', 'Votre nom');
  String get ageConfirm => _(
      'I\'m 18 or older, or a parent or guardian agrees to my using Between.',
      'J\'ai 18 ans ou plus, ou un parent ou tuteur accepte que j\'utilise Between.');
  String get pleaseConfirmAge => _(
      'Please confirm the box above to continue.',
      'Confirme la case ci-dessus pour continuer.');
  String get fillNameEmailPassword => _(
      'Please fill in your name, email, and password.',
      'Entrez votre nom, votre courriel et votre mot de passe.');
  String get createAccount => _('Create account', 'Créer le compte');
  String get languageLabel => _('Language', 'Langue');

  // Login
  String get welcomeBack => _('Welcome back', 'Bon retour');
  String get signingIn => _('Signing in…', 'Connexion…');
  String get forgotPassword => _('Forgot your password?', 'Mot de passe oublié?');
  String get forgotPasswordBody => _(
      'Ask the professional who invited you to reset your app access. They can do it from their dashboard in a few seconds. You\'ll get a new invite code, and setting up again keeps all your history.',
      'Demandez à la personne qui vous a envoyé l\'invitation de réinitialiser votre accès. Elle peut le faire depuis son tableau de bord en quelques secondes. Vous recevrez un nouveau code d\'invitation, et tout votre historique est conservé.');
  String get gotIt => _('Got it', 'Compris');
  String get forgotPasswordSelf => _(
      'Signed up on your own with an email? Type it in the email field above, then tap "Email me a link".',
      'Vous vous êtes inscrit·e vous-même avec un courriel? Entrez-le dans le champ courriel ci-dessus, puis touchez « M’envoyer un lien ».');
  String get forgotPasswordSend => _('Email me a link', 'M’envoyer un lien');
  String get forgotPasswordNeedEmail => _(
      'Type your email in the email field first.',
      'Entrez d’abord votre courriel dans le champ courriel.');
  String get forgotPasswordSent => _(
      'If that email has an account, a reset link is on its way.',
      'Si ce courriel a un compte, un lien de réinitialisation est en route.');
  String get enterEmailPassword =>
      _('Enter your email and password.', 'Entrez votre courriel et votre mot de passe.');

  // Invite / set up account
  String get setUpAccount => _('Set up your account', 'Créez votre compte');
  String get inviteIntro => _(
      'The professional who invited you gave you a short invite code. Enter it here with the email and password you\'d like to use.',
      'Vous avez reçu un court code d\'invitation de la personne qui vous suit. Entrez-le ici avec le courriel et le mot de passe que vous voulez utiliser.');
  String get inviteCode => _('Invite code', 'Code d\'invitation');
  String get choosePassword => _('Choose a password', 'Choisissez un mot de passe');
  String get atLeast10 => _('At least 10 characters', 'Au moins 10 caractères');
  String get fillAllThree =>
      _('Please fill in all three fields.', 'Remplissez les trois champs, s\'il vous plaît.');
  String get passwordTooShort => _(
      'Your password needs to be at least 10 characters.',
      'Votre mot de passe doit contenir au moins 10 caractères.');
  String get settingUp => _('Setting up…', 'Création…');

  // Consent
  String consentTitle(String name) => _(
      'Before you start, $name, here\'s how Between uses your check-ins.',
      'Avant de commencer, $name, comment Between utilise vos suivis.');
  // providerKey: who reads the check-ins (null = on their own).
  String consentBullet1(String? providerKey) => providerKey == null
      ? _('Your check-ins stay private to you. No one else sees them.',
          'Vos suivis restent privés. Personne d\'autre ne les voit.')
      : _('Your check-ins are shared with your ${_providerEn[providerKey] ?? 'provider'} as short summaries, not always the raw recording.',
          'Vos suivis sont partagés avec votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} sous forme de courts résumés, pas toujours l\'enregistrement brut.');
  String get consentBullet2 => _(
      'If you turn on AI summaries below, an AI model analyzes what you send to write the summary and to find patterns over time (mood, themes, timing). Under Quebec\'s privacy law (Law 25), this counts as "profiling" of your health information.',
      'Si vous activez les résumés par IA ci-dessous, un modèle d\'IA analyse ce que vous envoyez pour rédiger le résumé et repérer des tendances dans le temps (humeur, thèmes, moments). Selon la loi québécoise sur la vie privée (loi 25), cela constitue du « profilage » de vos renseignements de santé.');
  String consentBullet3(String? providerKey) => providerKey == null
      ? _('You can leave it off and still check in. Your entries are saved exactly as you wrote them, with no AI analysis.',
          'Vous pouvez le laisser désactivé et faire quand même vos suivis. Ils sont enregistrés exactement comme vous les avez écrits, sans analyse par IA.')
      : _('You can leave it off and still send check-ins. They\'ll go to your ${_providerEn[providerKey] ?? 'provider'} exactly as you wrote them, with no AI analysis.',
          'Vous pouvez le laisser désactivé et envoyer quand même vos suivis. Ils iront à votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} exactement comme vous les avez écrites, sans analyse par IA.');
  String get consentBullet4 => _(
      'You can see everything the app has on file about you at any time, change this choice, and ask for your history to be deleted.',
      'Vous pouvez voir en tout temps tout ce que l\'application conserve à votre sujet, changer ce choix et demander la suppression de votre historique.');
  String get aiSummariesTrends => _('AI summaries & trends', 'Résumés par IA et tendances');
  String get offByDefault =>
      _('Off by default. Your choice, changeable anytime.', 'Désactivé par défaut. Votre choix, modifiable en tout temps.');
  String get consentCrisis => _(
      'Between is not a crisis or emergency service. If you\'re in immediate danger or thinking about suicide, call or text 988 (Suicide Crisis Helpline) or call 911. Don\'t wait on this app.',
      'Between n\'est pas un service de crise ou d\'urgence. Si vous êtes en danger immédiat ou pensez au suicide, appelez ou textez le 988 (Ligne d\'aide en cas de crise suicidaire) ou composez le 911. N\'attendez pas après cette application.');
  String get consentAgree => _(
      'I understand how my check-ins are used and processed, and I consent to that use as described above.',
      'Je comprends comment mes suivis sont utilisés et traités, et je consens à cette utilisation telle que décrite ci-dessus.');
  String get saving => _('Saving…', 'Enregistrement…');

  // Home / check-in
  String get myHistory => _('My history', 'Mon historique');
  String get myDataSettings => _('My data & settings', 'Mes données et paramètres');
  String hi(String name) => _('Hi $name.', 'Bonjour $name.');
  // Check-in habit chip: days with a check-in in the last 7 (not a streak).
  String streakUnit(int s) => _('of the last 7 days', 'des 7 derniers jours');
  String streakNote(int s) {
    if (s >= 7) return _('every day this week: well done', 'tous les jours cette semaine : bravo');
    if (s >= 5) return _('a strong week', 'une belle semaine');
    if (s >= 3) return _('building a habit', "une habitude qui s'installe");
    return _('every check-in counts', 'chaque suivi compte');
  }
  // Intentions / goals (self-serve individuals)
  String get goalsTitle => _('Your intentions', 'Vos intentions');
  String get goalsSub => _(
      'One or two things you want to keep in focus. Private to you.',
      'Une ou deux choses que vous voulez garder en tête. Privé, juste pour vous.');
  String get goalHint1 =>
      _('e.g. Wind down by 11pm', 'p. ex. Décrocher avant 23 h');
  String get goalHint2 =>
      _('e.g. Notice the small wins', 'p. ex. Remarquer les petites victoires');
  String get goalsEdit => _('Edit', 'Modifier');
  String get goalsSave => _('Save', 'Enregistrer');
  String get goalsError => _(
      'Could not save your intentions.', "Impossible d'enregistrer vos intentions.");
  // Bring-to-a-pro summary
  String get shareWithPro =>
      _('Share a summary with a professional', 'Partager un résumé avec une professionnelle ou un professionnel');
  // Print: the person's own check-ins as a PDF, through the phone's print sheet.
  String get printBtn => _('Print', 'Imprimer');
  String get printTitle => _('My check-ins', 'Mes suivis');
  String get printedOn => _('Printed on', 'Imprimé le');
  String get printCheckIns => _('CHECK-INS', 'SUIVIS');
  String get printPrivate => _('Private: printed from your Between account.',
      'Privé : imprimé depuis votre compte Between.');
  String get printFailed => _('Could not open printing. Please try again.',
      'Impossible d\'ouvrir l\'impression. Veuillez réessayer.');
  String get proCopied => _(
      'Summary copied: paste it into an email or notes for your professional.',
      'Résumé copié : collez-le dans un courriel ou des notes pour la personne qui vous suit.');
  // Patterns (automatic insight callouts)
  String get patternsTitle => _('Patterns worth noticing', 'Tendances à remarquer');
  String get patternsFoot => _(
      'Noticed from your own check-ins, something to reflect on, not a diagnosis.',
      'Observé à partir de vos propres suivis, une piste de réflexion, pas un diagnostic.');
  String patternWeekday(String day) => _(
      '${day}s tend to be lower-mood days for you.',
      "Le $day est souvent une journée d'humeur plus basse.");
  String patternTheme(String tag) => _(
      'Check-ins about $tag tend to land on lower days.',
      'Les suivis au sujet de $tag arrivent souvent lors de journées plus difficiles.');
  // The same three callouts for accounts that rate pain, not mood.
  String patternWeekdayPain(String day) => _(
      '${day}s tend to be higher-pain days for you.',
      'Le $day est souvent une journée où la douleur est plus forte.');
  String patternThemePain(String tag) => _(
      'Check-ins about $tag tend to land on higher-pain days.',
      'Les suivis au sujet de $tag arrivent souvent lors de journées où la douleur est plus forte.');
  String get patternPainDown => _('Your pain is down from last week.',
      'Votre douleur est en baisse par rapport à la semaine dernière.');
  String get patternPainUp => _(
      'Your pain is up from last week. Be gentle with yourself.',
      'Votre douleur est en hausse par rapport à la semaine dernière. Soyez indulgent envers vous-même.');
  String get patternUp => _('Your mood is up from last week.',
      'Votre humeur est en hausse par rapport à la semaine dernière.');
  String get patternDown => _(
      'Your mood is down from last week. Be gentle with yourself.',
      'Votre humeur est en baisse par rapport à la semaine dernière. Soyez indulgent envers vous-même.');
  String get howAreThings =>
      _('How are things right now? Take your time.', 'Comment ça va, maintenant? Prenez votre temps.');
  String get tellItHint => _('Tell it like it happened…', 'Racontez comme ça s\'est passé…');
  String get recordVoice => _('Record a voice memo', 'Enregistrer une note vocale');
  String get stopRecording => _('Stop recording', 'Arrêter l\'enregistrement');
  String recordingElapsed(String t) =>
      _('Recording… $t: tap to stop', 'Enregistrement… $t : touche pour arrêter');
  String voiceAttached(String t) =>
      _('Voice memo attached ($t)', 'Note vocale jointe ($t)');
  String get orRecord => _(
      'Or record a voice memo, whichever is easier right now.',
      'Ou enregistrez une note vocale. Ce qui est le plus simple pour vous.');
  String get micOff => _(
      'Microphone access is off. You can type instead, or allow it in settings.',
      'L\'accès au micro est désactivé. Vous pouvez écrire à la place, ou l\'autoriser dans les réglages.');
  // ---- Professional side (therapists, physios, coaches…) ----
  String get proEntry => _('Are you a professional? Sign in to your dashboard',
      'Vous travaillez avec des clients? Connectez-vous à votre tableau de bord');
  String get proSignInTitle => _('Professional sign-in', 'Connexion professionnelle');
  String get proSignInLead => _(
      'Use the email and password of your Between account (the one you made on betweenpsych.com).',
      'Utilisez le courriel et le mot de passe de votre compte Between (celui créé sur betweenpsych.com).');
  String get proNoAccount => _('No account yet? Create one on betweenpsych.com.',
      'Pas encore de compte? Créez-en un sur betweenpsych.com.');
  String get proCode => _('Code from your authenticator app', 'Code de votre application d\'authentification');
  String get proCodeLead => _('Two-step sign-in is on for this account. Enter the 6-digit code.',
      'La connexion en deux étapes est activée pour ce compte. Entrez le code à 6 chiffres.');
  String get proVerify => _('Verify', 'Vérifier');
  String get proUseBackup => _('Lost your phone? Use a backup code', 'Téléphone perdu? Utilisez un code de secours');
  String get proBackupCode => _('Backup code (like k7m2p-x9qtr)', 'Code de secours (comme k7m2p-x9qtr)');
  String proBackupUsed(int left) => _(
      'You signed in with a backup code ($left left). If you lost your phone: Settings → Two-step sign-in, turn it off with another backup code, then on again with your new phone.',
      'Vous vous êtes connecté·e avec un code de secours (il en reste $left). Si vous avez perdu votre téléphone : Paramètres → Connexion en deux étapes, désactivez-la avec un autre code de secours, puis réactivez-la avec votre nouveau téléphone.');
  String get proCaseload => caseloadTitle(proField, isFr);
  String proHello(String n) {
    final h = DateTime.now().hour;
    final g = h < 5
        ? _('Good evening', 'Bonsoir')
        : h < 12
            ? _('Good morning', 'Bonjour')
            : h < 18
                ? _('Good afternoon', 'Bon après-midi')
                : _('Good evening', 'Bonsoir');
    return n.isEmpty ? g : '$g, $n';
  }
  String proBrief(int newN, int people, String? first) {
    final news = newN == 0
        ? ''
        : _('$newN new check-in${newN == 1 ? '' : 's'} from $people ${people == 1 ? 'person' : 'people'} since you last looked.',
            '$newN ${newN == 1 ? 'nouveau suivi' : 'nouveaux suivis'} de $people ${people == 1 ? 'personne' : 'personnes'} depuis votre dernière visite.');
    final flag = first == null
        ? ''
        : _('$first may need you first.', '$first pourrait avoir besoin de vous en premier.');
    if (news.isEmpty && flag.isEmpty) {
      return _('All quiet: nothing new since you last looked.',
          'Tout est calme : rien de nouveau depuis votre dernière visite.');
    }
    return [news, flag].where((x) => x.isNotEmpty).join(' ');
  }
  String get proSearch => _('Search by name', 'Rechercher par nom');
  String get proNeedsYou => _('Needs you', 'A besoin de vous');
  String get proNew => _('New check-ins', 'Nouveaux suivis');
  String get proAll => _('Everyone', 'Tout le monde');
  String get proLeft => _('No longer seeing', 'Suivi terminé');
  String get proEmpty => _('No one ${caseloadPhrase(proField, false)} yet. Add someone: a first name is all you need.',
      'Personne ${caseloadPhrase(proField, true)} pour l\'instant. Ajoutez une personne : un prénom suffit.');
  String get proNoMatch => _('No one matches that name.', 'Personne ne correspond à ce nom.');
  String get proAdd => _(fieldWord('Add a client'), 'Ajouter une personne');
  String get proAddHint => _('First name or initials', 'Prénom ou initiales');
  String get proAddBtn => _('Add', 'Ajouter');
  String proAdded(String n) => _('$n is ${caseloadPhrase(proField, false)}', '$n est ${caseloadPhrase(proField, true)}');
  String get proInviteLead => _('Share this one-time code. They enter it in the Between app or on the website to join.',
      'Partagez ce code à usage unique. La personne l\'entre dans l\'app Between ou sur le site pour se joindre.');
  String get proCopyCode => _('Copy code', 'Copier le code');
  String get proCodeCopied => _('Copied', 'Copié');
  String get proInvited => _('Invited, not joined yet', 'Invitation envoyée, pas encore jointe');
  String get proNoCheckIns => _('No check-ins yet', 'Aucun suivi pour l\'instant');
  String proLast(String when) => _('Last check-in $when', 'Dernier suivi $when');
  String proNewN(int n) => _(n == 1 ? '1 new' : '$n new', n == 1 ? '1 nouveau' : '$n nouveaux');
  String proMood(int m) => _('Mood $m/10', 'Humeur $m/10');
  /// After a score Between estimated (the person didn't set it), as on the website.
  String est(bool inferred) => inferred ? _(' · AI est.', ' · est. IA') : '';
  String get proFlagged => _('Flagged for a possible safety concern', 'Signalé pour une préoccupation possible de sécurité');
  String get proVoice => _('Voice memo', 'Note vocale');
  String get proNoteTitle => _('Your private note', 'Votre note privée');
  String get proNoteHint => _('What matters for this person, what to follow up on', 'Ce qui compte pour cette personne, quoi suivre');
  String get proSaveNote => _('Save note', 'Enregistrer la note');
  String get proNoteSaved => _('Note saved', 'Note enregistrée');
  String get proNextSession => _('Next session', 'Prochaine séance');
  String get proMoreOnWeb => _('Session recording, billing and import/export are on the website.',
      'L\'enregistrement de séance, la facturation et l\'import/export sont sur le site.');
  String get proOpenWebsite => _('Open the full dashboard', 'Ouvrir le tableau de bord complet');
  String get proMessages => _('Messages', 'Messages');
  String get proMessage => _('Message', 'Message');
  String get proMessageHint => _('Write a message…', 'Écrivez un message…');
  String get proSend => _('Send', 'Envoyer');
  String get proNoMessages => _('No messages yet. When you write, they get an email saying so, never the message itself.',
      'Aucun message pour l\'instant. La personne reçoit un courriel l\'avisant, jamais le message lui-même.');
  String get proNotJoinedMsg => _('They haven\'t joined yet: they\'ll see your message once they do.',
      'Cette personne ne s\'est pas encore jointe : elle verra votre message à son arrivée.');
  String get proSeen => _('Seen', 'Lu');
  String get proNotCrisis => _('Messages are not for emergencies. Between is not a crisis service.',
      'Les messages ne servent pas aux urgences. Between n\'est pas un service de crise.');
  String get proNeedsNow => _('Needs attention now', 'À contacter dès que possible');
  String get proDoingOkay => _('Doing okay', 'Ça va');
  String get proDoingWell => _('Doing well', 'Va bien');
  String get proReplied => _('Replied', 'A répondu');
  String proPain(int m) => _('Pain $m/10', 'Douleur $m/10');
  String get proNoNext => _('not set', 'non fixée');
  String get proSetNext => _('Set', 'Fixer');
  String get proChangeNext => _('Change', 'Modifier');
  String get proClearNext => _('Clear', 'Effacer');
  String get proTourMenuItem => _('Walkthrough', 'Visite guidée');
  String get proTourHiTitle => _('${caseloadTitle(proField, false)}, in your pocket', '${caseloadTitle(proField, true)}, dans votre poche');
  String get proTourHiBody => _('A 30-second tour of the professional side. You can skip anytime.',
      'Une visite de 30 secondes du côté professionnel. Vous pouvez passer en tout temps.');
  String get proTourDayTitle => _('Your day at a glance', 'Votre journée en un coup d\'œil');
  String get proTourDayBody => _('What came in since you last looked, and who may need you first.',
      'Ce qui est arrivé depuis votre dernière visite, et qui pourrait avoir besoin de vous en premier.');
  String get proTourSortTitle => _('Sorted by how they\'re doing', 'Classé selon leur état');
  String get proTourSortBody => _('Red needs attention now, amber is doing okay, green is doing well. Tap one to see just those people, or search by name.',
      'Rouge : à contacter dès que possible, orange : ça va, vert : va bien. Touchez-en un pour ne voir que ces personnes, ou cherchez par nom.');
  String get proTourOpenTitle => _('Open someone', 'Ouvrez une fiche');
  String get proTourOpenBody => _('Their check-ins, your private note, the next session, Message to write to them, and tools: session prep, progress note, report, program and more. "Replied" means they answered you.',
      'Ses suivis, votre note privée, la prochaine séance, « Écrire » pour lui envoyer un message, et des outils : préparation de séance, note de suivi, rapport, programme et plus. « A répondu » veut dire que la personne vous a répondu.');
  String get proTourInsightsTitle => _('Insights', 'Aperçus');
  String get proTourInsightsBody => _('Who needs you today, safety alerts, a digest of your whole list, outcomes and the time Between saved you.',
      'Qui a besoin de vous aujourd\'hui, les alertes de sécurité, une synthèse de toute votre liste, les résultats et le temps que Between vous a fait gagner.');
  String get proTourAddTitle => _('Add someone', 'Ajoutez une personne');
  String get proTourAddBody => _('A first name is all you need. You get a one-time code to share, and they join from the app or the website.',
      'Un prénom suffit. Vous recevez un code à usage unique à partager, et la personne se joint depuis l\'app ou le site.');
  String get proTourMenuTitle => _('Settings and more', 'Paramètres et plus');
  String get proTourMenuBody => _('Settings (welcome card, calendar link, team, two-step sign-in), this tour, sign out, and the website for session recording, billing and import/export.',
      'Les paramètres (carte de bienvenue, lien de calendrier, équipe, connexion en deux étapes), cette visite, la déconnexion, et le site pour l\'enregistrement de séance, la facturation et l\'import/export.');
  String get proTourDoneTitle => _('You\'re all set', 'C\'est prêt');
  String get proTourDoneBody => _('Pull down on the list anytime to refresh. Nothing pings you: check-ins wait for you.',
      'Tirez la liste vers le bas pour l\'actualiser. Rien ne vous dérange : les suivis vous attendent.');
  String get proSignOut => _('Sign out', 'Se déconnecter');
  String get proSettings => _('Settings', 'Paramètres');
  String get proSettingsAccount => _('Your account', 'Votre compte');
  String get proSettingsLanguage => _('Language', 'Langue');
  String get proSettingsWebHint => _(
      'Billing, two-step sign-in, your team and import or export are on the website.',
      'La facturation, la connexion en deux étapes, votre équipe et l\'import ou l\'export sont sur le site.');
  String get proFieldMenu =>
      _('Viewing Between for…', 'Vous consultez Between pour…');
  String get proFieldOwn => _('My own account', 'Mon propre compte');
  String get proFieldHint => _(
      'Owner only. Your caseload stays the same; the field changes the scale and the website\'s AI tools.',
      'Propriétaire seulement. Vos suivis restent les mêmes; le domaine change l\'échelle et les outils d\'IA du site.');
  String proViewingAs(String f) =>
      _('Viewing as: $f', 'Aperçu : $f');
  String proFieldName(String k) {
    const en = {
      'therapy': 'Psychotherapy', 'physio': 'Physiotherapy',
      'kinesiology': 'Kinesiology', 'osteo': 'Osteopathy',
      'occupational': 'Occupational therapy', 'neuropsych': 'Neuropsychology',
      'speech': 'Speech therapy', 'nutrition': 'Nutrition',
      'sports': 'Sports teams', 'fitness': 'Personal training',
      'schools': 'Schools', 'recovery': 'Recovery programs',
    };
    const fr = {
      'therapy': 'Psychothérapie', 'physio': 'Physiothérapie',
      'kinesiology': 'Kinésiologie', 'osteo': 'Ostéopathie',
      'occupational': 'Ergothérapie', 'neuropsych': 'Neuropsychologie',
      'speech': 'Orthophonie', 'nutrition': 'Nutrition',
      'sports': 'Équipes sportives', 'fitness': 'Entraînement personnel',
      'schools': 'Écoles', 'recovery': 'Programmes de rétablissement',
    };
    return (isFr ? fr : en)[k] ?? k;
  }
  String get proRefresh => _('Refresh', 'Actualiser');
  String get proToday => _('today', 'aujourd\'hui');
  String get proYesterday => _('yesterday', 'hier');
  String proDaysAgo(int d) => _('$d days ago', 'il y a $d jours');
  String seenBy(String? name) => (name == null || name.isEmpty)
      ? _('Seen by your professional', 'Vu par la personne qui vous suit')
      : _('Seen by $name', 'Vu par $name');
  String milestoneTitle(int n) => n == 1
      ? _('Your first check-in', 'Votre premier suivi')
      : n == 5
          ? _('Five check-ins', 'Cinq suivis')
          : n == 10
              ? _('Ten check-ins', 'Dix suivis')
              : _('$n check-ins', '$n suivis');
  String milestoneBody(int n, String? pro) {
    if (n == 1) {
      return (pro == null || pro.isEmpty)
          ? _('That\'s often the hardest one. It\'s saved, just for you.',
              'C\'est souvent le plus difficile. Il est enregistré, juste pour vous.')
          : _('That\'s often the hardest one. $pro will see a short summary before your next session.',
              'C\'est souvent le plus difficile. $pro verra un court résumé avant votre prochaine rencontre.');
    }
    if (n == 5) {
      return _('A real picture of what happens between sessions is starting to form.',
          'Une vraie image de ce qui se passe entre les rencontres commence à se dessiner.');
    }
    if (n == 10) {
      return _('Ten moments you didn\'t have to hold on to alone.',
          'Dix moments que vous n\'avez pas eu à garder pour vous seul·e.');
    }
    return _('Look back at your trends: you\'ve built a real record of your weeks. Take a moment to notice that.',
        'Regardez vos tendances : vous avez bâti un vrai portrait de vos semaines. Prenez un moment pour le reconnaître.');
  }
  String get recordingKeptOnLeave => _(
      'Your recording was kept when you left the app. Send it when you\'re ready, or record more.',
      'Votre enregistrement a été conservé quand vous avez quitté l\'application. Envoyez-le quand vous voulez, ou enregistrez-en plus.');
  String recordFailed(String e) => _(
      'Couldn\'t start recording: you can type instead. ($e)',
      'Impossible de démarrer l\'enregistrement : vous pouvez écrire à la place. ($e)');
  String get saySomething => _(
      'Say a little about what happened. Record, type, or tap a tag.',
      'Dites un mot sur ce qui s\'est passé : enregistrez, écrivez ou touchez une étiquette.');
  String get addMoodTags => _('Add mood & tags (optional)', 'Ajouter humeur et étiquettes (facultatif)');
  String get moodRightNow => _('Mood right now', 'Humeur en ce moment');
  String get moodNotSet => _('Not set', 'Pas choisi');
  String get moodNotSetAi => _(
      'Not set: slide to pick a level, or leave it and Between will estimate it from what you wrote.',
      'Pas choisi : glissez pour choisir un niveau, ou laissez Between l’estimer à partir de ce que vous avez écrit.');
  String get moodNotSetHint => _(
      'Not set: slide to pick a level, or leave it blank.',
      'Pas choisi : glissez pour choisir un niveau, ou laissez vide.');
  String get illSetIt => _('I\'ll set it', 'Je l\'indique');
  String get letBetweenEstimate =>
      _('Let Between estimate', 'Laisser Between estimer');
  String get betweenWillReadMood => _(
      'Between will read your mood from your check-in.',
      'Between estimera votre humeur à partir de votre suivi.');
  // Smart follow-up question after a check-in — mirrors the website.
  String get oneQuickQuestion => _('One quick question', 'Une petite question');
  String get fewWordsOptional =>
      _('A few words is plenty (optional)', 'Quelques mots suffisent (facultatif)');
  String get sendAnswer => _('Send answer', 'Envoyer la réponse');
  String get thanksAnswer => _('Thanks: added to your check-in.',
      'Merci : ajouté à votre suivi.');
  // Home exercise program (assigned by the clinician) — mirrors the website.
  String get homeExercises =>
      _('Your home exercises', 'Vos exercices à domicile');
  // Speech-language: the home practice list (mirrors the website).
  String get homePractice =>
      _('Your home practice', 'Votre pratique à la maison');
  // The same checklist, named for the field (mirrors the website).
  // "Do it now": a practice or exercise with its how-to and a timer.
  String get doItNow => _('Do it now', 'Faire maintenant');
  String get timerStart => _('Start', 'Démarrer');
  String get timerPause => _('Pause', 'Pause');
  String get timerResume => _('Resume', 'Reprendre');
  String get timerReset => _('Reset', 'Réinitialiser');
  String get timeIsUp => _('Time is up', 'Temps écoulé');
  String get doneTickIt => _('Done, tick it off', 'Fait, je le coche');
  String get breatheIn => _('Breathe in', 'Inspirez');
  String get breatheOut => _('Breathe out', 'Expirez');
  // Things to bring up next session.
  String get topicsTitle => _('For your next session', 'Pour votre prochaine séance');
  String get topicsSub => _(
      'Jot down anything you want to bring up. Your professional sees these before you meet.',
      'Notez tout ce dont vous voulez parler. La personne qui vous suit les voit avant votre rencontre.');
  String get topicsHint => _('e.g. how the week went with my sister',
      "p. ex. comment s'est passée la semaine avec ma sœur");
  String get topicsHintBody => _('e.g. my knee is worse on stairs',
      'p. ex. mon genou est pire dans les escaliers');
  String get topicsAdd => _('Add', 'Ajouter');
  String get topicsTalkedAbout => _('Talked about', 'Abordé');

  // New steps in the app's walkthrough.
  String get coachMessagesTitle =>
      _('Messages from your professional', 'Messages de la personne qui vous suit');
  String get coachMessagesBody => _(
      'Your conversation shows at the top. Tap the Message button to write to them. It isn’t for emergencies.',
      'Votre conversation s’affiche en haut. Touchez le bouton Écrire pour lui écrire. Ce n’est pas pour les urgences.');
  String get coachFirstWeekBody => _(
      'Three small steps to get going: your first check-in, three different days, and a daily reminder.',
      'Trois petites étapes pour commencer : votre premier suivi, trois jours différents et un rappel quotidien.');
  String get coachDoItNowBody => _(
      'On each item of your program, “Do it now” opens the how-to and a timer, then ticks it off.',
      'Sur chaque élément de votre programme, « Faire maintenant » ouvre l’explication et une minuterie, puis le coche.');
  String get coachTopicsBody => _(
      'Below the check-in, jot down what you want to talk about next time. Your professional sees it before you meet.',
      'Sous le suivi, notez ce dont vous voulez parler la prochaine fois. La personne qui vous suit le voit avant votre rencontre.');
  String get coachReminderBody => _(
      'In My data & settings, turn on a daily reminder at the time you choose. Tapping it opens your check-in.',
      'Dans Mes données et réglages, activez un rappel quotidien à l’heure de votre choix. Le toucher ouvre votre suivi.');

  // "Your first week" card on the home screen.
  String get firstWeekTitle => _('Your first week', 'Votre première semaine');
  String get hideLabel => _('Hide', 'Masquer');
  String get yourProfessional => _('Your professional', 'La personne qui vous suit');
  String get fwStepFirst =>
      _('Send your first check-in', 'Envoyer votre premier suivi');
  String get fwStepDays =>
      _('Check in on 3 different days', 'Faire un suivi 3 jours différents');
  String get fwStepReminder =>
      _('Turn on a daily reminder', 'Activer un rappel quotidien');
  String get fwSetUp => _('Set it up', 'Le configurer');
  String fwFootPro(String pro) => _(
      '$pro sees your check-ins before your next session: how you’re doing, what you wrote and the themes. Notes for a harder day stay private.',
      '$pro voit vos suivis avant votre prochain rendez-vous : comment vous allez, ce que vous avez écrit et les thèmes. Les notes pour un jour plus difficile restent privées.');
  String get fwFootSolo => _(
      'Only you see your check-ins. After three days, Between starts showing your patterns in My progress.',
      'Vous êtes la seule personne à voir vos suivis. Après trois jours, Between commence à afficher vos tendances dans Mes progrès.');

  // The app's own daily check-in reminder (Settings).
  String get reminderCardTitle => _('Daily reminder', 'Rappel quotidien');
  String get reminderCardSub => _(
      'A notification from Between at the time you choose. Tap it and you land on your check-in.',
      "Une notification de Between à l'heure de votre choix. Touchez-la pour arriver à votre suivi.");
  String get reminderTitle => _('Time for a quick check-in', "C'est l'heure d'un petit suivi");
  String get reminderBody => _(
      'No pressure: even a few words help.',
      'Aucune pression : même quelques mots aident.');
  String get reminderChannel => _('Check-in reminders', 'Rappels de suivi');
  String get reminderSaved => _('Saved. You can change it any time.',
      'Enregistré. Vous pouvez le changer en tout temps.');
  String get reminderDenied => _(
      "Notifications are off for Between. Turn them on in your phone's settings, then try again.",
      'Les notifications sont désactivées pour Between. Activez-les dans les réglages de votre téléphone, puis réessayez.');
  String get reminderAlsoTexts => _(
      'You also get reminder texts or emails, set up on the website.',
      'Vous recevez aussi des rappels par texto ou courriel, réglés sur le site.');
  String get reminderTurnOffTexts =>
      _('Turn off the texts and emails', 'Arrêter les textos et courriels');
  String weekdayShort(int d) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const fr = ['lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'];
    return (isFr ? fr : en)[(d - 1).clamp(0, 6)];
  }

  // "Since you started" on the Progress screen.
  String sinceTitle(DateTime start, int n) {
    const en = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    const fr = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',
      'août', 'septembre', 'octobre', 'novembre', 'décembre'];
    return isFr
        ? 'Depuis vos débuts, le ${start.day} ${fr[start.month - 1]} · $n suivis'
        : 'Since you started, ${en[start.month - 1]} ${start.day} · $n check-ins';
  }

  String sinceBetter(bool pain, String span) => pain
      ? _('Your pain has eased: $span on average, comparing your first two weeks with the last two.',
          'Votre douleur a diminué : $span en moyenne, entre vos deux premières semaines et les deux dernières.')
      : _('Your mood has lifted: $span on average, comparing your first two weeks with the last two.',
          "Votre humeur s'est améliorée : $span en moyenne, entre vos deux premières semaines et les deux dernières.");
  String sinceWorse(bool pain, String span, bool hasPro) =>
      (pain
          ? _('Your pain has been higher lately: $span. ',
              'Votre douleur est plus forte ces temps-ci : $span. ')
          : _('Your mood has been lower lately: $span. ',
              'Votre humeur est plus basse ces temps-ci : $span. ')) +
      (hasPro
          ? _('Worth bringing up at your next session.',
              'À mentionner à votre prochain rendez-vous.')
          : _('Worth keeping an eye on, and talking to someone if it keeps up.',
              "À surveiller, et à en parler à quelqu'un si ça continue."));
  String sinceSteady(bool pain, String span) => pain
      ? _('Your pain has stayed about the same since your first weeks ($span).',
          'Votre douleur est restée à peu près la même depuis vos premières semaines ($span).')
      : _('Your mood has stayed about the same since your first weeks ($span).',
          'Votre humeur est restée à peu près la même depuis vos premières semaines ($span).');
  String sinceThemes(String early, String late) => _(
      'Early on, $early came up most; lately it’s $late.',
      "Au début, $early revenait le plus souvent; ces temps-ci, c'est $late.");

  // Replying to a message from their professional.
  String get reply => _('Reply', 'Répondre');
  String get you => _('You', 'Vous');
  String get seen => _('Seen', 'Lu');
  String get ok => _('OK', 'OK');
  String get sendReply => _('Send', 'Envoyer');
  String get msgIdeas => _('Ideas', 'Idées');
  String get appearance => _('Appearance', 'Apparence');
  String get themeSystem => _('Auto', 'Auto');
  String get themeLight => _('Light', 'Clair');
  String get themeDark => _('Dark', 'Sombre');
  String get replyHint => _('Write your reply', 'Écrivez votre réponse');
  String get replyTitle => _('Reply to your professional', 'Répondre à la personne qui vous suit');
  // Writing to their professional first (not only answering).
  String messagePro(String? name) => name == null || name.isEmpty
      ? _('Message your professional', 'Écrire à la personne qui vous suit')
      : _('Message $name', 'Écrire à $name');
  String get messagesTitle => _('Messages', 'Messages');
  String noMessagesYet(String name) => name.isEmpty
      ? _('No messages yet.', 'Pas encore de messages.')
      : _('No messages yet. Write to $name.', 'Pas encore de messages. Écrivez à $name.');
  String get messageHint =>
      _('Write your message', 'Écrivez votre message');
  String get replyNote => _(
      "Between isn't for emergencies. If you're in danger, call 988 or 911.",
      "Between n'est pas fait pour les urgences. Si vous êtes en danger, appelez le 988 ou le 911.");
  String get replyCrisisTitle => _('This sounds like a lot to carry right now.',
      'Ça semble lourd à porter en ce moment.');
  String get replyCrisisBody => _(
      "Your professional may not see this right away. If you're in danger or thinking about suicide, call or text 988, or call 911.",
      'La personne qui vous suit ne le verra peut-être pas tout de suite. Si vous êtes en danger ou pensez au suicide, appelez ou textez le 988, ou appelez le 911.');
  String get topicsNone => _('Nothing yet. Add something whenever it comes to mind.',
      "Rien pour l'instant. Ajoutez quelque chose dès que ça vous vient.");
  String topicsWaiting(int n) => n == 0
      ? _('Add a topic', 'Ajouter un sujet')
      : n == 1
          ? _('1 topic waiting', '1 sujet en attente')
          : _('$n topics waiting', '$n sujets en attente');
  String get practiceBetween => _('Your practice between sessions',
      'Votre pratique entre les séances');
  String get habitsToPractise =>
      _('Your habits to practise', 'Vos habitudes à pratiquer');
  String get dailyPractices =>
      _('Your daily practices', 'Vos pratiques quotidiennes');
  String get strategiesToPractise =>
      _('Your strategies to practise', 'Vos stratégies à pratiquer');
  String get tickWhatYouDid => _('Tick what you did since your last check-in.',
      'Cochez ce que vous avez fait depuis votre dernier suivi.');
  // Messages from the professional (sent from the website).
  String get newMessage => _('New message', 'Nouveau message');
  // Program in another exercise app
  String get didYourExercises =>
      _('Did you do your exercises?', 'Avez-vous fait vos exercices?');
  String exercisesInApp(String? app) => app == null || app.isEmpty
      ? _('Since your last check-in.', 'Depuis votre dernier suivi.')
      : _('The ones in $app, since your last check-in.',
          'Ceux dans $app, depuis votre dernier suivi.');
  String get exYes => _('Yes', 'Oui');
  String get exSome => _('Some', 'En partie');
  String get exNo => _('Not this time', 'Pas cette fois');
  String get exercisesLabel => _('Exercises', 'Exercices');
  // Plan → check-ins: questions the professional set from their plan.
  String get fromLastVisit =>
      _('From your last visit', 'Depuis votre dernière visite');
  String planAskedBy(String? name) => name == null || name.isEmpty
      ? _('Your professional asked about these. Answer the ones that apply.',
          'La personne qui vous suit aimerait savoir où vous en êtes. Répondez à celles qui s’appliquent.')
      : _('$name asked about these. Answer the ones that apply.',
          '$name aimerait savoir où vous en êtes. Répondez à celles qui s’appliquent.');
  String get planPartly => _('Partly', 'En partie');
  String get fromThePlan => _('From the plan', 'Selon le plan');
  String get followUpLabel => _('Follow-up', 'Précision');
  String get journalPacks => _('Journaling packs', 'Trousses de journal');
  String get myCheckIn => _('My check-in', 'Mon suivi');
  String get previewPatientNote => _('Previewing the patient view. Nothing here is saved or sent.',
      'Aperçu de la vue patient. Rien ici n’est enregistré ni envoyé.');
  String get previewIndividualNote => _('Previewing the individual view. Nothing here is saved or sent.',
      'Aperçu de la vue individuelle. Rien ici n’est enregistré ni envoyé.');
  String get previewExit => _('Back to my dashboard', 'Retour à mon tableau de bord');
  // ---- Advanced stats ("The full picture"), as on the website ----
  String get statsOpen => _('View advanced stats', 'Voir les statistiques avancées');
  String get statsTitle => _('The full picture', 'Le portrait complet');
  String get statsEmpty => _('No check-ins yet, nothing to break down.', "Aucun suivi pour l'instant, rien à analyser.");
  String get statsOverview => _('Overview', 'Aperçu');
  String get statsTotal => _('Total check-ins', 'Total des suivis');
  String statsWithScore(bool pain) => pain ? _('with a pain rating', 'avec une douleur') : _('with a mood', 'avec une humeur');
  String get statsSince => _('Tracking since', 'Suivi depuis');
  String statsMonths(int n) => n == 1 ? _('month', 'mois') : _('months', 'mois');
  String get statsActiveWeeks => _('Active weeks', 'Semaines actives');
  String get statsOf => _('of', 'de');
  String get statsLongestStreak => _('Longest streak', 'Plus longue série');
  String statsWeeks(int n) => n == 1 ? _('week', 'sem.') : _('weeks', 'semaines');
  String get statsCurrent => _('current', 'actuelle');
  String statsByMonth(bool pain) => pain ? _('Pain by month', 'Douleur par mois') : _('Mood by month', 'Humeur par mois');
  String statsDist(bool pain) => pain ? _('Pain distribution', 'Répartition de la douleur') : _('Mood distribution', "Répartition de l'humeur");
  String statsByWeekday(bool pain) => pain ? _('Pain by day of week', 'Douleur par jour de semaine') : _('Mood by day of week', 'Humeur par jour de la semaine');
  String get statsThemes => _('Themes in depth', 'Thèmes en détail');
  String get statsTheme => _('Theme', 'Thème');
  String get statsCount => _('Count', 'Nombre');
  String get statsShare => _('Share', 'Part');
  String statsAvg(bool pain) => pain ? _('Avg pain', 'Douleur moy.') : _('Avg mood', 'Humeur moy.');
  String get statsVsOverall => _('vs overall', 'vs global');
  String get statsMorePain => _('more pain', 'plus de douleur');
  String get statsBetter => _('better', 'meilleure');
  String get statsLessPain => _('less pain', 'moins de douleur');
  String get statsLower => _('lower', 'plus basse');
  String get statsTypical => _('typical', 'habituelle');
  String get statsTypicalGap => _('Typical gap', 'Écart habituel');
  String get statsDays => _('days', 'jours');
  String get statsLongestGap => _('Longest gap', 'Plus long écart');
  String get statsSafety => _('Safety flags', 'Signaux de sécurité');
  String get statsAllTime => _('all time', 'depuis le début');
  String get statsRhythm => _('Rhythm & safety', 'Rythme et sécurité');
  String statsScoreWord(num n, bool pain) {
    if (pain) {
      if (n <= 2) return _('Minimal', 'Minimale');
      if (n <= 4) return _('Mild', 'Légère');
      if (n <= 6) return _('Moderate', 'Modérée');
      if (n <= 8) return _('High pain', 'Élevée');
      return _('Severe', 'Sévère');
    }
    if (n <= 2) return _('Very low', 'Très bas');
    if (n <= 4) return _('Low', 'Bas');
    if (n <= 6) return _('Okay', 'Correct');
    if (n <= 8) return _('Good', 'Bon');
    return _('Great', 'Excellent');
  }

  String get trackQuestion => _('What do you want to keep track of?', 'Que voulez-vous suivre ?');
  String get modeLockedQuestions => _('Your check-ins are set to the guided questions.',
      'Vos suivis sont réglés sur les questions guidées.');
  String get modeLockedFree => _('Your check-ins are set to writing or a voice memo.',
      'Vos suivis sont réglés sur l’écriture ou un mémo vocal.');
  String planAnswerLabel(String a) => a == 'yes'
      ? exYes
      : a == 'some'
          ? planPartly
          : exNo;
  String exerciseStatusLabel(String st) => st == 'yes'
      ? _('Did them', 'Faits')
      : st == 'some'
          ? _('Did some', 'Faits en partie')
          : _('Not this time', 'Pas cette fois');
  String earlierMessages(int n) =>
      _('Earlier messages ($n)', 'Messages précédents ($n)');
  String get showOnlyLatest =>
      _('Show only the latest', 'Afficher seulement le plus récent');
  String get messageLabel => _('Message', 'Message');
  // Pain scale (physio, kinesiology, osteopathy, OT) — mirrors the website.
  String get painRightNow => _('Pain right now', 'Douleur en ce moment');
  String get noPain => _('No pain', 'Aucune');
  String get severe => _('Severe', 'Sévère');
  String get betweenWillReadPain => _(
      'Between will use the worst spot on your body map, or estimate your pain from what you write.',
      'Between utilisera la zone la plus douloureuse de votre carte, ou estimera votre douleur à partir de ce que vous écrivez.');
  String get illPick => _('I\'ll pick', 'Je choisis');
  String get notSureYet => _('Not sure', 'Je ne sais pas');
  String get betweenWillPickTopic => _(
      'No problem: Between will pick the theme from your check-in.',
      'Pas de souci : Between choisira le thème à partir de votre suivi.');
  String get whereHurts =>
      _('Where does it hurt or feel sore?', 'Où avez-vous mal ou des courbatures?');
  String get addSorePhoto =>
      _('Add a photo of the sore area', 'Ajoutez une photo de la zone douloureuse');
  String get photoAttached => _('Photo attached', 'Photo jointe');
  String get takePhoto => _('Take a photo', 'Prendre une photo');
  String get chooseFromLibrary =>
      _('Choose from library', 'Choisir dans la galerie');
  String get writeOrSpeak => _('Write or speak', 'Écrire ou parler');
  String get answerQuestions => _('Answer questions', 'Répondre à des questions');
  String get yourAnswerHint => _('Your answer…', 'Votre réponse…');
  String get low => _('Low', 'Bas');
  String get high => _('High', 'Élevé');
  String get anythingFits => _('Anything that fits (optional)', 'Ce qui vous correspond (facultatif)');
  // Who a check-in goes to, per providerKey (null = a solo account).
  static const Map<String, String> _providerEn = {
    'therapist': 'therapist',
    'physio': 'physio',
    'kinesiologist': 'kinesiologist',
    'osteopath': 'osteopath',
    'occupational therapist': 'occupational therapist',
    'coach': 'coach',
    'trainer': 'trainer',
    'nutritionist': 'nutritionist',
    'neuropsychologist': 'neuropsychologist',
    'speech-language pathologist': 'speech-language pathologist',
    'mentor': 'mentor',
    'teacher': 'teacher',
  };
  static const Map<String, String> _providerFr = {
    'therapist': 'thérapeute',
    'physio': 'physio',
    'kinesiologist': 'kinésiologue',
    'osteopath': 'ostéopathe',
    'occupational therapist': 'ergothérapeute',
    'coach': 'coach',
    'trainer': 'entraîneur ou entraîneuse',
    'nutritionist': 'nutritionniste',
    'neuropsychologist': 'neuropsychologue',
    'speech-language pathologist': 'orthophoniste',
    'mentor': 'mentor ou mentore',
    'teacher': 'enseignant ou enseignante',
  };

  // Per-discipline send label. providerKey null = a solo account (no clinician).
  String sendToProvider(String? providerKey) {
    if (providerKey == null) return _('Save check-in', 'Enregistrer le suivi');
    return _('Send to my ${_providerEn[providerKey] ?? 'provider'}',
        'Envoyer à mon ${_providerFr[providerKey] ?? 'intervenant ou intervenante'}');
  }

  // The check-in question per profession, mirroring the website.
  String get qFocusEnergy => _('How are your focus and energy today?',
      'Comment vont votre concentration et votre énergie aujourd\'hui ?');
  String get qHoldingUp => _('How are you holding up today?',
      'Comment tenez-vous le coup aujourd\'hui ?');
  String get qDay => _('How\'s your day going?', 'Comment se passe votre journée ?');
  String get qBody => _('How\'s your body feeling today?',
      'Comment va votre corps aujourd\'hui ?');
  String get qDailyTasks => _('How are daily tasks going?',
      'Comment se passent vos activités quotidiennes ?');
  String get qTrainingFeel => _('How are you feeling about training?',
      'Comment vous sentez-vous par rapport à l\'entraînement ?');
  String get qTraining =>
      _('How\'s training going?', 'Comment se passe l\'entraînement ?');
  String get qSpeaking => _('How did speaking go today?',
      'Comment s\'est passée la parole aujourd\'hui ?');
  String get qEating =>
      _('How\'s eating going?', 'Comment se passe l\'alimentation ?');

  /// Under the question: who reads the check-in. A solo account keeps it
  /// private; with a clinician it goes to them, but the notes the person
  /// leaves for themselves never do (mirrors the website).
  String checkInWhoSees(String? providerKey) => providerKey == null
      ? _('It stays private to you.', 'Ça reste privé.')
      : _('Your ${_providerEn[providerKey] ?? 'provider'} sees your check-ins. Notes you leave yourself stay private.',
          'Votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} voit vos suivis. Les mots que vous vous laissez restent privés.');

  /// The question at the top of the check-in, for whoever it goes to
  /// (providerKey; null = a solo account, which gets the general question).
  String checkInQuestion(String? providerKey) {
    switch (providerKey) {
      case 'neuropsychologist':
        return qFocusEnergy;
      case 'speech-language pathologist':
        return qSpeaking;
      case 'mentor':
        return qHoldingUp;
      case 'teacher':
        return qDay;
      case 'physio':
      case 'kinesiologist':
      case 'osteopath':
        return qBody;
      case 'occupational therapist':
        return qDailyTasks;
      case 'coach':
        return qTrainingFeel;
      case 'trainer':
        return qTraining;
      case 'nutritionist':
        return qEating;
      default:
        return howAreThings;
    }
  }
  String get sending => _('Sending…', 'Envoi…');

  // Sent
  String get sent => _('Sent.', 'Envoyé.');
  String sentReassure(String? providerKey) => providerKey == null
      ? _('Saved. It\'s in your history whenever you want to look back.',
          'Enregistré. C\'est dans votre historique quand vous voulez y revenir.')
      : _('Your ${_providerEn[providerKey] ?? 'provider'} will see this before your next session. That\'s it: nothing else you need to do.',
          'Votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} le verra avant votre prochaine séance. C\'est tout : vous n\'avez rien d\'autre à faire.');
  String sentCrisisNote(String? providerKey) => providerKey == null
      ? _('Your check-in was saved, but please don\'t wait on anyone if you\'re in danger right now.',
          'Votre suivi a été enregistré, mais n\'attendez après personne si vous êtes en danger maintenant.')
      : _('Your check-in was sent and your ${_providerEn[providerKey] ?? 'provider'} has been notified, but please don\'t wait on anyone if you\'re in danger right now.',
          'Votre suivi a été envoyé et votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} en a été informé, mais n\'attendez après personne si vous êtes en danger maintenant.');
  String get undo => _('Didn\'t mean to send it? Undo (15 min)', 'Envoyé par erreur? Annuler (15 min)');
  // My progress / recovery-over-time view
  String get myProgress => _('My progress', 'Mes progrès');
  String get progressLede => _(
      'A picture of how you\'ve been: the part a checklist can\'t show you.',
      'Un portrait de comment vous allez. Ce qu\'une simple liste ne peut pas montrer.');
  // Weekly AI reflection (Premium)
  String get weeklyReflectionTitle =>
      _('This week, reflected', 'Votre semaine, en quelques mots');
  String get reflectHint => _(
      'A warm few sentences on how your week went, from your own check-ins.',
      'Quelques mots bienveillants sur votre semaine, à partir de vos suivis.');
  String get reflectCta => _('Reflect on my week', 'Faire le point sur ma semaine');
  String get reflectAgain => _('Reflect again', 'Refaire le point');
  String get reflectNeedsData => _(
      'Check in a couple of times this week and I can reflect it back.',
      'Faites quelques suivis cette semaine et je pourrai vous les refléter.');
  String get yourRecovery => _('Your recovery', 'Votre rétablissement');
  String get recoverySub => _(
      'Where it hurt, and how each spot has changed since you started.',
      'Où ça faisait mal, et comment chaque zone a changé depuis le début.');
  String get recoveryAllClear => _(
      'No sore spots in your latest check-in, nice work.',
      'Aucune zone sensible dans votre dernier suivi, beau travail.');
  String get trendCleared => _('cleared', 'disparue');
  String get trendEasing => _('easing', 'en baisse');
  String get trendSteady => _('about the same', 'stable');
  String get trendFlaring => _('flaring', 'en hausse');
  String get wasLabel => _('was', 'était');
  String get nowLabel => _('now', 'maintenant');
  // Check-in detail
  String get checkInDetail => _('Check-in', 'Suivi');
  String get yourWords => _('Your words', 'Vos mots');
  String get painMapLabel => _('Pain map', 'Carte de douleur');
  String get photoLabel => _('Photo', 'Photo');
  String get photoUnavailable =>
      _('Photo unavailable.', 'Photo indisponible.');
  // First-run onboarding
  String get skip => _('Skip', 'Passer');
  String get onbNext => _('Next', 'Suivant');
  String get onbStart => _('Start my first check-in', 'Faire mon premier suivi');
  String get onbDone => _('Done', 'Terminé');
  String get onbTitle1 => _('Check in, your way', 'Un suivi, à votre façon');
  String get onbBody1 => _(
      'Write a line, record a quick voice memo, or tap where it hurts. Thirty seconds, whenever something comes up.',
      'Écrivez un mot, enregistrez un court mémo vocal ou touchez où ça fait mal. Trente secondes, dès que quelque chose survient.');
  String get onbTitle2 => _('Watch your patterns', 'Voyez vos tendances');
  String get onbBody2 => _(
      'Between gathers your check-ins into a clear picture over time. Your mood, your sore spots, your recovery.',
      'Between rassemble vos suivis en un portrait clair au fil du temps. Votre humeur, vos zones sensibles, votre rétablissement.');
  String get onbTitle3 => _('Private by default', 'Privé par défaut');
  String get onbBody3 => _(
      'Your check-ins are yours. Shared only with the person supporting you, and only if you have one. You can delete everything anytime.',
      'Vos suivis vous appartiennent. Partagés seulement avec la personne qui vous accompagne, et seulement si vous en avez une. Vous pouvez tout supprimer en tout temps.');
  // How-to / guide
  String get guideTitle => _('How to use Between', 'Comment utiliser Between');
  String get guideTooltip => _('How to use Between', 'Comment utiliser Between');
  String get guideSub => _(
      'Between turns short check-ins into a clear picture over time. Here is how it works.',
      'Between transforme de courts suivis en un portrait clair au fil du temps. Voici comment ça marche.');
  String get guideStep1 => _(
      'Capture the moment something comes up. Write a line, record a voice note, tap where it hurts, or answer a few short questions.',
      'Notez-le dès que quelque chose survient. Écrivez un mot, enregistrez une note vocale, touchez où ça fait mal, ou répondez à quelques courtes questions.');
  String get guideStep2 => _(
      "Set how you're doing on the slider, or let Between estimate it from what you wrote.",
      "Indiquez comment vous allez avec le curseur, ou laissez Between l'estimer à partir de ce que vous avez écrit.");
  String get guideStep3 => _(
      'Send it. A check-in takes under a minute.',
      'Envoyez. Un suivi prend moins d\'une minute.');
  String get guideStep4 => _(
      'Open My progress to see your trends and recovery over time.',
      'Ouvrez Mes progrès pour voir vos tendances et votre rétablissement au fil du temps.');
  String get guideStep5 => _(
      "Open My history to read every check-in you've made.",
      'Ouvrez Mon historique pour relire tous vos suivis.');
  String get guideStep6 => _(
      'Your data is yours. Delete it anytime. If you have a clinician, they see only a short summary, and only with your consent.',
      'Vos données vous appartiennent. Supprimez-les à tout moment. Si quelqu\'un vous suit, cette personne ne voit qu\'un court résumé, et seulement avec votre consentement.');
  String get guideGoodTitle => _('Good to know', 'Bon à savoir');
  String get guideGoodBody => _(
      'AI summaries are optional and consent-first. Between is not a crisis service. In an emergency, call 988 or 911.',
      "Les résumés par IA sont optionnels et fondés sur le consentement. Between n'est pas un service d'urgence. En cas d'urgence, composez le 988 ou le 911.");
  String get guideReplayIntro => _('Replay the intro', "Revoir l'intro");
  String get guideReplayTour => _('Replay the app tour', "Revoir la visite de l'application");
  String get guideContact =>
      _('Questions? Email us:', 'Des questions ? Écrivez-nous :');
  // Spotlight coach tour on the home screen
  String get tourBack => _('Back', 'Retour');
  String get coachWelcomeTitle => _('Welcome to Between', 'Bienvenue sur Between');
  String get coachWelcomeBody =>
      _('A quick tour: tap Next, or skip anytime.',
          'Une visite rapide : touchez Suivant, ou passez à tout moment.');
  String get coachComposerTitle => _('Check in here', 'Faites un suivi ici');
  String get coachComposerBody => _(
      'Write a line, record a voice note, or answer a few questions, the moment something comes up.',
      'Écrivez un mot, enregistrez une note vocale, ou répondez à quelques questions, dès que quelque chose survient.');
  String get coachProgressTitle => _('Your progress', 'Votre progression');
  String get coachProgressBody => _(
      'Tap here anytime to see your trends and recovery over time. You can print it, or save it as a PDF to bring to an appointment.',
      'Touchez ici à tout moment pour voir vos tendances et votre rétablissement au fil du temps. Vous pouvez l’imprimer, ou l’enregistrer en PDF pour l’apporter à un rendez-vous.');
  String get coachHistoryTitle => _('Your history', 'Votre historique');
  String get coachHistoryBody => _(
      'Every check-in you make is saved here to read back.',
      'Chaque suivi que vous faites est enregistré ici pour le relire.');
  String get coachHelpTitle => _('Help anytime', 'De l\'aide à tout moment');
  String get coachHelpBody => _(
      'This opens the guide to using Between, whenever you need it.',
      'Ceci ouvre le guide d\'utilisation de Between, quand vous en avez besoin.');
  String get coachDoneTitle => _('You are all set', 'Tout est prêt');
  // A solo account's check-ins are private; a patient with a clinician is
  // told who sees them (they always do; AI consent only covers the summaries).
  String coachDoneBodyFor(String? providerKey) => providerKey == null
      ? _("Your check-ins are private to you. Add one whenever you're ready.",
          'Vos suivis sont privés. Faites-en un quand vous voulez.')
      : _("Your ${_providerEn[providerKey] ?? 'provider'} sees your check-ins; notes you leave yourself stay private. Add one whenever you're ready.",
          'Votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} voit vos suivis; les mots que vous vous laissez restent privés. Faites-en un quand vous voulez.');
  // A note to your future self
  String get futureNoteTitle =>
      _('A note to your future self', 'Un mot pour vous, pour plus tard');
  String get futureNoteIntro => _(
      'Leave yourself something kind for a harder day. Between shows it back to you after a low check-in.',
      'Laissez-vous un mot bienveillant pour une journée difficile. Between vous le remontre après un suivi plus bas.');
  // Only the person can read these notes, never their professional.
  String futureNotePrivacy(String? providerKey) => providerKey == null
      ? _('Private to you, always.', 'Privé, toujours.')
      : _('Private to you; your ${_providerEn[providerKey] ?? 'provider'} never sees these.',
          'Privé : votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} ne les voit jamais.');
  String get futureNoteHint =>
      _('Write a few words…', 'Écrivez quelques mots…');
  String get saveNote => _('Save note', 'Enregistrer le mot');
  String get futureNotePremium => _(
      'Writing a note is part of Premium. You can still read any note you\'ve already saved.',
      'Écrire un mot fait partie de Premium. Vous pouvez quand même relire les mots déjà enregistrés.');
  String get futureNoteEmpty =>
      _('No notes yet.', 'Aucun mot pour l\'instant.');
  String get noteSaved => _('Saved.', 'Enregistré.');
  String get delete => _('Delete', 'Supprimer');
  String get aNoteYouLeft => _(
      'A note you left yourself', 'Un mot que vous vous êtes laissé');
  String get moodOverTime => _('Mood over time', 'Humeur au fil du temps');
  String get painOverTime => _('Pain over time', 'Douleur au fil du temps');
  String checkedInDays(int n) => isFr
      ? 'Suivi fait $n ${n == 1 ? 'jour' : 'jours'} sur les 7 derniers.'
      : 'Checked in on $n of the last 7 days.';
  String get lastTwoWeeks => _('Your last two weeks', 'Vos deux dernières semaines');
  String get checkInsLabel => _('Check-ins', 'Suivis');
  String get goodDaysLabel => _('Good days', 'Bonnes journées');
  String get harderDaysLabel => _('Harder days', 'Journées difficiles');
  String get progressEmptyTitle =>
      _('Your progress will show here', 'Vos progrès apparaîtront ici');
  String get progressEmptyBody => _(
      'Send a few check-ins and you\'ll see your patterns, and for body check-ins, how your sore spots change over time.',
      'Envoyez quelques suivis et vous verrez vos tendances, et pour les suivis du corps, comment vos zones sensibles évoluent avec le temps.');
  String get aiSummaryLabel => _('AI summary', 'Résumé IA');
  String get aiReadMood =>
      _('Between read your mood as', 'Between a estimé votre humeur à');
  String get aiSummaryNote => _(
      'This short summary is what your clinician sees, not the raw text.',
      'Ce court résumé est ce que voit la personne qui vous suit, pas le texte brut.');
  String get removing => _('Removing…', 'Suppression…');
  String get removed =>
      _('Check-in removed. Nothing was kept.', 'Nouvelle supprimée. Rien n\'a été conservé.');

  // History
  String get myCheckIns => _('My check-ins', 'Mes suivis');
  String get noCheckIns => _('No check-ins yet.', 'Aucun suivi pour l\'instant.');
  String mood(Object v) => _('mood $v/10', 'humeur $v/10');
  String get aiSummary => _('AI summary', 'Résumé IA');
  String get notAccurate => _('This isn\'t accurate', 'Ce n\'est pas exact');
  String get flaggedInaccurate =>
      _('Flagged as not accurate', 'Signalé comme non exact');
  String flaggedSnack(String? providerKey) => providerKey == null
      ? _('Flagged as not accurate.', 'Signalé comme non exact.')
      : _('Flagged. Your ${_providerEn[providerKey] ?? 'provider'} will see this summary is marked as not accurate.',
          'Signalé. Votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} verra que ce résumé est marqué comme non exact.');
  String get voiceMemo => _('Voice memo', 'Note vocale');
  String get playVoice => _('Play voice memo', 'Écouter la note vocale');
  String get pauseVoice => _('Pause', 'Pause');
  String get cantPlayVoice => _(
      "This clip can't play on this device. Play it on the website.",
      'Cet extrait ne peut pas être lu sur cet appareil. Écoutez-le sur le site web.');

  // Settings
  String aiSummariesDesc(String? providerKey) => providerKey == null
      ? _('When on, an AI model summarizes your check-ins and finds patterns for you. When off, they\'re saved exactly as you wrote them.',
          'Quand c\'est activé, un modèle d\'IA résume vos suivis et repère des tendances pour vous. Quand c\'est désactivé, ils sont enregistrés exactement comme vous les avez écrites.')
      : _('When on, an AI model summarizes your check-ins for your ${_providerEn[providerKey] ?? 'provider'}. When off, they see exactly what you wrote.',
          'Quand c\'est activé, un modèle d\'IA résume vos suivis pour votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'}. Quand c\'est désactivé, cette personne voit exactement ce que vous avez écrit.');
  String get visitWebsite => _('betweenpsych.com', 'betweenpsych.com');
  String get previewCategory =>
      _('Preview a category', 'Aperçu d\'une catégorie');
  String get previewCategoryDesc => _(
      'See what the check-in looks like for each profession. Just for trying things out. It doesn\'t change your account.',
      'Voyez à quoi ressemble le suivi pour chaque profession. Juste pour essayer. Ça ne change pas votre compte.');
  String get previewDefault =>
      _('My account (default)', 'Mon compte (par défaut)');
  String get groupOnYourOwn => _('On your own', 'Pour vous-même');
  String get groupWithProfessional =>
      _('With a professional', 'Avec une professionnelle ou un professionnel');
  String get viewHomepage => _('View the welcome screen', 'Voir l\'écran d\'accueil');
  String get viewHomepageDesc =>
      _('The Between home / landing page.', 'La page d\'accueil de Between.');
  String get appleHealth => _('Apple Health', 'Apple Santé');
  String get appleHealthDesc => _(
      'Connect Apple Health so your sleep and activity show alongside your check-ins. Between only reads. It never writes back.',
      'Connectez Apple Santé pour que votre sommeil et votre activité apparaissent avec vos suivis. Between ne fait que lire. Il n\'écrit jamais rien.');
  String get healthConnected =>
      _('Apple Health connected.', 'Apple Santé connecté.');
  String get healthUnavailable => _(
      'Apple Health isn\'t available or access was declined.',
      'Apple Santé n\'est pas disponible ou l\'accès a été refusé.');
  String get turnOnAiTitle => _('Turn on AI summaries?', 'Activer les résumés par IA?');
  String turnOnAiBody(String? providerKey) => providerKey == null
      ? _('An AI model will analyze your check-ins to write summaries and find patterns over time. This counts as profiling of your health information, and you can turn it off again at any time.',
          'Un modèle d\'IA analysera vos suivis pour rédiger des résumés et repérer des tendances dans le temps. Cela constitue du profilage de vos renseignements de santé, et vous pouvez le désactiver en tout temps.')
      : _('An AI model will analyze your check-ins to write summaries for your ${_providerEn[providerKey] ?? 'provider'} and find patterns over time. This counts as profiling of your health information, and you can turn it off again at any time.',
          'Un modèle d\'IA analysera vos suivis pour rédiger des résumés destinés à votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} et repérer des tendances dans le temps. Cela constitue du profilage de vos renseignements de santé, et vous pouvez le désactiver en tout temps.');
  String get notNow => _('Not now', 'Pas maintenant');
  String get iConsent => _('I consent', 'Je consens');
  String get whatsOnFile => _('What\'s on file about me', 'Ce qui est conservé à mon sujet');
  String whatsOnFileDesc(String? providerKey) => providerKey == null
      ? _('Every check-in and summary on file.', 'Chaque suivi et résumé conservé.')
      : _('Every check-in and summary your ${_providerEn[providerKey] ?? 'provider'} can see.',
          'Chaque suivi et résumé que votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} peut voir.');
  String get requestDeletion => _('Request deletion of my history', 'Demander la suppression de mon historique');
  String get requestDeletionDesc => _(
      'Removes all your check-ins and summaries. Your right, anytime.',
      'Supprimez tous vos suivis et résumés. C\'est votre droit, en tout temps.');
  String get downloadMyData => _('Download my data', 'Télécharger mes données');
  String get downloadMyDataDesc => _(
      'Get a full copy of your data to paste into a note or email.',
      'Obtenez une copie complète de vos données à coller dans une note ou un courriel.');
  String get dataCopied => _(
      'Your data is copied to the clipboard. Paste it somewhere safe to keep it.',
      'Vos données sont copiées dans le presse-papiers. Collez-les quelque part pour les conserver.');
  String get dataExportFailed => _(
      'Could not prepare your data. Please try again.',
      'Impossible de préparer vos données. Veuillez réessayer.');
  String get deleteHistoryTitle =>
      _('Delete my check-in history?', 'Supprimer mon historique de suivis?');
  String deleteHistoryBody(String? providerKey) => providerKey == null
      ? _('This removes all of your check-ins and summaries from the app. This can\'t be undone.',
          'Cela supprime tous vos suivis et résumés de l\'application. Cette action est irréversible.')
      : _('This removes all of your check-ins and summaries from your ${_providerEn[providerKey] ?? 'provider'}\'s view and from the app. This can\'t be undone.',
          'Cela supprime tous vos suivis et résumés de la vue de votre ${_providerFr[providerKey] ?? 'intervenant ou intervenante'} et de l\'application. Cette action est irréversible.');
  String get keepIt => _('Keep it', 'Garder');
  String get deleteEverything => _('Delete everything', 'Tout supprimer');
  String get historyDeleted => _(
      'Your check-in history has been deleted.',
      'Votre historique de suivis a été supprimé.');
  String get logOut => _('Log out', 'Déconnexion');
  // Delete my account (required by the App Store; same on the website).
  String get deleteAccount => _('Delete my account', 'Supprimer mon compte');
  String get deleteAccountDesc => _(
      'Close your account and erase your data.',
      'Fermer votre compte et effacer vos données.');
  String get deleteAccountTitle =>
      _('Delete your account?', 'Supprimer votre compte?');
  String deleteAccountBody(bool invited) => invited
      ? _('You will be signed out and can no longer check in. Your professional keeps access to your record for 14 days, so they can save it as required for their files; after that, everything is erased. Any subscription is cancelled. This can\'t be undone.',
          'Votre accès prendra fin et vous ne pourrez plus faire de suivi. La personne qui vous suit garde accès à votre dossier pendant 14 jours, pour le conserver comme l\'exige sa pratique; ensuite, tout est effacé. Tout abonnement est annulé. Cette action est irréversible.')
      : _('Your account, check-ins, notes and photos are erased right away, and any subscription is cancelled. This can\'t be undone.',
          'Votre compte, vos suivis, vos notes et vos photos sont effacés immédiatement, et tout abonnement est annulé. Cette action est irréversible.');
  String get deleteConfirmWord => _('DELETE', 'SUPPRIMER');
  String typeToConfirm(String word) =>
      _('Type $word to confirm', 'Tapez $word pour confirmer');

  // Connect my own account to my professional (same as the website).
  String get connectPro =>
      _('Connect with my professional', 'Me relier à la personne qui me suit');
  String get connectProDesc => _(
      'Seeing a professional who uses Between? Ask them to add you, then enter the invite code they send. Your account, goals and notes stay yours.',
      'Vous êtes suivi ou suivie par quelqu\'un qui utilise Between? Demandez-lui de vous ajouter, puis entrez le code d\'invitation reçu. Votre compte, vos objectifs et vos notes restent à vous.');
  String get inviteCodeHint => _('Invite code', 'Code d\'invitation');
  String get shareEarlier => _('Also share my earlier check-ins with them',
      'Partager aussi mes suivis précédents avec cette personne');
  String get shareEarlierOff => _(
      'Off: they only see what you send from now on.',
      'Désactivé : elle ne voit que ce que vous envoyez à partir de maintenant.');
  String get stopPersonalPlan => _(
      'Stop my personal subscription at the end of this period (your professional\'s plan covers your check-ins)',
      'Arrêter mon abonnement personnel à la fin de la période (le forfait de la personne qui vous suit couvre vos suivis)');
  String get connectButton => _('Connect', 'Me relier');
  String get enterInviteCode => _('Enter the invite code from your professional.',
      'Entrez le code d\'invitation de la personne qui vous suit.');
  String get connectedDone => _(
      'You are connected. Your professional will see your check-ins from now on.',
      'C\'est fait. La personne qui vous suit verra vos suivis à partir de maintenant.');
  String get planStopsAtPeriodEnd => _(
      'Your personal subscription stops at the end of this period.',
      'Votre abonnement personnel s\'arrête à la fin de la période.');
  String connectedTo(String name) =>
      _('Connected to $name.', 'Relié(e) à $name.');
  String privateBefore(String date) => _(
      'What you sent before $date stays private to you.',
      'Ce que vous avez envoyé avant le $date reste privé.');
  String get historyShared => _(
      'They can see your check-ins, including the earlier ones you shared.',
      'La personne qui vous suit voit vos suivis, y compris les précédents que vous avez partagés.');
  String get disconnectPro =>
      _('Disconnect from my professional', 'Retirer le lien avec la personne qui me suit');
  String disconnectBody(String name) => _(
      'Disconnect from $name? They lose access to your account right away, and what they added (program, messages, plan questions) is removed. Your check-ins, goals and notes stay with you.',
      'Vous déconnecter de $name? Cette personne perd l\'accès à votre compte immédiatement, et ce qu\'elle a ajouté (programme, messages, questions du plan) est retiré. Vos suivis, objectifs et notes restent à vous.');
  String get disconnectButton => _('Disconnect', 'Déconnecter');
  String get disconnectedDone => _(
      'You are disconnected. Your account is yours alone again.',
      'C\'est fait : le lien est retiré. Votre compte n\'appartient de nouveau qu\'à vous.');
  String get yourProfessionalFallback =>
      _('your professional', 'la personne qui vous suit');
  String get deleteAccountButton =>
      _('Delete my account', 'Supprimer mon compte');
  String get accountDeleted => _(
      'Your account has been deleted.',
      'Votre compte a été supprimé.');

  // Tags: shown translated, but the value sent to the server stays the English
  // key so the therapist dashboard (English) stays consistent.
  String tagLabel(String key) {
    if (!isFr) return key;
    switch (key) {
      case 'Sleep': return 'Sommeil';
      case 'Work': return 'Travail';
      case 'Conflict': return 'Conflit';
      case 'Craving': return 'Envie';
      case 'Cravings': return 'Envies';
      case 'Panic': return 'Panique';
      case 'Family': return 'Famille';
      case 'Win': return 'Réussite';
      case 'Social': return 'Social';
      case 'Mood': return 'Humeur';
      case 'Anxiety': return 'Anxiété';
      case 'Relationships': return 'Relations';
      case 'Pain': return 'Douleur';
      case 'Soreness': return 'Courbatures';
      case 'Mobility': return 'Mobilité';
      case 'Exercises': return 'Exercices';
      case 'Energy': return 'Énergie';
      case 'Training': return 'Entraînement';
      case 'Meals': return 'Repas';
      case 'Digestion': return 'Digestion';
      case 'Hydration': return 'Hydratation';
      case 'Triggers': return 'Déclencheurs';
      case 'Support': return 'Soutien';
      case 'Stress': return 'Stress';
      case 'Focus': return 'Concentration';
      case 'Memory': return 'Mémoire';
      case 'Fatigue': return 'Fatigue';
      case 'Overwhelm': return 'Surcharge';
      case 'Health': return 'Santé';
      case 'Money': return 'Argent';
      case 'Loneliness': return 'Solitude';
      case 'Anger': return 'Colère';
      case 'Stiffness': return 'Raideur';
      case 'Injury': return 'Blessure';
      case 'Training load': return "Charge d'entraînement";
      case 'Pressure': return 'Pression';
      case 'Motivation': return 'Motivation';
      case 'Mental fatigue': return 'Fatigue mentale';
      case 'Swallowing': return 'Déglutition';
      case 'Headache': return 'Maux de tête';
      case 'Friends': return 'Amis';
      case 'Daily tasks': return 'Tâches quotidiennes';
      case 'Self-care': return 'Soins personnels';
      case 'School': return 'École';
      case 'Home life': return 'Vie à la maison';
      case 'Homework': return 'Devoirs';
      case 'Tests': return 'Examens';
      case 'Worry': return 'Inquiétude';
      case 'Meetings': return 'Réunions';
      case 'Snacking': return 'Grignotage';
      case 'Habits': return 'Habitudes';
      case 'Home practice': return 'Exercices à la maison';
      case 'Fluency': return 'Fluidité';
      case 'Clarity': return 'Clarté';
      case 'Word-finding': return 'Recherche de mots';
      case 'Voice': return 'Voix';
      case 'Confidence': return 'Confiance';
      case 'Frustration': return 'Frustration';
      default: return key;
    }
  }
}
