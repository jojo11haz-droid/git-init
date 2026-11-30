import 'package:flutter/material.dart';

import 'theme.dart';

/// Message ideas, shown under the message box on both sides (the website has
/// the same set as MSG_IDEAS in public/index.html). Tapping one puts the text
/// in the box to edit; nothing is sent until the person presses Send.
class MessageIdea {
  const MessageIdea(this.label, this.text);
  final String label;
  final String text;
}

/// The website's hepKind(accountType, discipline): what the between-session
/// plan is in this field.
String ideaKind(String? accountType, String? discipline) {
  if (const ['physio', 'kinesiology', 'osteo', 'occupational', 'sports'].contains(discipline) ||
      accountType == 'trainer') {
    return 'exercise';
  }
  if (discipline == 'nutrition') return 'habit';
  if (discipline == 'speech') return 'speech';
  if (accountType == 'mentor') return 'recovery';
  if (accountType == 'school') return 'school';
  return 'practice';
}

/// The same, from the professional side's field key (S.proField).
String ideaKindForField(String? field) {
  if (const ['physio', 'kinesiology', 'osteo', 'occupational', 'sports', 'fitness'].contains(field)) {
    return 'exercise';
  }
  if (field == 'nutrition') return 'habit';
  if (field == 'speech') return 'speech';
  if (field == 'recovery') return 'recovery';
  if (field == 'schools') return 'school';
  return 'practice';
}

typedef _Pair = Map<String, List<String>>; // 'en'/'fr' -> [label, text]

const Map<String, _Pair> _proPlan = {
  'exercise': {
    'en': ['Ask about the exercises', 'How are the exercises going? Tell me if any feel too easy, too hard or painful.'],
    'fr': ['Les exercices', 'Comment vont les exercices? Dites-moi si certains sont trop faciles, trop difficiles ou douloureux.'],
  },
  'practice': {
    'en': ['Ask about the practice', 'How did the practice go this week? What made it easier or harder?'],
    'fr': ['La pratique', 'Comment s’est passée la pratique cette semaine? Qu’est-ce qui l’a rendue plus facile ou plus difficile?'],
  },
  'habit': {
    'en': ['Ask about the habits', 'How are the habits going this week? Is anything getting in the way?'],
    'fr': ['Les habitudes', 'Comment vont les habitudes cette semaine? Est-ce que quelque chose vous complique la tâche?'],
  },
  'recovery': {
    'en': ['Ask about the evenings', 'How have the evenings been? Remember you can lean on your supports anytime.'],
    'fr': ['Les soirées', 'Comment se sont passées les soirées? N’oubliez pas que vous pouvez compter sur vos personnes-ressources en tout temps.'],
  },
  'school': {
    'en': ['Ask about the strategies', 'How are the strategies working at school this week?'],
    'fr': ['Les stratégies', 'Comment fonctionnent les stratégies à l’école cette semaine?'],
  },
  'speech': {
    'en': ['Ask about home practice', 'How is the home practice going? Which words or situations feel hardest?'],
    'fr': ['La pratique à la maison', 'Comment va la pratique à la maison? Quels mots ou quelles situations sont les plus difficiles?'],
  },
};

const Map<String, _Pair> _pro = {
  'thanks': {
    'en': ['Thank them', 'Thanks for letting me know, {name}. '],
    'fr': ['Remercier', 'Merci de me tenir au courant, {name}. '],
  },
  'checkin': {
    'en': ['Check in', 'Hi {name}, how has your week been since we last met?'],
    'fr': ['Prendre des nouvelles', 'Bonjour {name}, comment s’est passée votre semaine depuis notre dernière rencontre?'],
  },
  'encourage': {
    'en': ['Encourage', 'I see you’ve been checking in regularly. That consistency really helps. Keep it up!'],
    'fr': ['Encourager', 'Je vois que vous faites vos suivis régulièrement. Cette constance aide vraiment. Continuez comme ça!'],
  },
  'hard': {
    'en': ['After a hard week', 'Thank you for being honest about how hard this week was. We’ll make time for it next time we meet.'],
    'fr': ['Après une semaine difficile', 'Merci d’avoir partagé à quel point cette semaine a été difficile. Nous prendrons le temps d’en parler à notre prochaine rencontre.'],
  },
  'nextDate': {
    'en': ['Next session', 'See you on {date}. Is there anything you’d like us to focus on?'],
    'fr': ['Prochaine rencontre', 'À bientôt, le {date}. Y a-t-il un sujet sur lequel vous aimeriez qu’on se concentre?'],
  },
  'next': {
    'en': ['Next session', 'Is there anything you’d like us to focus on next time we meet?'],
    'fr': ['Prochaine rencontre', 'Y a-t-il un sujet sur lequel vous aimeriez qu’on se concentre à notre prochaine rencontre?'],
  },
  'nudge': {
    'en': ['Gentle nudge', 'Just checking in, no pressure. A quick check-in whenever you can helps me prepare for our next session.'],
    'fr': ['Petit rappel', 'Un petit mot, sans pression. Un court suivi quand vous le pouvez m’aide à préparer notre prochaine rencontre.'],
  },
};

