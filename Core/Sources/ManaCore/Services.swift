// SPDX-License-Identifier: GPL-2.0-or-later
// Actual in-game services: Doctor Conlin Locke, the public hospital, and bookable services in
// shops and community buildings. Prices are representative NZ prices, December 2026; public
// hospital care is free. Every venue states its access features in words, because this is an
// audio game: step-free entry, accessible toilets, hearing loops, large print/braille, quiet
// rooms, support people, guide dogs, NZSL interpreters and staff who can guide you are named
// rather than assumed. Appointments are saved, can be attended, rescheduled by cancelling and
// rebooking, or cancelled. No real medical advice is given; consultations are story scenes.
import Foundation

public struct GameAppointment: Codable, Equatable {
    public var id: String
    public var serviceID: String
    public var title: String
    public var place: String
    public var day: Int
    public var minutes: Int          // time of day
    public var duration: Int
    public var priceCents: Int
    public var accessNotes: String
    public init(id: String, serviceID: String, title: String, place: String, day: Int, minutes: Int, duration: Int, priceCents: Int, accessNotes: String) {
        self.id = id; self.serviceID = serviceID; self.title = title; self.place = place
        self.day = day; self.minutes = minutes; self.duration = duration; self.priceCents = priceCents; self.accessNotes = accessNotes
    }
    public var whenText: String { "day \(day) at \(ServiceCatalogue.timeText(minutes))" }
    public var label: String { "\(title), \(place), \(whenText), \(duration) minutes, \(priceCents == 0 ? "free" : MoneyText.format(cents: priceCents))" }
}

public struct GameService {
    public let id: String
    public let name: String
    public let place: String
    public let category: String
    public let cents: Int
    public let minutes: Int
    public let desc: String
    public let outcome: String
    public let access: String
    public let mood: Double
    public let energy: Double
    public let hygiene: Double
    public var priceText: String { cents == 0 ? "free" : MoneyText.format(cents: cents) }
    public var label: String { "\(name), \(priceText), \(minutes) minutes" }
}

public enum ServiceCatalogue {
    public static let doctorAccess = "Step-free entrance with automatic doors, tactile paving from the footpath, accessible toilet, hearing loop at reception, large-print and braille forms, quiet waiting corner, support person and guide dog welcome, and staff can guide you to the room and read letters aloud."
    public static let hospitalAccess = "Step-free entrances and lifts to every floor, accessible toilets and changing places, tactile wayfinding and audio announcements, hearing loops, large-print and braille signs, quiet room, NZSL interpreter can be booked, support person and guide dog welcome, mobility parking and a hospital shuttle. Ask at the main desk and a staff member or volunteer will guide you."
    public static let shopAccess = "Step-free entry, wide aisles, accessible toilet nearby, large-print price list, staff happy to guide you and describe everything aloud, support person and guide dog welcome."

    private static func s(_ id: String, _ name: String, _ place: String, _ category: String, _ cents: Int, _ minutes: Int,
                          _ desc: String, _ outcome: String, access: String = shopAccess,
                          mood: Double = 6, energy: Double = 0, hygiene: Double = 0) -> GameService {
        GameService(id: id, name: name, place: place, category: category, cents: cents, minutes: minutes,
                    desc: desc, outcome: outcome, access: access, mood: mood, energy: energy, hygiene: hygiene)
    }

    public static let doctor: [GameService] = [
        s("gp_standard", "Doctor's appointment with Doctor Conlin Locke, standard", "the medical centre", "Doctor Conlin Locke", 6500, 15,
          "A standard 15-minute appointment with Doctor Conlin Locke. Bring your list of questions and medicines.",
          "Doctor Conlin Locke listens carefully, explains everything in plain words, checks what matters today, and agrees the next steps with you. Your summary can be read aloud, emailed in large print, or printed in braille.",
          access: doctorAccess, mood: 10),
        s("gp_long", "Doctor's appointment with Doctor Conlin Locke, longer double appointment", "the medical centre", "Doctor Conlin Locke", 11500, 30,
          "A longer 30-minute appointment for several concerns, forms, or a care-plan review.",
          "There is time for everything on your list. Doctor Locke updates your care plan, checks your support services, and makes sure referrals and prescriptions are sorted before you leave.",
          access: doctorAccess, mood: 12),
        s("gp_csc", "Doctor's appointment with Doctor Conlin Locke, Community Services Card rate", "the medical centre", "Doctor Conlin Locke", 1950, 15,
          "The lower Community Services Card fee for an enrolled patient appointment.",
          "Doctor Conlin Locke sees you at the Community Services Card rate and checks nothing else is worrying you.",
          access: doctorAccess, mood: 10),
        s("gp_phone", "Phone appointment with Doctor Conlin Locke", "by phone", "Doctor Conlin Locke", 4500, 15,
          "Doctor Locke rings your One NZ number at the booked time. No travel needed.",
          "Your phone rings right on time. Doctor Locke talks through your results and questions, and the plan is sent to you afterwards in your chosen format.",
          access: "Fully by phone, so no travel. A support person can join on speaker, and the summary can be large print, braille, audio or email.", mood: 8),
        s("gp_nurse", "Practice nurse appointment", "the medical centre", "Doctor Conlin Locke", 3500, 20,
          "Blood pressure, wound care, injections, health checks and advice from the practice nurse.",
          "The nurse takes your blood pressure, explains each step before it happens, and checks you are comfortable throughout.",
          access: doctorAccess, mood: 8),
        s("gp_repeat", "Repeat prescription request", "the medical centre", "Doctor Conlin Locke", 2500, 5,
          "Request a repeat of a regular medicine; it is sent to your chosen pharmacy.",
          "Doctor Locke reviews the request and sends the prescription to the pharmacy. They will text you when it is ready, with the label in large print if you ask.",
          access: doctorAccess, mood: 5),
        s("gp_referral", "Referral appointment, hospital or specialist", "the medical centre", "Doctor Conlin Locke", 6500, 15,
          "Talk through symptoms and, if needed, Doctor Locke refers you to a hospital department or specialist.",
          "Doctor Locke explains the options, writes the referral while you are there, and notes your access needs on it: step-free access, interpreter if wanted, support person, and letters in your chosen format.",
          access: doctorAccess, mood: 10),
        s("gp_acc", "ACC injury appointment with Doctor Conlin Locke", "the medical centre", "Doctor Conlin Locke", 4500, 15,
          "For a sprain, strain or other injury. ACC helps with the cost and can fund physio.",
          "Doctor Locke examines the injury gently, fills in the ACC form with you, and arranges physio and any equipment you need at home.",
          access: doctorAccess, mood: 9),
        s("gp_health_check", "Full health check with Doctor Conlin Locke", "the medical centre", "Doctor Conlin Locke", 9500, 30,
          "Blood pressure, heart, weight, mood, sleep, medicines review and screening that is due.",
          "A thorough, unhurried check. Doctor Locke talks through every result in plain words and agrees small, doable next steps — no lectures.",
          access: doctorAccess, mood: 12),
        s("gp_vaccine", "Vaccination appointment", "the medical centre", "Doctor Conlin Locke", 0, 15,
          "Funded vaccinations such as flu and COVID boosters for eligible people.",
          "The nurse explains the vaccine, checks allergies, gives the injection, and you rest in the waiting room for observation with a cup of water.",
          access: doctorAccess, mood: 7),
        s("gp_blood_test", "Blood test at the medical centre lab", "the medical centre", "Doctor Conlin Locke", 0, 10,
          "A blood test ordered by Doctor Locke. Results come back to the practice.",
          "The phlebotomist talks you through it, finds a vein first try, and labels everything carefully. Results are phoned through in plain words.",
          access: doctorAccess, mood: 6),
        s("gp_forms", "Forms and certificates appointment", "the medical centre", "Doctor Conlin Locke", 4500, 15,
          "Medical certificates, disability parking permit forms, WINZ and support-service paperwork.",
          "Doctor Locke fills in the forms with you, reads back what was written, and signs them. Copies are made in large print for your records.",
          access: doctorAccess, mood: 9),
    ]

