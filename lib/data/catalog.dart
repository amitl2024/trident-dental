import 'package:flutter/material.dart';

class Treatment {
  final String name;
  final int price;
  final IconData icon;
  const Treatment(this.name, this.price, this.icon);
}

const treatments = <Treatment>[
  Treatment('Consultation', 300, Icons.forum_outlined),
  Treatment('Cleaning', 1200, Icons.auto_awesome_outlined),
  Treatment('Filling', 1500, Icons.healing_outlined),
  Treatment('Root canal', 5500, Icons.account_tree_outlined),
  Treatment('Extraction', 1000, Icons.remove_circle_outline),
  Treatment('Crown / cap', 6000, Icons.workspace_premium_outlined),
  Treatment('X-ray', 300, Icons.photo_camera_back_outlined),
  Treatment('Braces check', 500, Icons.linear_scale),
  Treatment('Denture', 8000, Icons.sentiment_satisfied_alt_outlined),
  Treatment('Whitening', 4000, Icons.wb_sunny_outlined),
];

int priceOf(String t) => treatments.firstWhere((e) => e.name == t, orElse: () => const Treatment('', 0, Icons.circle)).price;

const medicines = <String>[
  'Amoxicillin 500 mg',
  'Amoxicillin + Clavulanate 625 mg',
  'Metronidazole 400 mg',
  'Ibuprofen 400 mg',
  'Paracetamol 650 mg',
  'Aceclofenac + Paracetamol',
  'Ketorolac 10 mg',
  'Pantoprazole 40 mg',
  'Chlorhexidine mouthwash',
  'Vitamin B-complex',
  'Lignocaine gel',
  'Sensitive toothpaste',
];

const doses = ['1-0-1', '1-1-1', '1-0-0', '0-0-1', 'When pain'];
const whens = ['After food', 'Before food', 'Rinse'];
const dayOptions = [3, 5, 7, 10];

const alertOptions = ['Diabetes', 'BP', 'Heart', 'Allergy', 'Pregnant', 'Blood thinner', 'Asthma', 'Thyroid'];

const visitReasons = ['Check-up', 'Tooth pain', 'Cleaning', 'Root canal', 'Filling', 'Extraction', 'Follow-up', 'Braces'];

class ExpenseCat {
  final String name;
  final IconData icon;
  final Color color;
  const ExpenseCat(this.name, this.icon, this.color);
}

/// The name shown on screens, printed papers and WhatsApp messages.
const clinicName = 'Infernos Clinic';

const expenseCats = <ExpenseCat>[
  ExpenseCat('Rent', Icons.home_work_outlined, Color(0xFF1A5BA6)),
  ExpenseCat('Salary', Icons.badge_outlined, Color(0xFF7A5BA8)),
  ExpenseCat('Material', Icons.inventory_2_outlined, Color(0xFFA3460A)),
  ExpenseCat('Lab', Icons.science_outlined, Color(0xFF0E7C8A)),
  ExpenseCat('Electricity', Icons.bolt_outlined, Color(0xFFA8275F)),
  ExpenseCat('Other', Icons.more_horiz, Color(0xFF626D8A)),
];

ExpenseCat catOf(String n) => expenseCats.firstWhere((c) => c.name == n, orElse: () => expenseCats.last);

const consentText =
    'I agree to the dental check-up and treatment explained to me by the doctor. '
    'I have told the clinic about my health problems and medicines. '
    'I understand the cost, the possible pain or swelling after treatment, and that results can differ. '
    'I allow the clinic to keep my records and X-rays safely.\n\n'
    'मला डॉक्टरांनी समजावून सांगितलेल्या दातांच्या तपासणी व उपचारास माझी संमती आहे. '
    'माझे आजार व औषधे मी क्लिनिकला सांगितली आहेत.';