const Map<String, _Pair> _clientPlan = {
  'exercise': {
    'en': ['Question about an exercise', 'I have a question about one of my exercises: '],
    'fr': ['Question sur un exercice', 'J’ai une question sur un de mes exercices : '],
  },
  'practice': {
    'en': ['Question about my practice', 'I have a question about my practice: '],
    'fr': ['Question sur ma pratique', 'J’ai une question sur ma pratique : '],
  },
  'habit': {
    'en': ['Question about my habits', 'I have a question about my habits: '],
    'fr': ['Question sur mes habitudes', 'J’ai une question sur mes habitudes : '],
  },
  'recovery': {
    'en': ['Question about my plan', 'I have a question about my plan: '],
    'fr': ['Question sur mon plan', 'J’ai une question sur mon plan : '],
  },
  'school': {
    'en': ['Question about my strategies', 'I have a question about my strategies: '],
    'fr': ['Question sur mes stratégies', 'J’ai une question sur mes stratégies : '],
  },
  'speech': {
    'en': ['Question about home practice', 'I have a question about my home practice: '],
    'fr': ['Question sur ma pratique', 'J’ai une question sur ma pratique à la maison : '],
  },
};

const Map<String, _Pair> _client = {
  'thanks': {
    'en': ['Thanks!', 'Thank you, that helps!'],
    'fr': ['Merci!', 'Merci, ça m’aide!'],
  },
  'better': {
    'en': ['It’s going better', 'Things are going better this week.'],
    'fr': ['Ça va mieux', 'Ça va mieux cette semaine.'],
  },
  'hard': {
    'en': ['I had a hard day', 'I had a hard day today. Can we talk about it next time we meet?'],
    'fr': ['Journée difficile', 'J’ai eu une journée difficile aujourd’hui. Pourrions-nous en parler à notre prochaine rencontre?'],
  },
  'pain': {
    'en': ['An exercise hurts', 'One of my exercises is causing pain. Should I change it?'],
    'fr': ['Un exercice fait mal', 'Un de mes exercices me cause de la douleur. Devrais-je le modifier?'],
  },
  'topic': {
    'en': ['For next time', 'Something I’d like to talk about next time we meet: '],
    'fr': ['Pour la prochaine fois', 'Un sujet dont j’aimerais parler à notre prochaine rencontre : '],
  },
  'resched': {
    'en': ['Change my appointment', 'I need to change our next appointment. What times work for you?'],
    'fr': ['Changer mon rendez-vous', 'Je dois changer notre prochain rendez-vous. Quelles plages vous conviennent?'],
  },
};

MessageIdea _pick(_Pair e, bool fr, {String name = '', String date = ''}) {
  final v = e[fr ? 'fr' : 'en']!;
  final text = v[1].replaceAll('{name}', name).replaceAll('{date}', date).replaceAll(' ,', ',');
  return MessageIdea(v[0], text);
}

/// The professional's ideas, most fitting first (same order as the website).
List<MessageIdea> proMessageIdeas({
  required bool fr,
  required String kind,
  required String name,
  DateTime? nextSession,
  bool lastFromThem = false,
  bool hard = false,
  bool quiet = false,
  bool consistent = false,
}) {
  final first = name.trim().split(RegExp(r'\s+')).first;
  final date = nextSession != null && nextSession.isAfter(DateTime.now().subtract(const Duration(days: 1)))
      ? longDate(nextSession, fr)
      : '';
  final keys = <String>[
    if (lastFromThem) 'thanks',
    if (hard) 'hard',
    if (quiet) 'nudge',
    'checkin',
    'plan',
    if (consistent) 'encourage',
    date.isNotEmpty ? 'nextDate' : 'next',
    if (!hard) 'hard',
    if (!quiet) 'nudge',
    if (!consistent) 'encourage',
  ];
  return [
    for (final k in keys)
      _pick(k == 'plan' ? (_proPlan[kind] ?? _proPlan['practice']!) : _pro[k]!, fr, name: first, date: date),
  ];
}

/// The client's ideas (same order as the website).
List<MessageIdea> clientMessageIdeas({required bool fr, required String kind, bool lastFromPro = false}) {
  final keys = <String>[
    if (lastFromPro) 'thanks',
    'better',
    'hard',
    'plan',
    if (kind == 'exercise') 'pain',
    'topic',
    'resched',
  ];
  return [
    for (final k in keys) _pick(k == 'plan' ? (_clientPlan[kind] ?? _clientPlan['practice']!) : _client[k]!, fr),
  ];
}

/// "Tuesday, December 2" / "mardi 2 décembre".
String longDate(DateTime d, bool fr) {
  const enDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  const frDays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
  const enMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  const frMonths = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
  final l = d.toLocal();
  return fr
      ? '${frDays[l.weekday - 1]} ${l.day} ${frMonths[l.month - 1]}'
      : '${enDays[l.weekday - 1]}, ${enMonths[l.month - 1]} ${l.day}';
}

/// Puts [idea] in [ctrl]: the box's text becomes the idea, or the idea is
/// added after what's already written.
void applyMessageIdea(TextEditingController ctrl, MessageIdea idea) {
  final cur = ctrl.text.trimRight();
  final text = cur.isEmpty ? idea.text : '$cur${RegExp(r'[.!?:]$').hasMatch(cur) ? ' ' : '. '}${idea.text}';
  ctrl.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
}

/// A row of idea chips that scrolls sideways. [label] is "Ideas" / "Idées".
class MessageIdeasRow extends StatelessWidget {
  const MessageIdeasRow({super.key, required this.label, required this.ideas, required this.onPick});
  final String label;
  final List<MessageIdea> ideas;
  final ValueChanged<MessageIdea> onPick;

  @override
  Widget build(BuildContext context) {
    if (ideas.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(label.toUpperCase(),
                  style: const TextStyle(fontSize: 10.5, letterSpacing: .6, color: BtwColors.inkSoft)),
            ),
          ),
          for (final it in ideas)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Tooltip(
                message: it.text,
                child: ActionChip(
                  label: Text(it.label, style: const TextStyle(fontSize: 12.5)),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: BtwColors.line),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onPick(it),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