    public static let hospital: [GameService] = [
        s("hosp_ae", "Accident and Emergency, A and E, triage and treatment", "Whangārei Hospital", "Hospital", 0, 120,
          "For urgent illness or injury, any hour. You are triaged by how urgent it is, not by arrival order.",
          "The triage nurse assesses you first and explains the wait honestly. You are treated, monitored, and either discharged with a clear plan read aloud or admitted to a ward. A support person can stay with you.",
          access: hospitalAccess, mood: 8, energy: -8),
        s("hosp_outpatients", "Outpatients clinic appointment", "Whangārei Hospital", "Hospital", 0, 45,
          "A specialist clinic appointment after a referral from Doctor Locke. Bring your appointment letter and medicine list.",
          "Check in at outpatients reception, wait in the accessible waiting area with audio announcements, then see the specialist. The plan and follow-up are explained and sent to Doctor Locke.",
          access: hospitalAccess, mood: 9),
        s("hosp_orthotics", "Orthotics appointment, braces, splints and shoe inserts", "Whangārei Hospital", "Hospital", 0, 45,
          "Assessment, measuring, fitting and adjustment of orthotics: ankle-foot orthoses, splints, braces and custom shoe inserts.",
          "The orthotist measures carefully, explains each option by feel as well as words, and fits your orthotic. You walk the corridor together to check comfort, and adjustments are booked before you leave.",
          access: hospitalAccess, mood: 12),
        s("hosp_neurology", "Neurology outpatient appointment", "Whangārei Hospital", "Hospital", 0, 45,
          "Brain, nerve and muscle conditions: headaches, seizures, movement, weakness, numbness and follow-up reviews.",
          "The neurologist listens to your history, examines reflexes, strength and sensation, explaining each test first, and agrees investigations and follow-up with you.",
          access: hospitalAccess, mood: 9),
        s("hosp_cardiology", "Cardiology appointment and ECG", "Whangārei Hospital", "Hospital", 0, 45,
          "Heart clinic: ECG tracing, blood pressure, medicines review and test results.",
          "Sticky dots, a short ECG tracing, and a calm explanation of what your heart is doing and what happens next.",
          access: hospitalAccess, mood: 9),
        s("hosp_respiratory", "Respiratory clinic and breathing tests", "Whangārei Hospital", "Hospital", 0, 45,
          "Asthma, COPD and breathing assessments, including spirometry blowing tests.",
          "You blow into the spirometer with coaching and plenty of rests. The team explains the graphs in words and checks your inhaler technique by feel.",
          access: hospitalAccess, mood: 9),
        s("hosp_diabetes", "Diabetes and endocrine clinic", "Whangārei Hospital", "Hospital", 0, 45,
          "Diabetes, thyroid and hormone reviews, with the diabetes nurse educator and dietitian.",
          "Blood results, foot check, medicine review and practical food advice that fits real life. Talking glucose meters and accessible apps are discussed.",
          access: hospitalAccess, mood: 10),
        s("hosp_eye", "Eye clinic, ophthalmology", "Whangārei Hospital", "Hospital", 0, 60,
          "Eye specialist clinic: vision, pressure checks, scans and treatment reviews. Drops may blur vision for hours.",
          "Each test is explained before it happens. The specialist describes findings plainly, discusses low-vision support, and arranges transport home if drops blur your sight.",
          access: hospitalAccess, mood: 9),
        s("hosp_audiology", "Audiology and hearing clinic", "Whangārei Hospital", "Hospital", 0, 45,
          "Hearing tests, hearing aid fitting and adjustment, and tinnitus advice.",
          "In the sound-proof booth you press a button for each beep. Hearing aids are fitted, adjusted, and you practise changing batteries by touch.",
          access: hospitalAccess, mood: 10),
        s("hosp_xray", "Radiology, X-ray", "Whangārei Hospital", "Hospital", 0, 20,
          "X-rays of bones and chest. Tell staff if there is any chance of pregnancy.",
          "The radiographer guides you into position by voice and touch, steps behind the screen for each picture, and results go to your doctor.",
          access: hospitalAccess, mood: 6),
        s("hosp_ct", "Radiology, CT scan", "Whangārei Hospital", "Hospital", 0, 30,
          "A CT scanner takes detailed cross-section pictures. You lie on a moving bed through a wide ring.",
          "Staff explain the sounds and sensations first, talk to you throughout, and a support person can stay until the scan starts.",
          access: hospitalAccess, mood: 7),
        s("hosp_mri", "Radiology, MRI scan", "Whangārei Hospital", "Hospital", 0, 60,
          "MRI uses magnets, so metal must be removed. It is noisy; earplugs and headphones with music are provided.",
          "You are given a call button to squeeze, headphones, and a running commentary between sequences. The team checks on you often.",
          access: hospitalAccess, mood: 7),
        s("hosp_ultrasound", "Radiology, ultrasound scan", "Whangārei Hospital", "Hospital", 0, 30,
          "Gel and a handheld probe make pictures with sound waves. No radiation.",
          "Warm gel, gentle pressure, and the sonographer describes what they can see as they go.",
          access: hospitalAccess, mood: 7),
        s("hosp_lab", "Pathology laboratory, blood tests", "Whangārei Hospital", "Hospital", 0, 10,
          "Blood and other tests ordered by your doctor or hospital team.",
          "Take a number — it is announced aloud as well as shown. The phlebotomist explains each step and results go to the requesting doctor.",
          access: hospitalAccess, mood: 6),
        s("hosp_physio", "Physiotherapy outpatient appointment", "Whangārei Hospital", "Hospital", 0, 45,
          "Movement, strength, balance and rehabilitation after injury, surgery or illness.",
          "The physio assesses how you move, teaches exercises by touch and clear words, and gives you an audio or large-print home programme.",
          access: hospitalAccess, mood: 11, energy: 4),
        s("hosp_ot", "Occupational therapy assessment", "Whangārei Hospital", "Hospital", 0, 60,
          "Everyday activities, home equipment, shower and kitchen safety, energy management and return to work or study.",
          "The OT watches how you do everyday tasks, trials equipment with you, and arranges home modifications and aids that actually fit your life.",
          access: hospitalAccess, mood: 12),
        s("hosp_speech", "Speech-language therapy appointment", "Whangārei Hospital", "Hospital", 0, 45,
          "Communication, voice and swallowing assessment and therapy.",
          "Unhurried, practical therapy with exercises explained clearly and recorded for practice at home if you like.",
          access: hospitalAccess, mood: 10),
        s("hosp_dietitian", "Dietitian appointment", "Whangārei Hospital", "Hospital", 0, 45,
          "Food advice for diabetes, heart health, weight, allergies and eating well on a budget.",
          "No guilt trips: practical kai ideas, label reading by app or touch, and a plan that fits your whānau and your wallet.",
          access: hospitalAccess, mood: 10),
        s("hosp_fracture", "Fracture clinic, cast check and removal", "Whangārei Hospital", "Hospital", 0, 40,
          "Broken-bone follow-up: X-ray, cast changes, moon boot fitting and healing checks.",
          "The cast saw buzzes but does not cut skin — staff let you feel it on a fingernail first. Healing is explained and the next step booked.",
          access: hospitalAccess, mood: 9),
        s("hosp_pharmacy", "Hospital pharmacy, medicines counselling", "Whangārei Hospital", "Hospital", 0, 20,
          "Collect discharge medicines and have every label explained, with large-print or braille labels on request.",
          "The pharmacist goes through each medicine: what it is for, when to take it, and what to watch for. A dosette box or blister pack is arranged if helpful.",
          access: hospitalAccess, mood: 9),
        s("hosp_mental_health", "Mental health outpatient appointment", "Whangārei Hospital", "Hospital", 0, 50,
          "A confidential appointment with the community mental health team. Crisis help is available any hour.",
          "A calm, private room and time to talk. Together you make a plan, including who to contact after hours and what helps most.",
          access: hospitalAccess, mood: 12),
        s("hosp_dental", "Hospital dental clinic", "Whangārei Hospital", "Hospital", 0, 55,
          "Dental assessment and treatment for people referred because of medical or access needs.",
          "The dentist explains every instrument before it is used, checks you are numb, and works at your pace with agreed stop signals.",
          access: hospitalAccess, mood: 8),
        s("hosp_preadmission", "Pre-admission clinic before surgery", "Whangārei Hospital", "Hospital", 0, 60,
          "Nurse, anaesthetist and pharmacist checks, blood tests and ECG before a planned operation.",
          "Everything about the operation day is explained: fasting, medicines, where to arrive, and your access needs are written into the plan.",
          access: hospitalAccess, mood: 8),
        s("hosp_mobility", "Mobility equipment assessment and repairs", "Whangārei Hospital", "Hospital", 0, 45,
          "Wheelchairs, walkers, shower chairs and other equipment: assessment, fitting, adjustment and repairs.",
          "Equipment is adjusted to you, not the other way round, and you practise transfers and controls before taking it home.",
          access: hospitalAccess, mood: 11),
        s("hosp_discharge", "Discharge planning and follow-up help", "Whangārei Hospital", "Hospital", 0, 30,
          "After a hospital stay: district nurse visits, home help, equipment delivery and follow-up appointments.",
          "The discharge coordinator books everything before you leave and phones the details through in your chosen format.",
          access: hospitalAccess, mood: 10),
        s("hosp_shuttle", "Hospital shuttle and mobility parking help", "Whangārei Hospital", "Hospital", 0, 15,
          "Book the hospital shuttle, mobility parking, and a volunteer guide from the entrance to your clinic.",
          "The shuttle driver meets you at the door, and a volunteer walks with you to your clinic so you never have to hunt for signs.",
          access: hospitalAccess, mood: 8),
    ]

