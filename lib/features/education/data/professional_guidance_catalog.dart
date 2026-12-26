final class ProfessionalGuidanceResource {
  const ProfessionalGuidanceResource({
    required this.title,
    required this.organization,
    required this.region,
    required this.description,
    required this.url,
    required this.actionLabel,
  });

  final String title;
  final String organization;
  final String region;
  final String description;
  final String url;
  final String actionLabel;
}

final class ProfessionalGuidanceCatalog {
  const ProfessionalGuidanceCatalog._();

  static const List<ProfessionalGuidanceResource> resources = [
    ProfessionalGuidanceResource(
      title: 'What to do if you are concerned',
      organization: 'Centers for Disease Control and Prevention (CDC)',
      region: 'General information',
      description: 'Steps for talking with your child’s doctor and asking about developmental screening or evaluation.',
      url: 'https://www.cdc.gov/act-early/families/concerned.html',
      actionLabel: 'Read CDC guidance',
    ),
    ProfessionalGuidanceResource(
      title: 'Early intervention contacts',
      organization: 'Centers for Disease Control and Prevention (CDC)',
      region: 'United States: state and territory directory',
      description: 'Find local early intervention program contact details, including phone numbers. Availability and eligibility vary by location.',
      url: 'https://www.cdc.gov/act-early/early-intervention/contact-information-by-state.html',
      actionLabel: 'Find local contacts',
    ),
    ProfessionalGuidanceResource(
      title: 'Find a speech or hearing professional',
      organization: 'American Speech-Language-Hearing Association (ASHA)',
      region: 'United States directory',
      description: 'Search for speech-language pathologists and audiologists. Confirm credentials, services, location, and coverage directly.',
      url: 'https://www.asha.org/profind/',
      actionLabel: 'Search the directory',
    ),
    ProfessionalGuidanceResource(
      title: 'Speech and language information',
      organization: 'National Institute on Deafness and Other Communication Disorders (NIDCD)',
      region: 'Health information',
      description: 'Learn about speech, language, and hearing development and when a professional evaluation may help.',
      url: 'https://www.nidcd.nih.gov/health/speech-and-language',
      actionLabel: 'Explore NIDCD information',
    ),
  ];
}
