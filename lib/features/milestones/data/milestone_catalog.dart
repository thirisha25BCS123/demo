import '../../../core/utils/age_calculator.dart';
import '../domain/models.dart';

/// Curated, non-diagnostic developmental milestone catalog for ages 0–5 years
/// across 7 age bands and 5 development areas.
final class MilestoneCatalog {
  const MilestoneCatalog._();

  static const List<MilestoneItem> all = [
    // ── 0–6 months ──────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_0_6_smile',
      title: 'Smiles back at familiar faces',
      description:
          'Lights up with a warm social smile when you talk or smile nearby.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.interaction,
      playTip: 'Pause after smiling and give your baby a few quiet seconds to respond.',
      pediatricianNote:
          'Check in if your baby rarely smiles at people by 3–4 months.',
    ),
    MilestoneItem(
      id: 'ms_0_6_soothe',
      title: 'Settles with a familiar caregiver',
      description: 'Begins calming with a familiar voice, gentle touch, or soothing routine.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.selfRegulation,
      playTip: 'Notice your baby\'s cues and try a calm voice, cuddle, or familiar song.',
      pediatricianNote: 'Babies rely on caregivers for comfort; share questions about soothing with your pediatrician.',
    ),
    MilestoneItem(
      id: 'ms_0_6_head',
      title: 'Holds head steady during tummy time',
      description: 'Lifts head and chest briefly while pushing up on forearms.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.physical,
      playTip: 'Place a rolled towel under the chest and put a high-contrast toy at eye level.',
      pediatricianNote:
          'Mention to your pediatrician if head feels floppy past 4 months.',
    ),
    MilestoneItem(
      id: 'ms_0_6_coos',
      title: 'Coos and makes vowel sounds',
      description: 'Experiments with soft "ooh" and "ahh" sounds in turn-taking chatter.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.speaking,
      playTip: 'Echo your baby\'s coos back warmly to build early conversation rhythm.',
      pediatricianNote: 'Ask about hearing checks if baby does not vocalize or startle at sounds.',
    ),
    MilestoneItem(
      id: 'ms_0_6_voice',
      title: 'Turns toward familiar voices',
      description: 'Pauses, quiets, or turns toward a caregiver\'s voice and everyday sounds.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.listening,
      playTip: 'Talk or sing nearby, pause, and notice how your baby responds to your voice.',
      pediatricianNote: 'Mention hearing or sound-response concerns at your baby\'s checkups.',
    ),
    MilestoneItem(
      id: 'ms_0_6_tracks',
      title: 'Follows moving toys with eyes',
      description:
          'Tracks a face or rattle smoothly from side to side across midline.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.cognitive,
      playTip:
          'Slowly glide a colorful scarf about 10–12 inches from baby\'s eyes.',
      pediatricianNote: 'Discuss with your doctor if one eye consistently drifts or does not track.',
    ),
    MilestoneItem(
      id: 'ms_0_6_rolls',
      title: 'Rolls from tummy to back',
      description:
          'Uses arms and momentum to shift weight and flip onto the back.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.physical,
      playTip: 'Encourage rolling by gently waving a crinkly toy slightly to the side.',
      pediatricianNote: 'Every baby builds rolling in their own order; ask at the 6-month visit if not rolling yet.',
    ),
    MilestoneItem(
      id: 'ms_0_6_reaches',
      title: 'Reaches for and explores toys',
      description:
          'Brings hands together and bats or grasps dangling soft objects.',
      ageBand: AgeBand.m0to6,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Offer safe, washable rings with different textures to grasp and mouth.',
      pediatricianNote: 'Mention if baby strongly favors using only one hand before 6 months.',
    ),