    public static let shops: [GameService] = [
        s("tai_massage_30", "Tai Massage, 30-minute traditional Thai massage", "Tai Massage", "Massage and wellbeing", 5500, 30,
          "A 30-minute traditional Thai massage: stretching and pressure along energy lines. Tell them firm or gentle.",
          "Warm room, soft music, and skilled hands working out every knot. You float out feeling taller.",
          mood: 18, energy: 8),
        s("tai_massage_60", "Tai Massage, 60-minute traditional Thai massage", "Tai Massage", "Massage and wellbeing", 8500, 60,
          "A full hour of traditional Thai massage, head to toe.",
          "An hour of stretching, pressure and deep relaxation. Your shoulders drop about ten centimetres.",
          mood: 24, energy: 12),
        s("tai_massage_90", "Tai Massage, 90-minute Thai oil massage", "Tai Massage", "Massage and wellbeing", 12000, 90,
          "Ninety minutes of Thai oil massage for tired muscles.",
          "Ninety blissful minutes. You nearly fall asleep twice and wake up feeling brand new.",
          mood: 28, energy: 15),
        s("tai_foot", "Tai Massage, foot reflexology, 45 minutes", "Tai Massage", "Massage and wellbeing", 6500, 45,
          "Foot soak, scrub and reflexology pressure points.",
          "Warm water, then thumbs finding every tender spot in your feet. Walking home feels like clouds.",
          mood: 18, energy: 8, hygiene: 5),
        s("physio_private", "Physiotherapy appointment, private clinic", "the physio clinic", "Massage and wellbeing", 6500, 30,
          "Assessment and treatment for pain, injury or stiffness. ACC appointments cost less.",
          "Hands-on treatment plus exercises taught by touch, with an audio home programme.",
          mood: 12, energy: 5),
        s("podiatrist", "Podiatrist appointment, feet and nails", "the podiatry clinic", "Massage and wellbeing", 7500, 30,
          "Nail care, callus, foot pain, orthotic advice and diabetes foot checks.",
          "Your feet are trimmed, smoothed and checked thoroughly. You walk out springy.",
          mood: 12, hygiene: 8),
        s("counsellor", "Counselling session", "the counselling rooms", "Massage and wellbeing", 12000, 50,
          "A confidential 50-minute session to talk things through.",
          "A safe, quiet room and someone who really listens. You leave lighter than you arrived.",
          mood: 16),
        s("haircut", "Haircut at the hairdresser", "the hair salon", "Hair and beauty", 4500, 15,
          "A 15-minute wash, cut and finish. Describe the style or bring a photo; they will talk it through.",
          "Warm water, a head massage with the shampoo, snip snip, and a style you can feel with your hands. Looking sharp!",
          mood: 16, hygiene: 10),
        s("barber", "Barber, cut and hot towel shave", "the barber shop", "Hair and beauty", 4000, 30,
          "A tidy cut and a traditional hot towel shave.",
          "Clippers buzz, scissors snip, hot towel steams. Smooth as.",
          mood: 14, hygiene: 8),
        s("beauty_facial", "Beauty therapy, facial treatment", "the beauty salon", "Hair and beauty", 9000, 60,
          "Cleanse, exfoliate, mask and moisturise, with a shoulder massage.",
          "Your skin feels soft and glowing, and the shoulder massage melts the week away.",
          mood: 18, hygiene: 10),
        s("nails", "Manicure and pedicure", "the nail salon", "Hair and beauty", 7000, 75,
          "Soak, trim, shape, polish in a colour you choose by description.",
          "Neat nails, smooth heels, and polish in exactly the colour you pictured.",
          mood: 14, hygiene: 8),
        s("dentist_check", "Dentist, check-up and clean", "the dental clinic", "Dental and eyes", 9500, 55,
          "Nearly an hour for examination, X-rays if needed, scale and polish.",
          "The dentist narrates everything, checks you are comfortable, and your teeth feel smooth and clean.",
          mood: 10, hygiene: 10),
        s("optometrist", "Optometrist, eye test and glasses fitting", "the optometrist", "Dental and eyes", 6000, 40,
          "Vision and eye-health test, glasses or contact lens fitting, low-vision advice.",
          "Better one, or two? Your prescription is explained in plain words and frames are described by shape, colour and feel.",
          mood: 11),
        s("chemist_vaccine", "Chemist Warehouse, pharmacist vaccination", "Chemist Warehouse", "Pharmacy services", 0, 15,
          "Funded flu and COVID vaccinations from the pharmacist, no appointment usually needed.",
          "Quick, gentle, and fifteen minutes' observation in the pharmacy chair.",
          mood: 7),
        s("chemist_bp", "Chemist Warehouse, blood pressure check", "Chemist Warehouse", "Pharmacy services", 1000, 10,
          "A blood pressure and heart-health check with the pharmacist.",
          "The cuff squeezes, the pharmacist reads the numbers aloud and explains what they mean.",
          mood: 7),
        s("chemist_consult", "Chemist Warehouse, pharmacist consultation", "Chemist Warehouse", "Pharmacy services", 0, 15,
          "Free advice about medicines, side effects, blister packs and large-print or braille labels.",
          "Every medicine explained, interactions checked, and labels arranged in the format that works for you.",
          mood: 9),
        s("chemist_blister", "Chemist Warehouse, blister pack set-up", "Chemist Warehouse", "Pharmacy services", 500, 15,
          "Your medicines packed by morning, lunch, dinner and bedtime, with tactile markings.",
          "No more guessing which pill is which. The pharmacist sets up weekly blister packs with raised markings.",
          mood: 10),
        s("noel_setup", "Noel Leeming, laptop set-up and data transfer", "Noel Leeming", "Tech services", 14900, 60,
          "Windows set-up, accounts, transferring files, installing NVDA and your apps.",
          "The tech team sets everything up, installs NVDA, transfers your files and soundfonts, and talks you through the changes.",
          access: shopAccess + " Tech counter has a hearing loop and staff who know screen readers.", mood: 12),
        s("noel_repair", "Noel Leeming, tech repair assessment", "Noel Leeming", "Tech services", 4900, 30,
          "Assessment of a faulty laptop, phone or tablet, with a quote before any repair.",
          "They test it while you wait, explain the fault in plain words, and quote honestly before touching anything.",
          mood: 8),
        s("one_nz_help", "One NZ, phone help and plan review", "the One NZ shop", "Tech services", 0, 20,
          "Plan review, SIM help, accessibility settings, data transfer and account questions.",
          "Staff check your plan is the cheapest that fits, set up accessibility shortcuts, and make sure VoiceOver is just how you like it.",
          mood: 9),
        s("phone_repair", "Phone screen and battery repair", "the phone repair shop", "Tech services", 12900, 60,
          "Screen or battery replacement while you wait, with your data kept safe.",
          "An hour later your phone is as good as new, VoiceOver settings untouched.",
          mood: 10),
        s("asb_bank", "ASB bank appointment, accounts and cards", "ASB", "Money and paperwork", 0, 30,
          "Open accounts, replace cards, set up accessible banking and automatic payments.",
          "A private room, everything read aloud, tactile card markings, and the app set up with VoiceOver before you leave.",
          access: shopAccess + " Hearing loop, large-print and braille statements available.", mood: 10),
        s("post_shop", "Post shop, parcels, bill payments and ID photos", "the post shop", "Money and paperwork", 1500, 15,
          "Send parcels, pay bills, passport and ID photos, vehicle registration.",
          "Staff weigh, label and read back every address. Your parcel is on its way with tracking texted to you.",
          mood: 7),
        s("library_help", "Library, accessible books and tech help", "the public library", "Money and paperwork", 0, 45,
          "Large-print, braille and audio books, Bookshare and Libby help, computer and phone coaching.",
          "The librarian loads your phone with audio books, sets up Libby with VoiceOver, and reserves the next in your series.",
          access: shopAccess + " Quiet room, magnifiers, hearing loop and braille signage.", mood: 14),
        s("vet_check", "Vet check-up for your Joyomon", "the vet clinic", "Pets and Joyomon", 7500, 30,
          "A gentle health check for a Joyomon: weight, teeth, feathers or fur, and vaccinations.",
          "The vet is kind and thorough, and your Joyomon is brave. A clean bill of health and a treat at the end.",
          mood: 13),
        s("groomer", "Joyomon grooming, wash, brush and nails", "the grooming salon", "Pets and Joyomon", 6000, 60,
          "A warm wash, brush-out, nail trim and deodorising spritz for your Joyomon.",
          "Your Joyomon comes back fluffy, sweet-smelling and very pleased with themselves.",
          mood: 14, hygiene: 6),
        s("locksmith", "Locksmith, key cutting and lock help", "the locksmith", "Home and repairs", 2500, 15,
          "Keys cut while you wait, locks repaired, tactile key identifiers fitted.",
          "New keys with different shaped heads so you can tell them apart by touch.",
          mood: 8),
        s("shoe_repair", "Shoe repair and key cutting", "the shoe repair shop", "Home and repairs", 3500, 20,
          "Heels, soles, stitching and waterproofing for favourite shoes and boots.",
          "Your gumboots are resoled and ready for another winter of puddles.",
          mood: 8),
        s("dry_cleaning", "Dry cleaning and laundry service", "the dry cleaners", "Home and repairs", 2800, 10,
          "Drop off washing and dry cleaning; ready next day, text when done.",
          "Fresh, pressed and folded, with a tactile tag on your bundle.",
          mood: 8, hygiene: 6),
        s("cafe_catering", "Café, book a table and accessible menu reading", "the café", "Food and drink", 0, 60,
          "Reserve a quiet table; staff read the menu and specials aloud and guide you to your seat.",
          "A corner table, menu read in full, flat white exactly how you like it, and no rush at all.",
          mood: 13),
        s("dairy_delivery", "Dairy, home delivery of groceries", "the dairy", "Food and drink", 800, 10,
          "Order by phone or in store and the dairy delivers milk, bread and basics to your door.",
          "Your groceries arrive at the door, cold things in a chilly bag, and the driver reads the receipt aloud.",
          mood: 9),
        s("trading_repairs", "Swap shop, repairs and second-hand treasures", "the swap shop", "Home and repairs", 2000, 30,
          "Small repairs, sharpening, and help finding second-hand treasures by description.",
          "Your radio is fixed, knives sharpened, and you find a bargain you can hear and feel is perfect.",
          mood: 11),
        s("clinic_groom_care", "Joyomon Clinic, full health check for your team", "the Joyomon Clinic", "Pets and Joyomon", 0, 20,
          "The clinic nurse checks, heals and rests your whole team, free as always.",
          "Every Joyomon checked, healed and fed a treat. The team is fighting fit.",
          mood: 12),
        s("northable_assessment", "NorthAble, needs assessment and service coordination", "NorthAble", "Community services", 0, 60,
          "Talk through support needs, equipment, housing modifications and funding, next door to the Trading Centre over the speed bump.",
          "A coordinator listens properly, explains options in plain words, and starts the paperwork with you. One door, lots of help.",
          access: shopAccess + " Quiet room, large print and braille labels, staff who know VoiceOver and TalkBack.", mood: 14),
        s("northable_equipment", "NorthAble, equipment and mobility parking permit help", "NorthAble", "Community services", 0, 30,
          "Equipment advice and trials, mobility parking permit forms, and information and advice.",
          "You trial the equipment, forms are filled in with you and read back, and nothing is rushed.",
          access: shopAccess + " Quiet room, large print and braille labels, staff who know VoiceOver and TalkBack.", mood: 12),
    ]

