import '../../milestones/domain/models.dart';
import '../domain/education_article.dart';

final class EducationArticleCatalog {
  const EducationArticleCatalog._();

  static const List<DevelopmentalDomain> domains = [
    DevelopmentalDomain.physical,
    DevelopmentalDomain.cognitive,
    DevelopmentalDomain.language,
    DevelopmentalDomain.emotional,
  ];

  static const List<EducationArticle> all = [
    EducationArticle(
      id: 'education_physical_everyday_movement',
      domain: DevelopmentalDomain.physical,
      title: 'Movement is learning',
      summary:
          'How everyday movement helps young children explore strength, balance, and coordination.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Skills grow through practice',
          paragraphs: [
            'From reaching and rolling to running and drawing, children build movement skills through repeated chances to explore. Development includes many kinds of movement, and children do not all gain skills on the same day.',
            'Notice what your child is trying and how a skill changes over time. The CDC milestone checklists organize examples by age and can support conversations with a health professional; they are not a substitute for validated developmental screening.',
          ],
        ),
        EducationArticleSection(
          heading: 'Make room for safe exploration',
          paragraphs: [
            'Simple, age-appropriate play can invite children to reach, carry, stack, dance, and move between spaces. Stay close enough to supervise and adapt the play space to your child’s abilities.',
          ],
        ),
      ],
      parentIdeas: [
        'Offer a clear, supervised space for floor play and movement.',
        'Describe what your child is doing instead of asking for a performance.',
      ],
      sourceName: 'CDC — Developmental Milestones',
      sourceUrl: 'https://www.cdc.gov/act-early/milestones/index.html',
    ),
    EducationArticle(
      id: 'education_physical_balance_coordination',
      domain: DevelopmentalDomain.physical,
      title: 'Balance and coordination take time',
      summary:
          'Support big-body skills with playful movement, patience, and thoughtful supervision.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Growing control, one attempt at a time',
          paragraphs: [
            'Running, climbing, kicking, and catching combine balance, strength, and timing. Preschoolers may be eager to try new challenges before their judgment is ready to match their growing movement skills.',
            'Choose activities that fit the child and setting, and supervise closely around roads, water, playground equipment, and other hazards. There is no need to push a child to master a skill before they are ready.',
          ],
        ),
        EducationArticleSection(
          heading: 'Follow your child’s interest',
          paragraphs: [
            'A short dance, rolling a soft ball back and forth, or walking along a wide floor line can make movement enjoyable without turning play into a test.',
          ],
        ),
      ],
      parentIdeas: [
        'Try a slow follow-the-leader game with simple movements.',
        'Use soft, age-appropriate equipment and keep active play supervised.',
      ],
      sourceName: 'AAP HealthyChildren — Movement Milestones in Preschoolers',
      sourceUrl:
          'https://www.healthychildren.org/English/ages-stages/preschool/Pages/Movement-Milestones-in-Preschoolers.aspx',
    ),
    EducationArticle(
      id: 'education_cognitive_play_problem_solving',
      domain: DevelopmentalDomain.cognitive,
      title: 'Play is practice for problem-solving',
      summary:
          'Open-ended play gives children a low-pressure place to test ideas and try again.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Thinking grows in ordinary moments',
          paragraphs: [
            'Building, sorting, pretend play, and simple puzzles invite children to plan, remember, compare, and adjust. When a tower tips or a puzzle piece does not fit, children get a chance to experiment with another idea.',
            'Executive function and self-regulation skills develop over time. A caring adult can make practice easier by offering a manageable challenge, a predictable routine, and time for the child to attempt a solution.',
          ],
        ),
        EducationArticleSection(
          heading: 'Let curiosity lead',
          paragraphs: [
            'Follow the child’s questions. A short answer, a shared observation, or looking up a child-friendly book together can turn “why?” into a relaxed learning moment.',
          ],
        ),
      ],
      parentIdeas: [
        'Offer a few large, safe objects to sort, stack, or use in pretend play.',
        'Ask “What could we try?” and allow time for the child to think.',
      ],
      sourceName:
          'Harvard Center on the Developing Child — Executive Function',
      sourceUrl:
          'https://developingchild.harvard.edu/resource-collections/executive-function-resources/',
    ),
    EducationArticle(
      id: 'education_cognitive_curiosity',
      domain: DevelopmentalDomain.cognitive,
      title: 'Nurture curiosity without rushing',
      summary:
          'Answer questions simply, notice patterns together, and keep learning playful.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Questions are an invitation',
          paragraphs: [
            'Young children learn by noticing what happens around them. Clear, brief explanations and chances to explore can help them connect new ideas to familiar routines.',
            'Children develop at different paces, so early learning is not a race. Follow the child’s interests and avoid turning everyday play into pressure to perform.',
          ],
        ),
        EducationArticleSection(
          heading: 'Make thinking visible',
          paragraphs: [
            'Describe what you notice: “These two blocks are the same shape,” or “The ball rolled farther on this side.” This gives children language for comparing and invites them to share their own observations.',
          ],
        ),
      ],
      parentIdeas: [
        'Sort a few large toys by color or shape together.',
        'Read a picture book and pause to wonder what might happen next.',
      ],
      sourceName:
          'AAP HealthyChildren — Cognitive Development in Preschool Children',
      sourceUrl:
          'https://www.healthychildren.org/English/ages-stages/preschool/Pages/Cognitive-Development-In-Preschool-Children.aspx',
    ),
    EducationArticle(
      id: 'education_language_back_and_forth',
      domain: DevelopmentalDomain.language,
      title: 'Back-and-forth talk builds communication',
      summary:
          'Responding to sounds, gestures, and words helps make everyday exchanges meaningful.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Communication starts before words',
          paragraphs: [
            'Babies communicate with sounds, facial expressions, and gestures long before they can speak. Pausing to notice and respond gives them a reason to keep connecting with you.',
            'Speech and language skills develop along a progression, but children vary. Talk with your child’s health professional if you have a concern; hearing is one part of communication development that may be considered.',
          ],
        ),
        EducationArticleSection(
          heading: 'Make conversation a shared activity',
          paragraphs: [
            'Follow the child’s attention, name what you are both looking at, and leave a little quiet space for a response. Use the language or languages your family speaks comfortably.',
          ],
        ),
      ],
      parentIdeas: [
        'Copy a baby’s sound, smile, or gesture and wait for their next turn.',
        'Narrate a familiar routine with a few clear, warm words.',
      ],
      sourceName: 'NIDCD — Speech and Language Developmental Milestones',
      sourceUrl: 'https://www.nidcd.nih.gov/health/speech-and-language',
    ),
    EducationArticle(
      id: 'education_language_reading_singing',
      domain: DevelopmentalDomain.language,
      title: 'Stories, songs, and shared attention',
      summary:
          'Reading and singing together can make language warm, playful, and part of daily life.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'There is no one right way to share a book',
          paragraphs: [
            'A short story, a familiar song, or talking about pictures gives children chances to hear words connected to people and things they know. Repeating a favorite is welcome; children often enjoy noticing the same details again.',
            'You can point, describe, ask a simple question, and give the child time to respond in their own way. The goal is connection, not finishing every page.',
          ],
        ),
        EducationArticleSection(
          heading: 'Follow the child’s lead',
          paragraphs: [
            'If a child points to one picture, pause there. Naming what they notice and responding to their sounds or words turns a book into a shared conversation.',
          ],
        ),
      ],
      parentIdeas: [
        'Let your child choose a book or song to repeat.',
        'Pause during a familiar story and let your child fill in a sound, gesture, or word.',
      ],
      sourceName:
          'Harvard Center on the Developing Child — Serve and Return',
      sourceUrl: 'https://developingchild.harvard.edu/key-concept/serve-and-return/',
    ),
    EducationArticle(
      id: 'education_emotional_name_feelings',
      domain: DevelopmentalDomain.emotional,
      title: 'Name feelings and offer calm support',
      summary:
          'Children learn about emotions with patient adults who notice, name, and guide.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Feelings can be big before words are ready',
          paragraphs: [
            'A young child may show frustration, worry, or excitement through actions before they can explain what is happening. Naming the feeling gently can help a child connect an experience with words.',
            'Stay kind and steady while keeping clear safety limits. Comfort does not mean every behavior is okay; it means the child is supported while learning what to do next.',
          ],
        ),
        EducationArticleSection(
          heading: 'Connection supports regulation',
          paragraphs: [
            'Responsive back-and-forth interactions—such as noticing a child’s cue and answering with attention, words, or comfort—help build a foundation for emotional well-being and communication.',
          ],
        ),
      ],
      parentIdeas: [
        'Try: “You seem disappointed. I’m here with you.”',
        'Offer two simple choices when a child is ready to rejoin an activity.',
      ],
      sourceName: 'AAP HealthyChildren — Emotional Development in Preschoolers',
      sourceUrl:
          'https://www.healthychildren.org/English/ages-stages/preschool/Pages/Emotional-Development-in-Preschoolers.aspx',
    ),
    EducationArticle(
      id: 'education_emotional_pretend_play',
      domain: DevelopmentalDomain.emotional,
      title: 'Pretend play gives feelings a voice',
      summary:
          'Imaginative play lets young children explore ideas, roles, and emotions at their own pace.',
      readingMinutes: 3,
      sections: [
        EducationArticleSection(
          heading: 'Play can tell you what is on a child’s mind',
          paragraphs: [
            'In pretend play, children may act out familiar routines or invent characters and stories. A caregiver can join gently, listen, and notice themes without taking over or insisting on an explanation.',
            'If a story or imagined situation frightens a child, reassure them rather than teasing or dismissing the feeling. Keep explanations simple and suited to the child’s age.',
          ],
        ),
        EducationArticleSection(
          heading: 'Let the child direct the story',
          paragraphs: [
            'Offer a toy or ask, “What happens next?” Then follow the child’s lead. A pretend game can be a relaxed opening to talk about a change, a new place, or a feeling.',
          ],
        ),
      ],
      parentIdeas: [
        'Invite a favorite toy to join a simple everyday routine in pretend play.',
        'Reflect a feeling you notice in the story, without correcting the child’s play.',
      ],
      sourceName: 'AAP HealthyChildren — Emotional Development in Preschoolers',
      sourceUrl:
          'https://www.healthychildren.org/English/ages-stages/preschool/Pages/Emotional-Development-in-Preschoolers.aspx',
    ),
  ];

  static EducationArticle? findById(String id) {
    for (final article in all) {
      if (article.id == id) return article;
    }
    return null;
  }
}