    // ── 6–12 months ─────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_6_12_sits',
      title: 'Sits without support',
      description: 'Balances steadily on the floor while turning to grab toys.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.physical,
      playTip: 'Surround baby with cushions and offer toys slightly out of reach to build core strength.',
      pediatricianNote:
          'Talk to your doctor if baby cannot sit with support by 9 months.',
    ),
    MilestoneItem(
      id: 'ms_6_12_preferences',
      title: 'Shows clear likes and dislikes',
      description: 'Uses facial expressions, sounds, or body movements to show how an experience feels.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.expression,
      playTip: 'Name what you notice gently: "That made you smile" or "That sound surprised you."',
      pediatricianNote: 'Share questions about your baby\'s emotional cues during routine visits.',
    ),
    MilestoneItem(
      id: 'ms_6_12_babbles',
      title: 'Babbles consonant strings',
      description:
          'Repeats rhythmic sounds like "bababa", "mamama", or "dadada".',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.speaking,
      playTip: 'Narrate daily routines—diaper changes, snacks, and walks—in short clear phrases.',
      pediatricianNote: 'Check in if babbling hasn\'t begun by 9–10 months.',
    ),
    MilestoneItem(
      id: 'ms_6_12_words',
      title: 'Recognizes familiar words',
      description: 'Looks toward a familiar person or object when you name it during a routine.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.understanding,
      playTip: 'Name a favorite toy or snack, pause, and give your baby time to look or reach.',
      pediatricianNote: 'Share questions about hearing or understanding familiar words with your pediatrician.',
    ),
    MilestoneItem(
      id: 'ms_6_12_peekaboo',
      title: 'Enjoys peek-a-boo & hidden toys',
      description:
          'Looks for a toy dropped under a cloth, building object permanence.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Hide a favorite block halfway under a napkin, then gradually cover more of it.',
      pediatricianNote: 'Mention if baby does not look where you hide an object by 10–12 months.',
    ),
    MilestoneItem(
      id: 'ms_6_12_waves',
      title: 'Waves bye-bye or claps hands',
      description:
          'Copies familiar social gestures during greetings and songs.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.interaction,
      playTip: 'Sing "If You\'re Happy and You Know It" and wave warmly during every goodbye.',
      pediatricianNote: 'Share with your pediatrician if no gestures like waving or pointing emerge by 12 months.',
    ),
    MilestoneItem(
      id: 'ms_6_12_pincer',
      title: 'Picks up small foods with thumb & finger',
      description: 'Uses an emerging pincer grasp for safe, soft finger foods.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.physical,
      playTip: 'Offer pea-sized soft fruit pieces on a high-chair tray under close supervision.',
      pediatricianNote: 'Ask if baby keeps fists tightly clenched or avoids grasping objects.',
    ),
    MilestoneItem(
      id: 'ms_6_12_responds_name',
      title: 'Turns when hearing own name',
      description:
          'Looks toward caregivers when called softly from across the room.',
      ageBand: AgeBand.m6to12,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.interaction,
      playTip: 'Call baby\'s name playfully before showing a favorite toy or smiling.',
      pediatricianNote: 'Always mention if your baby consistently does not respond to their name by 9–12 months.',
    ),

    // ── 12–18 months ────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_12_18_walks',
      title: 'Takes first independent steps',
      description:
          'Walks across a room without holding onto furniture or hands.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.physical,
      playTip:
          'Encourage short walks between two seated caregivers with open arms.',
      pediatricianNote: 'Consult your pediatrician if not walking independently by 18 months.',
    ),
    MilestoneItem(
      id: 'ms_12_18_confidence',
      title: 'Tries familiar tasks with encouragement',
      description: 'Explores a new toy or routine, then looks to a caregiver for reassurance or celebration.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.confidence,
      playTip: 'Stay close while your toddler tries something new and celebrate their effort.',
      pediatricianNote: 'Temperament varies; ask your pediatrician about persistent worries that limit everyday play.',
    ),
    MilestoneItem(
      id: 'ms_12_18_points',
      title: 'Points to show something interesting',
      description: 'Points with an index finger and checks back to share the moment with you.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.interaction,
      playTip: 'Follow your toddler\'s point, name the object enthusiastically, and describe it.',
      pediatricianNote:
          'Joint pointing is a key milestone; mention if absent by 18 months.',
    ),
    MilestoneItem(
      id: 'ms_12_18_words',
      title: 'Says 3–10 recognizable words',
      description: 'Uses consistent words (besides mama/dada) for favorite people or things.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.speaking,
      playTip: 'Label objects during play ("blue cup", "soft dog") and celebrate every attempt.',
      pediatricianNote: 'Talk with your doctor if your child says fewer than 3 words by 15–18 months.',
    ),
    MilestoneItem(
      id: 'ms_12_18_cup',
      title: 'Drinks from an open cup with spills',
      description: 'Holds a small cup with two hands and tips it carefully toward the mouth.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.physical,
      playTip: 'Practice with a tiny splash of water in the tub or during seated snack time.',
      pediatricianNote: 'Ask about feeding support if swallowing or holding utensils is consistently difficult.',
    ),
    MilestoneItem(
      id: 'ms_12_18_follows_step',
      title: 'Follows simple 1-step directions',
      description: 'Understands phrases like "Bring me the ball" or "Put it in the bowl."',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.understanding,
      playTip: 'Pair short directions with a gentle gesture at first, then try words alone.',
      pediatricianNote: 'Check in if your child doesn\'t seem to understand familiar everyday requests.',
    ),
    MilestoneItem(
      id: 'ms_12_18_communicates',
      title: 'Shares needs with gestures and sounds',
      description: 'Points, reaches, or uses a sound or word to ask for help or share interest.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.communication,
      playTip: 'Pause during a favorite game so your toddler can gesture, vocalize, or try a word to continue.',
      pediatricianNote: 'Talk with your pediatrician if your child is not using gestures to communicate.',
    ),
    MilestoneItem(
      id: 'ms_12_18_imitates',
      title: 'Copies everyday chores in play',
      description: 'Pretends to sweep, stir a pot, talk on a phone, or feed a teddy bear.',
      ageBand: AgeBand.m12to18,
      domain: DevelopmentalDomain.cognitive,
      playTip:
          'Hand over a wooden spoon and plastic bowl while you cook together.',
      pediatricianNote: 'Mention if your toddler rarely imitates actions or sounds during play.',
    ),

    // ── 18–24 months ────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_18_24_phrases',
      title: 'Combines two words together',
      description: 'Links words like "more milk", "daddy go", or "big truck".',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.speaking,
      playTip: 'Expand single words gently: when they say "ball", respond "Yes, red ball!"',
      pediatricianNote: 'Share with your pediatrician if two-word phrases haven\'t appeared by 24 months.',
    ),
    MilestoneItem(
      id: 'ms_18_24_trust',
      title: 'Seeks a familiar caregiver for comfort',
      description: 'Checks in with a trusted adult when unsure, then returns to exploring.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.relationships,
      playTip: 'Stay nearby as your toddler explores a new toy or place, offering a calm smile when they look back.',
      pediatricianNote: 'Share questions about connection or comfort-seeking with your pediatrician.',
    ),
    MilestoneItem(
      id: 'ms_18_24_kicks',
      title: 'Kicks a ball forward',
      description:
          'Balances on one foot briefly to swing the other toward a soft ball.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.physical,
      playTip: 'Set up two pillows as a wide goal and take turns kicking back and forth.',
      pediatricianNote:
          'Mention persistent tripping, toe-walking, or uneven gait.',
    ),
    MilestoneItem(
      id: 'ms_18_24_tower',
      title: 'Stacks 4 or more blocks',
      description:
          'Lines up and balances blocks carefully to build a short tower.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Count each block aloud and cheer dramatically when the tower tumbles!',
      pediatricianNote: 'Ask your doctor if your child struggles to grasp or stack sturdy blocks.',
    ),
    MilestoneItem(
      id: 'ms_18_24_empathy',
      title: 'Notices when others are upset',
      description: 'Pauses, looks closely, or offers a hug or toy when someone looks sad.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.recognition,
      playTip: 'Name emotions in picture books ("Bear feels surprised", "Bunny feels cozy").',
      pediatricianNote: 'Discuss social connection questions openly at your 2-year well-child visit.',
    ),
    MilestoneItem(
      id: 'ms_18_24_spoon',
      title: 'Eats with a spoon comfortably',
      description:
          'Scoops thick foods like yogurt or oatmeal with growing confidence.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.physical,
      playTip: 'Offer thick foods that cling easily to the spoon to reward practice.',
      pediatricianNote: 'Mention if your toddler refuses almost all textures or avoids self-feeding.',
    ),
    MilestoneItem(
      id: 'ms_18_24_body_parts',
      title: 'Points to 3+ body parts',
      description:
          'Shows nose, eyes, tummy, or toes when asked during songs or books.',
      ageBand: AgeBand.m18to24,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.understanding,
      playTip:
          'Play "Head, Shoulders, Knees and Toes" slowly in front of a mirror.',
      pediatricianNote: 'Ask about hearing or speech evaluation if losing previously learned words.',
    ),

    // ── 2–3 years ───────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_2_3_feelings',
      title: 'Begins to notice simple feelings',
      description: 'Recognizes familiar emotions in faces, stories, or everyday moments.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.recognition,
      playTip: 'Look at a picture book together and gently name how a character might feel.',
      pediatricianNote: 'Children learn feeling words at different paces; bring any concerns to a routine visit.',
    ),
    MilestoneItem(
      id: 'ms_2_3_sentences',
      title: 'Uses short 3-word sentences',
      description: 'Expresses ideas like "I want juice" or "Look at doggy!"',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.speaking,
      playTip: 'Ask open-ended choices ("Do you want the blue cup or green cup?") during meals.',
      pediatricianNote: 'Check in if speech is difficult for familiar adults to understand most of the time.',
    ),
    MilestoneItem(
      id: 'ms_2_3_two_steps',
      title: 'Follows two-step directions',
      description: 'Carries out familiar two-part requests, such as getting a toy and bringing it to you.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.understanding,
      playTip: 'Make a simple game of two actions: "Pick up the ball, then put it in the basket."',
      pediatricianNote: 'Ask your pediatrician if familiar, simple directions are consistently hard to follow.',
    ),
    MilestoneItem(
      id: 'ms_2_3_jumps',
      title: 'Jumps off the ground with both feet',
      description: 'Crouches and springs upward leaving the floor briefly with both feet.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.physical,
      playTip: 'Tape paper "puddles" on the floor and hop over them together like frogs.',
      pediatricianNote: 'Mention if running or climbing stairs remains unusually unsteady by age 3.',
    ),
    MilestoneItem(
      id: 'ms_2_3_sorts',
      title: 'Sorts shapes and colors',
      description:
          'Groups toys, blocks, or socks by matching color, size, or shape.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Invite your child to match clean socks or sort measuring cups by size.',
      pediatricianNote: 'Share any concerns about problem-solving or losing previously learned skills.',
    ),
    MilestoneItem(
      id: 'ms_2_3_turns',
      title: 'Begins taking turns in play',
      description: 'Joins short turn-taking games like rolling cars or simple board games.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.cooperation,
      playTip: 'Use a timer or sing a quick verse ("My turn, your turn!") to make waiting playful.',
      pediatricianNote: 'Mention if your child shows very little interest in playing near peers.',
    ),
    MilestoneItem(
      id: 'ms_2_3_sharing',
      title: 'Begins sharing with adult support',
      description: 'Offers a toy or takes a brief turn when a caregiver helps guide the play.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.sharing,
      playTip: 'Use two similar toys and model asking, waiting, and offering one back.',
      pediatricianNote: 'Sharing develops gradually; ask your pediatrician about any broader social concerns.',
    ),
    MilestoneItem(
      id: 'ms_2_3_pages',
      title: 'Turns book pages one at a time',
      description: 'Shows growing finger control while exploring favorite picture books.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.physical,
      playTip: 'Pause before turning each page and ask, "What do you think happens next?"',
      pediatricianNote: 'Ask about fine-motor support if hand coordination lags significantly.',
    ),
    MilestoneItem(
      id: 'ms_2_3_pretend',
      title: 'Plays simple pretend stories',
      description: 'Creates mini-scenes like hosting a picnic, driving a bus, or doctor play.',
      ageBand: AgeBand.y2to3,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Keep a basket of safe props—scarves, empty boxes, and toy dishes—within reach.',
      pediatricianNote:
          'Talk to your pediatrician if pretend play has not emerged by age 3.',
    ),

    // ── 3–4 years ───────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_3_4_why',
      title: 'Asks "why", "who", and "how" questions',
      description: 'Explores the world curiously and follows back-and-forth conversations.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.communication,
      playTip: 'Respond with playful wonder: "That\'s a great question—what do you think?"',
      pediatricianNote: 'Check in if your child struggles to tell simple stories or be understood by strangers.',
    ),
    MilestoneItem(
      id: 'ms_3_4_story_questions',
      title: 'Answers simple questions about a story',
      description: 'Listens to a short familiar story and answers a question about what happened.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.understanding,
      playTip: 'Pause during a favorite picture book and ask what a character is doing.',
      pediatricianNote: 'Share concerns about understanding or answering everyday questions with your pediatrician.',
    ),
    MilestoneItem(
      id: 'ms_3_4_pedal',
      title: 'Balances on a scooter or pedals a trike',
      description: 'Coordinates leg pushing, steering, and balance outdoors.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.physical,
      playTip: 'Set up gentle chalk pathways on the sidewalk for wide turns and stop-and-go games.',
      pediatricianNote:
          'Mention frequent falls or avoidance of active gross-motor play.',
    ),
    MilestoneItem(
      id: 'ms_3_4_feelings',
      title: 'Names big feelings with words',
      description: 'Starts saying "I\'m mad", "I\'m scared", or "I\'m proud" instead of only crying.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.expression,
      playTip: 'Practice calm-down breaths ("smell the flower, blow the candle") during calm moments.',
      pediatricianNote: 'Discuss extreme distress with transitions or persistent sleep/social struggles.',
    ),
    MilestoneItem(
      id: 'ms_3_4_draws',
      title: 'Draws a circle & holds crayons well',
      description: 'Copies basic circles or lines and starts making recognizable doodles.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.physical,
      playTip: 'Use chunky crayons or sidewalk chalk to build comfortable finger grip naturally.',
      pediatricianNote: 'Ask about grip support if drawing or holding utensils causes frustration.',
    ),
    MilestoneItem(
      id: 'ms_3_4_counts',
      title: 'Counts up to 5 objects aloud',
      description:
          'Points to items one by one while counting snacks, stairs, or toys.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Touch each blueberry or step together while counting slowly out loud.',
      pediatricianNote: 'Remember exposure varies widely; ask at the 4-year visit with any questions.',
    ),
    MilestoneItem(
      id: 'ms_3_4_friends',
      title: 'Plays cooperatively with other kids',
      description: 'Shares ideas, negotiates roles, and laughs with peers during group play.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.cooperation,
      playTip: 'Arrange short, low-pressure playdates with one friend and a simple craft or ball game.',
      pediatricianNote:
          'Talk with your doctor if your child avoids all peer interaction.',
    ),
    MilestoneItem(
      id: 'ms_3_4_shares',
      title: 'Shares toys with gentle reminders',
      description: 'Can take turns or share materials during play with a little adult help.',
      ageBand: AgeBand.y3to4,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.sharing,
      playTip: 'Try a short building game with shared blocks and praise each turn or offer.',
      pediatricianNote: 'Children learn sharing at different paces; bring ongoing concerns to a routine visit.',
    ),

    // ── 4–5 years ───────────────────────────────────────────────────────────
    MilestoneItem(
      id: 'ms_4_5_friendships',
      title: 'Builds friendships through shared play',
      description: 'Joins group games, remembers playmates, and works through small disagreements with support.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.social,
      socialSkill: SocialSkill.relationships,
      playTip: 'Offer a cooperative game where children can choose roles and solve a small challenge together.',
      pediatricianNote: 'Talk with your pediatrician if making or keeping connections feels persistently difficult.',
    ),
    MilestoneItem(
      id: 'ms_4_5_story',
      title: 'Retells a story in sequence',
      description:
          'Shares what happened first, next, and last using clear sentences.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.language,
      languageSkill: LanguageSkill.communication,
      playTip: 'At bedtime, take turns telling three-sentence stories about your favorite part of the day.',
      pediatricianNote: 'Consult your pediatrician if sentences remain very short or unclear.',
    ),
    MilestoneItem(
      id: 'ms_4_5_hops',
      title: 'Hops on one foot & catches a ball',
      description:
          'Shows stronger balance, agility, and hand-eye coordination.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.physical,
      playTip: 'Play "statue freeze dance" and practice gentle two-handed bounce catches.',
      pediatricianNote: 'Mention difficulty with balance or coordinating both sides of the body.',
    ),
    MilestoneItem(
      id: 'ms_4_5_name',
      title: 'Writes or recognizes letters in name',
      description: 'Spots familiar letters on signs and begins tracing letters from their name.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Go on an "alphabet hunt" on cereal boxes, street signs, and favorite book covers.',
      pediatricianNote: 'Reading readiness varies gently across children; avoid pressure and keep it playful.',
    ),
    MilestoneItem(
      id: 'ms_4_5_rules',
      title: 'Follows simple game rules & helps tidy',
      description: 'Accepts gentle rules, waits patiently for turns, and pitches in on routines.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.emotional,
      emotionalSkill: EmotionalSkill.selfRegulation,
      playTip: 'Play matching card games or "beat the cleanup song" together.',
      pediatricianNote: 'Share ongoing impulse or emotional-regulation concerns with your pediatrician.',
    ),
    MilestoneItem(
      id: 'ms_4_5_scissors',
      title: 'Uses child-safe scissors with control',
      description:
          'Snips paper along straight or slightly curved lines safely.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.physical,
      playTip: 'Start by snipping playdough snakes—it builds hand strength before paper.',
      pediatricianNote:
          'Check in if bilateral hand coordination feels unusually tricky.',
    ),
    MilestoneItem(
      id: 'ms_4_5_time',
      title: 'Understands morning, afternoon & tomorrow',
      description: 'Talks about yesterday\'s outing, daily routines, and upcoming events.',
      ageBand: AgeBand.y4to5,
      domain: DevelopmentalDomain.cognitive,
      playTip: 'Use a simple fridge picture chart showing wake-up, play, dinner, and bedtime.',
      pediatricianNote: 'Ask your pediatrician during kindergarten-readiness checkups for tailored tips.',
    ),
  ];

  static MilestoneItem? byId(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }

  static List<MilestoneItem> forBand(AgeBand band) =>
      all.where((m) => m.ageBand == band).toList();

  static List<MilestoneItem> forDomain(DevelopmentalDomain domain) =>
      all.where((m) => m.domain == domain).toList();
}