    public static var all: [GameService] { doctor + hospital + shops }
    public static func service(_ id: String) -> GameService? { all.first { $0.id == id } }
    public static var shopCategories: [String] {
        var seen: [String] = []
        for svc in shops where !seen.contains(svc.category) { seen.append(svc.category) }
        return seen
    }

    /// Bookable start times for a service, relative to now: later today if there is room,
    /// otherwise tomorrow morning, plus a few choices. A&E is walk-in, offered immediately.
    public static func slots(for svc: GameService, day: Int, minutes: Int) -> [(day: Int, minutes: Int)] {
        if svc.id == "hosp_ae" { return [(day, minutes)] }
        var out: [(Int, Int)] = []
        var t = ((minutes + 59) / 60) * 60          // next hour
        while out.count < 3 {
            if t >= 9 * 60 && t <= 16 * 60 { out.append((day, t)) }
            t += 90
            if t > 16 * 60 { break }
        }
        var d = day + 1
        for start in [9 * 60, 10 * 60 + 30, 13 * 60 + 30, 15 * 60] where out.count < 5 {
            out.append((d, start))
        }
        if out.count < 5 { d += 1; out.append((d, 9 * 60)) }
        return out
    }

    public static func timeText(_ minutes: Int) -> String {
        let h = minutes / 60, mm = minutes % 60
        let h12 = h % 12 == 0 ? 12 : h % 12
        return "\(h12):\(mm < 10 ? "0" : "")\(mm) \(h < 12 ? "a m" : "p m")"
    }
}

extension GameApp {
    // MARK: services hub

    public func openServices() {
        sfx("shop_bell")
        let upcoming = d.appointments.sorted { ($0.day, $0.minutes) < ($1.day, $1.minutes) }
        var items: [MenuItem] = [
            MenuItem("Doctor Conlin Locke, book an appointment", { [unowned self] in self.openServiceList(title: "Doctor Conlin Locke", services: ServiceCatalogue.doctor,
                intro: "The medical centre. \(ServiceCatalogue.doctorAccess) You have \(self.d.moneyText).") }),
            MenuItem("Hospital, outpatients, A and E, orthotics, neurology and more", { [unowned self] in self.openServiceList(title: "Whangārei Hospital", services: ServiceCatalogue.hospital,
                intro: "Public hospital care is free. \(ServiceCatalogue.hospitalAccess)") }),
            MenuItem("Explore Whangārei Hospital campus, entry gate, driveway and every floor", { [unowned self] in self.openWhangareiHospital() }),
            MenuItem("Kingdom Halls, Waipapa in Kerikeri and the albatross", { [unowned self] in self.openKingdomHalls() }),
            MenuItem("Shop and community services, Tai Massage and more", { [unowned self] in self.openShopServiceCategories() }),
        ]
        if !upcoming.isEmpty {
            items.insert(MenuItem(label: { [unowned self] in "My appointments, \(self.d.appointments.count) booked. Next: \(upcoming.first!.label)" },
                                  { [unowned self] in self.openMyAppointments() }), at: 0)
        }
        items.append(MenuItem("Leave services", { [unowned self] in self.popQuiet(); self.sfx("door_close"); self.resumeQuiet() }))
        let m = menu("Services", items, intro: "Actual services you can book and attend: your doctor, the hospital, and services in shops and community buildings. Every place states its access features. It is \(d.timeText). You have \(d.moneyText).")
        m.onBack = { [unowned self] in self.popQuiet(); self.resumeQuiet() }
        push(m)
    }

    func openShopServiceCategories() {
        let items = ServiceCatalogue.shopCategories.map { cat in
            MenuItem(label: { "\(cat), \(ServiceCatalogue.shops.filter { $0.category == cat }.count) services" },
                     { [unowned self] in self.openServiceList(title: cat, services: ServiceCatalogue.shops.filter { $0.category == cat },
                        intro: "Book a time or go now. \(ServiceCatalogue.shopAccess) You have \(self.d.moneyText).") })
        } + [MenuItem("Back to services", { [unowned self] in self.popQuiet(); self.openServices() })]
        push(menu("Shop and community services", items, intro: "Tai Massage, hairdressers, dentist, optometrist, pharmacy services, tech help, bank, library, vet, repairs and NorthAble."))
    }

    /// Services attached to a particular shop kind, offered from inside that shop.
    public func openServicesForShop(_ kind: String) {
        let ids: [String: [String]] = [
            "chemist": ["chemist_vaccine", "chemist_bp", "chemist_consult", "chemist_blister"],
            "noel_leeming": ["noel_setup", "noel_repair"],
            "cafe": ["cafe_catering"],
            "dairy": ["dairy_delivery"],
            "trading": ["trading_repairs", "locksmith", "shoe_repair"],
            "clinic": ["clinic_groom_care", "vet_check", "groomer"],
        ]
        let services = (ids[kind] ?? []).compactMap { ServiceCatalogue.service($0) }
        if services.isEmpty { openServices(); return }
        openServiceList(title: "Services here", services: services,
                        intro: "Services you can book at this shop. \(ServiceCatalogue.shopAccess) You have \(d.moneyText).")
    }

    func openServiceList(title: String, services: [GameService], intro: String) {
        let items = services.map { svc in
            MenuItem(label: { svc.label }, { [unowned self] in self.openService(svc) }, info: { "\(svc.desc) Access: \(svc.access)" })
        }
        push(menu(title, items, intro: intro + " Enter for details and booking. I describes a service and its access."))
    }

    func openService(_ svc: GameService) {
        let walkIn = svc.id == "hosp_ae"
        var items: [MenuItem] = []
        if walkIn {
            items.append(MenuItem("Go to A and E now, free", { [unowned self] in self.chooseServiceTiming(svc, appointment: nil) }))
        } else {
            items.append(MenuItem("Book an appointment", { [unowned self] in self.bookService(svc) }))
            items.append(MenuItem("Go now, next available", { [unowned self] in self.chooseServiceTiming(svc, appointment: nil) }))
        }
        items.append(MenuItem("Access at \(svc.place)", { [unowned self] in self.say(svc.access, true) }))
        items.append(MenuItem("Back", { [unowned self] in self.popQuiet(); self.resumeQuiet() }))
        push(menu(svc.name, items, intro: "\(svc.desc) \(svc.priceText), about \(svc.minutes) minutes, at \(svc.place). Access: \(svc.access)"))
    }

    func bookService(_ svc: GameService) {
        let slots = ServiceCatalogue.slots(for: svc, day: d.day, minutes: d.minutes)
        let items = slots.map { slot in
            MenuItem(label: { [unowned self] in
                let when = slot.day == self.d.day ? "Today" : slot.day == self.d.day + 1 ? "Tomorrow" : "Day \(slot.day)"
                return "\(when), day \(slot.day) at \(ServiceCatalogue.timeText(slot.minutes)), \(svc.priceText)"
            }, { [unowned self] in self.confirmBooking(svc, day: slot.day, minutes: slot.minutes) })
        }
        push(menu("Book \(svc.name)", items, intro: "Choose a time. It is \(d.timeText) now. You pay when you attend, \(svc.priceText)."))
    }

    func confirmBooking(_ svc: GameService, day: Int, minutes: Int) {
        ask("Book \(svc.name) at \(svc.place), day \(day) at \(ServiceCatalogue.timeText(minutes)), \(svc.priceText)? Access needs can be noted: step-free entry, support person, guide dog, interpreter, large print or braille.",
            yes: "Book it", no: "Not yet") { [unowned self] yes in
            guard yes else { self.resumeQuiet(); return }
            let appt = GameAppointment(id: "\(svc.id)-\(day)-\(minutes)", serviceID: svc.id, title: svc.name, place: svc.place,
                                       day: day, minutes: minutes, duration: svc.minutes, priceCents: svc.cents, accessNotes: svc.access)
            self.d.appointments.removeAll { $0.id == appt.id }
            self.d.appointments.append(appt)
            self.save(); self.sfx("svc_booking_chime"); self.sfx("save", vol: 0.6); self.haptic("encourage")
            self.say("Booked. \(appt.label). A reminder will be in My appointments in Services. Arrive ten minutes early; staff can guide you from the door.", true)
            self.after(1.0) { self.openMyAppointments() }
        }
    }

    public func openMyAppointments() {
        let upcoming = d.appointments.sorted { ($0.day, $0.minutes) < ($1.day, $1.minutes) }
        if upcoming.isEmpty {
            say("You have no appointments booked. Book one in Services: Doctor Conlin Locke, the hospital, or shop services like Tai Massage.", true)
            return
        }
        let items = upcoming.map { appt in
            MenuItem(label: { appt.label }, { [unowned self] in self.openAppointment(appt) }, info: { "Access: \(appt.accessNotes)" })
        } + [MenuItem("Back to services", { [unowned self] in self.popQuiet(); self.openServices() })]
        push(menu("My appointments", items, intro: "It is \(d.timeText). Enter an appointment to attend, check access, or cancel."))
    }

    func openAppointment(_ appt: GameAppointment) {
        let items = [
            MenuItem("Attend this appointment now", { [unowned self] in
                // Building services are generated per place, so rebuild from the booking.
                let svc = ServiceCatalogue.service(appt.serviceID) ?? GameService(
                    id: appt.serviceID, name: appt.title, place: appt.place, category: "Buildings",
                    cents: appt.priceCents, minutes: appt.duration,
                    desc: appt.title, outcome: "You are looked after properly at \(appt.place), with everything explained aloud and your access needs met.",
                    access: appt.accessNotes, mood: 10, energy: 0, hygiene: 0)
                self.chooseServiceTiming(svc, appointment: appt)
            }),
            MenuItem("Access and getting there", { [unowned self] in
                self.say("\(appt.place). \(appt.accessNotes) Arrive ten minutes early and check in at reception; staff can guide you and read forms aloud.", true)
            }),
            MenuItem("Cancel this appointment", { [unowned self] in
                self.ask("Cancel \(appt.label)?", yes: "Cancel it", no: "Keep it") { yes in
                    guard yes else { self.resumeQuiet(); return }
                    self.d.appointments.removeAll { $0.id == appt.id }
                    self.save(); self.sfx("svc_booking_cancel")
                    self.say("Cancelled. You can rebook any time in Services.", true)
                    self.popQuiet(); self.openMyAppointments()
                }
            }),
            MenuItem("Back", { [unowned self] in self.popQuiet(); self.resumeQuiet() }),
        ]
        push(menu(appt.title, items, intro: appt.label + "."))
    }

    /// Attend a service now. With realistic timing (the default) services
    /// run in full real time: 1 real minute per game minute, with the
    /// building ambience underneath, stage sounds, spoken progress, and
    /// Enter to skip ahead. Quick and instant are in Settings.
    /// Explicit shorten-time choice at service start, with true scale.
    func chooseServiceTiming(_ svc: GameService, appointment: GameAppointment?) {
        func label(_ timing: String, _ words: String) -> String {
            "\(words): about \(BuildingSounds.realDurationText(seconds: BuildingSounds.serviceSeconds(gameMinutes: svc.minutes, timing: timing))) for this \(svc.minutes)-minute service\(set.service_timing == timing ? ", your Settings choice" : "")"
        }
        let items = [
            MenuItem(label("realistic", "Realistic, 1 real minute per game minute"), { [unowned self] in self.attendService(svc, appointment: appointment, timing: "realistic") }),
            MenuItem(label("shorter", "Shorter, 1 real second per game minute"), { [unowned self] in self.attendService(svc, appointment: appointment, timing: "shorter") }),
            MenuItem(label("quick", "Quick, about a quarter of shorter"), { [unowned self] in self.attendService(svc, appointment: appointment, timing: "quick") }),
            MenuItem("Instant, finish straight away", { [unowned self] in self.attendService(svc, appointment: appointment, timing: "instant") }),
            MenuItem("Cancel, back", { [unowned self] in self.pop() }),
        ]
        push(menu("How long should \(svc.name) take?", items,
                  intro: "Shorten the time if necessary. A 15-minute haircut is 15 real minutes realistic, 15 real seconds shorter. A 60-minute massage is 1 real hour realistic, 1 real minute shorter. Enter skips ahead either way."))
    }

    func attendService(_ svc: GameService, appointment: GameAppointment?, timing: String? = nil) {
        guard d.totalMoneyCents >= svc.cents else {
            sfx("menu_edge")
            say("You can't afford that yet. \(svc.name) is \(svc.priceText) and you have \(d.moneyText). Trainer battles earn prize money, and public hospital care and many community services are free.", true)
            return
        }
        while let top = stack.last, !(top is ExploreScreen) { popQuiet() }
        let kind = BuildingSounds.kind(forService: svc)
        let plan = BuildingSounds.servicePlan(svc, kind: kind, timing: timing ?? set.service_timing, intensity: set.description_intensity, verbosity: set.narration_verbosity)
        let finish: () -> Void = { [unowned self] in
            self.completeService(svc, appointment: appointment, kind: kind)
        }
        if instant || plan.seconds <= 0 {
            ambience(BuildingSounds.ambience(kind))
            sfx("shop_bell", vol: 0.6); sfx(BuildingSounds.action(kind)); serviceHaptic(kind: kind, stage: 2)
            finish()
            return
        }
        push(ServiceScreen(self, svc: svc, kind: kind, plan: plan, done: finish))
    }

    func completeService(_ svc: GameService, appointment: GameAppointment?, kind: BuildingKind) {
        if let appt = appointment { d.appointments.removeAll { $0.id == appt.id } }
        _ = d.spendCents(svc.cents)
        passTime(svc.minutes)
        d.needs.add("mood", svc.mood)
        d.needs.add("energy", svc.energy)
        d.needs.add("hygiene", svc.hygiene)
        if svc.id == "clinic_groom_care" { for c in d.team { c.healFully() } }
        save(); sfx(BuildingSounds.done(kind)); if svc.cents > 0 { sfx("shop_till", vol: 0.55) }; sfx("heal_hp", vol: 0.6); serviceHaptic(kind: kind, stage: 4, done: true)
        let paid = svc.cents == 0 ? "Free." : "Paid \(svc.priceText). You have \(d.moneyText) left."
        let strain = svc.minutes >= 30 ? sicknessStrain(1, reason: svc.name) : ""
        say("\(svc.name) at \(svc.place). \(svc.outcome) \(paid) It is now \(d.timeText).\(strain)" + (set.description_intensity == "extreme" ? " " + ExtremeNarration.serviceOutcomeDetail(kind: kind, name: svc.name, place: svc.place) : ""), true)
        after(1.2) { [unowned self] in self.enterMapAudio(); self.resumeQuiet() }
    }
}

/// A service being used, in real time: building ambience underneath,
/// stage narration and sounds as it progresses, spoken progress on
/// request, and Enter/Space/Escape to skip ahead to the outcome.
public final class ServiceScreen: Screen {
    let svc: GameService
    let kind: BuildingKind
    let plan: BuildingSounds.ServicePlan
    let done: () -> Void
    var elapsed = 0.0
    /// Wall-clock start (app.now), so backgrounding or screen lock does
    /// not corrupt completion: on return, elapsed catches up to real
    /// time and the service finishes if its span has passed.
    var startedAt: Double?
    var stageIndex = -1
    var lastRepeat = 0.0
    var repeatCount = 0
    var finished = false

    public init(_ app: GameApp, svc: GameService, kind: BuildingKind,
                plan: BuildingSounds.ServicePlan, done: @escaping () -> Void) {
        self.svc = svc; self.kind = kind; self.plan = plan; self.done = done
        super.init(app)
    }
    public override var context: InputContext { .narrate }
    public override func title() -> String { svc.name }
    public var fraction: Double { plan.seconds <= 0 ? 1 : min(1, elapsed / plan.seconds) }
    public var percent: Int { Int((fraction * 100).rounded()) }
    public var remainingSeconds: Int { max(0, Int((plan.seconds - elapsed).rounded(.up))) }

    public override func onShow() {
        if startedAt == nil { startedAt = app.now }
        app.ambience(BuildingSounds.ambience(kind))
        app.sfx("shop_bell", vol: 0.6)
        app.say("Starting \(svc.name) at \(svc.place). It takes about \(svc.minutes) minutes here, about \(BuildingSounds.realDurationText(seconds: plan.seconds)) for you. Listen to the place around you. Press Enter to skip ahead, or ask for progress any time.", true)
        advanceStageIfNeeded()
    }

    func advanceStageIfNeeded() {
        var next = stageIndex
        for (i, stage) in plan.stages.enumerated() where fraction >= stage.fraction { next = i }
        guard next > stageIndex else { return }
        // Sound stages crossed; after a large jump (backgrounding), only
        // the newest stage sounds so there is no burst of stale earcons.
        // Only the newest stage is narrated so speech never queues up.
        let crossed = Array((stageIndex + 1)...next)
        for i in (crossed.count > 2 ? [next] : crossed) {
            app.sfx(plan.stages[i].sound, pan: plan.stages[i].pan)
            app.serviceHaptic(kind: kind, stage: i)
        }
        stageIndex = next
        let stage = plan.stages[next]
        lastRepeat = elapsed
        if next > 0 {
            app.say("\(stage.title), \(percent) percent. \(stage.narration)", true)
        }
    }

    func progressText() -> String {
        let stage = plan.stages[max(0, stageIndex)]
        return "\(svc.name): current action, \(stage.title). \(percent) percent done, about \(BuildingSounds.realDurationText(seconds: Double(remainingSeconds))) left. Enter skips ahead."
    }

    public override func update(_ dt: Double) {
        guard !finished else { return }
        elapsed += dt
        if let startedAt, app.now > startedAt {
            elapsed = max(elapsed, app.now - startedAt)
        }
        if elapsed >= plan.seconds { finish(skipped: false); return }
        advanceStageIfNeeded()
        // Gentle repeating service sounds and haptics between stages,
        // moving around the room a little, scaled to the span: every
        // 30 seconds in a haircut, every minute in an hour-long massage,
        // so long full-real-time services stay alive without frantic
        // looping or battery blowups.
        if elapsed - lastRepeat >= plan.repeatInterval {
            lastRepeat = elapsed
            repeatCount += 1
            let stage = plan.stages[max(0, stageIndex)]
            let keys = [stage.sound, BuildingSounds.detail(kind), BuildingSounds.action(kind), BuildingSounds.checkIn(kind)]
            let key = keys[repeatCount % keys.count]
            let pan = [-0.35, 0.0, 0.35, 0.0][repeatCount % 4]
            app.sfx(key, pan: pan, vol: 0.55)
            app.serviceHaptic(kind: kind, stage: max(0, stageIndex), repeatPulse: true)
        }
    }

    func finish(skipped: Bool) {
        guard !finished else { return }
        finished = true
        if app.stack.last === self { app.popQuiet() }
        if skipped { app.say("Skipping ahead to the end of \(svc.name).", true) }
        done()
    }

    public override func key(_ ev: KeyEvent) {
        switch ev.k {
        case .enter, .space, .escape:
            app.host?.stopSpeech(); finish(skipped: true)
        case .speakCurrent, .down, .right, .char("p"):
            app.say(progressText(), true)
        case .ctrl:
            app.host?.stopSpeech()
        case .f1:
            app.say("You are using a service. Realistic services run in full real time, 1 real minute per game minute, with the sounds of the building. Enter skips ahead. Down or P says how far through you are, with percent and real time left. Settings, Service timing, can make services quick or instant.", true)
        default:
            break
        }
    }
}
