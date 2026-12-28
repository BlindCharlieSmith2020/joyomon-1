// SPDX-License-Identifier: GPL-2.0-or-later
// Settings and save data, stored as JSON in Application Support.
import Foundation

public struct Volumes: Codable, Equatable {
    public var master = 1.0
    public var music = 0.6
    public var sfx = 0.9
    public var ambience = 0.6
    public var voices = 0.9
    public init() {}
    public subscript(_ k: String) -> Double {
        switch k { case "master": return master; case "music": return music; case "sfx": return sfx; case "ambience": return ambience; case "voices": return voices; default: return 1 }
    }
}

public struct Settings: Codable, Equatable {
    public var volumes = Volumes()
    public var speech = "auto"            // auto, voiceover, voice
    public var speech_rate = 0
    public var haptics = true
    public var device_haptics = true
    public var haptic_strength = "high"
    public var haptic_triggers = true
    /// One-time migration marker: older saves had adaptive triggers off by default (experimental) and
    /// medium strength, so the PS5 feel was invisible. First load after this change turns both up;
    /// after that the player's own choices are kept.
    public var ps5_haptics_defaults_applied = true
    public var needs = "normal"           // normal, slow, off
    public var care = "normal"
    public var narration = "normal"       // fast, normal, slow, manual
    public var wall_sounds = true
    /// Manamon-style cardinal wall sonar (1.4.0): four continuous tones whose
    /// loudness follows the nearest wall north, south, west and east.
    public var wall_sonar = true
    public var wall_sonar_volume = 0.5   // 0 ... 1, before master/sfx volumes
    public var wall_sonar_range = 8      // steps, 3 ... 15
    /// Soft chime from the nearest door or exit, louder as you approach.
    public var door_beacon = true
    /// Manamon-style continuous spatial beacon loops (1.4.10): people,
    /// doors, chests, healing places, shops and useful objects.
    public var beacon_sounds = true
    public var beacon_volume = 0.55
    public var beacon_range = 10
    /// Duck music under speech. Off by default (Charlie: no need).
    public var duck_speech = false
    public var announce_health = true
    public var encounter_rate = "normal"  // low, normal, high
    public var sound_pack = "default"
    /// 1.2.0: the built-in voice: auto, nz_female, nz_male, mi_female, mi_male.
    public var voice = "auto"
    /// 1.4.1: character voice casting, group id -> installed voice profile.
    public var character_voices: [String: VoiceProfile] = [:]
    /// Service timing: realistic (1 real minute per game minute),
    /// shorter (1 real second per game minute), quick, instant. Governs
    /// services, showering, care, eating, drinking, travel and sleep;
    /// existing saves keep realistic unless Charlie chose a shorten.
    public var service_timing = "realistic"
    /// Descriptions: gentle, vivid, graphic (default), ultra, extreme.
    /// Existing saves keep their chosen intensity; Ultra/Extreme opt-in.
    public var description_intensity = "graphic"
    /// Sickness frequency: normal, low, off.
    public var sickness_frequency = "normal"
    /// Sickness intensity: gentle (existing behaviour), realistic,
    /// punishing. Existing saves stay gentle until Charlie chooses.
    public var sickness_intensity = "gentle"
    /// Narration verbosity: every_action (default) or stage_summaries.
    public var narration_verbosity = "every_action"
    /// DualSense service-stage haptics intensity, 0...1.5 (default 100 percent).
    public var service_haptic_intensity = 1.0
    /// Incoming calls from anyone: off, low, normal (default), chatty.
    public var incoming_call_frequency = "normal"
    /// Cyber-attack events: off, rare (default), normal. Drill always available.
    public var cyber_attack_events = "rare"
    /// Random day sensations (1.4.19): off, low, normal (default), frequent.
    /// New feature is on for existing saves, as Charlie asked for it.
    public var random_sensations = "normal"
    /// Dystonia and UTI sensations within the random day sensations.
    /// On by default as requested; separately switchable.
    public var dystonia_uti_sensations = true
    public init() {}
    enum CodingKeys: String, CodingKey { case volumes, speech, speech_rate, haptics, device_haptics, haptic_strength, haptic_triggers, ps5_haptics_defaults_applied, needs, care, narration, wall_sounds, wall_sonar, wall_sonar_volume, wall_sonar_range, door_beacon, beacon_sounds, beacon_volume, beacon_range, duck_speech, announce_health, encounter_rate, sound_pack, voice, character_voices, service_timing, description_intensity, sickness_frequency, sickness_intensity, narration_verbosity, service_haptic_intensity, incoming_call_frequency, cyber_attack_events, random_sensations, dystonia_uti_sensations }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let v = try c.decodeIfPresent(type(of: volumes), forKey: .volumes) { volumes = v }
        if let v = try c.decodeIfPresent(type(of: speech), forKey: .speech) { speech = v }
        if let v = try c.decodeIfPresent(type(of: speech_rate), forKey: .speech_rate) { speech_rate = v }
        if let v = try c.decodeIfPresent(type(of: haptics), forKey: .haptics) { haptics = v }
        if let v = try c.decodeIfPresent(type(of: device_haptics), forKey: .device_haptics) { device_haptics = v }
        if let v = try c.decodeIfPresent(type(of: haptic_strength), forKey: .haptic_strength) { haptic_strength = v }
        if let v = try c.decodeIfPresent(type(of: haptic_triggers), forKey: .haptic_triggers) { haptic_triggers = v }
        if let v = try c.decodeIfPresent(type(of: ps5_haptics_defaults_applied), forKey: .ps5_haptics_defaults_applied) {
            ps5_haptics_defaults_applied = v
        } else {
            // Save from before PS5 defaults: turn adaptive triggers on and strength up once.
            haptic_triggers = true
            haptic_strength = "high"
            ps5_haptics_defaults_applied = true
        }
        if let v = try c.decodeIfPresent(type(of: needs), forKey: .needs) { needs = v }
        if let v = try c.decodeIfPresent(type(of: care), forKey: .care) { care = v }
        if let v = try c.decodeIfPresent(type(of: narration), forKey: .narration) { narration = v }
        if let v = try c.decodeIfPresent(type(of: wall_sounds), forKey: .wall_sounds) { wall_sounds = v }
        if let v = try c.decodeIfPresent(type(of: wall_sonar), forKey: .wall_sonar) { wall_sonar = v }
        if let v = try c.decodeIfPresent(type(of: wall_sonar_volume), forKey: .wall_sonar_volume) { wall_sonar_volume = min(1.0, max(0.0, v)) }
        if let v = try c.decodeIfPresent(type(of: wall_sonar_range), forKey: .wall_sonar_range) { wall_sonar_range = clampInt(v, WallSonar.minRange, WallSonar.maxRange) }
        if let v = try c.decodeIfPresent(type(of: door_beacon), forKey: .door_beacon) { door_beacon = v }
        if let v = try c.decodeIfPresent(type(of: beacon_sounds), forKey: .beacon_sounds) { beacon_sounds = v }
        if let v = try c.decodeIfPresent(type(of: beacon_volume), forKey: .beacon_volume) { beacon_volume = min(1.0, max(0.0, v)) }
        if let v = try c.decodeIfPresent(type(of: beacon_range), forKey: .beacon_range) { beacon_range = clampInt(v, BeaconSounds.minRange, BeaconSounds.maxRange) }
        if let v = try c.decodeIfPresent(type(of: duck_speech), forKey: .duck_speech) { duck_speech = v }
        if let v = try c.decodeIfPresent(type(of: announce_health), forKey: .announce_health) { announce_health = v }
        if let v = try c.decodeIfPresent(type(of: encounter_rate), forKey: .encounter_rate) { encounter_rate = v }
        if let v = try c.decodeIfPresent(type(of: sound_pack), forKey: .sound_pack) { sound_pack = v }
        if let v = try c.decodeIfPresent(type(of: voice), forKey: .voice) { voice = v }
        if let v = try c.decodeIfPresent(type(of: character_voices), forKey: .character_voices) { character_voices = v }
        if let v = try c.decodeIfPresent(type(of: service_timing), forKey: .service_timing), ["realistic", "shorter", "quick", "instant"].contains(v) { service_timing = v }
        if let v = try c.decodeIfPresent(type(of: description_intensity), forKey: .description_intensity), ["gentle", "vivid", "graphic", "ultra", "extreme"].contains(v) { description_intensity = v }
        if let v = try c.decodeIfPresent(type(of: sickness_frequency), forKey: .sickness_frequency), ["normal", "low", "off"].contains(v) { sickness_frequency = v }
        if let v = try c.decodeIfPresent(type(of: sickness_intensity), forKey: .sickness_intensity), ["gentle", "realistic", "punishing"].contains(v) { sickness_intensity = v }
        if let v = try c.decodeIfPresent(type(of: narration_verbosity), forKey: .narration_verbosity), ["every_action", "stage_summaries"].contains(v) { narration_verbosity = v }
        if let v = try c.decodeIfPresent(type(of: service_haptic_intensity), forKey: .service_haptic_intensity) { service_haptic_intensity = min(1.5, max(0.0, v)) }
        if let v = try c.decodeIfPresent(type(of: incoming_call_frequency), forKey: .incoming_call_frequency), ["off", "low", "normal", "chatty"].contains(v) { incoming_call_frequency = v }
        if let v = try c.decodeIfPresent(type(of: cyber_attack_events), forKey: .cyber_attack_events), ["off", "rare", "normal"].contains(v) { cyber_attack_events = v }
        if let v = try c.decodeIfPresent(type(of: random_sensations), forKey: .random_sensations), ["off", "low", "normal", "frequent"].contains(v) { random_sensations = v }
        if let v = try c.decodeIfPresent(type(of: dystonia_uti_sensations), forKey: .dystonia_uti_sensations) { dystonia_uti_sensations = v }
    }

    public var needsRate: Double { needs == "off" ? 0 : needs == "slow" ? 0.4 : 1 }
    public var careRate: Double { care == "off" ? 0 : care == "slow" ? 0.4 : 1 }
}

public struct SaveData: Codable {
    public var version = 1
    public var name = "Charlie"
    public var gender = "boy"              // boy, girl, neither
    public var map = "whangarei_home"
    public var x = 2
    public var y = 2
    public var facing = Dir.south
    public var money = 300
    public var team: [Creature] = []
    public var box: [Creature] = []
    public var bag: [String: Int] = [:]
    public var flags: Set<String> = []
    public var beaten: Set<String> = []
    public var seen: Set<String> = []
    public var caught: Set<String> = []
    public var visited: Set<String> = ["whangarei"]
    public var unlocked: Set<String> = []
    public var minutes = 7 * 60 + 30       // time of day
    public var day = 1
    public var needs = Needs()
    public var steps = 0
    public var lastClinic = "whangarei_home"
    public var starter = ""
    public var settings = Settings()
    public var playSeconds = 0.0
    public var started = false
    public var rngSeed: UInt64 = 1
    // 1.2.0: the in-game iPad Air 3 and ASB banking. Older saves load with these defaults.
    public var savings = 0                 // the ASB savings account, in dollars
    public var ipadName = ""
    public var ipadPasscode = ""
    public var ipadOS = 0                  // index into ExtrasData.ipadOS of the installed iPadOS version
    public var ipadCheckedDay = 0          // the in-game day the last update was installed (or the iPad set up)
    // One NZ iPhone 18 Pro bought in-game. Older saves load with these defaults.
    public var iphoneName = ""
    public var iphonePasscode = ""
    public var iphoneStorage = ""
    public var iphoneColour = ""
    public var iphonePlan = ""
    public var iphonePlanMonthly = 0
    public var iphoneBalance = 0
    public var iphoneTermMonths = 0
    public var iphoneNextBillDay = 0
    public var appleIDEmail = ""
    public var outfitColour = "blue"
    public var caneColour = "white and red"
    public var hatStyle = "no hat"
    public var backpackStyle = "plain"
    public var wallpaper = "Whangārei Falls"
    public var ringtone = "Opening"
    public var darkMode = false
    public var moneyCents = 0              // cents part of everyday money, 0...99, for exact NZ prices
    public var characterMobile = ""        // fictional in-game One NZ number (021 555 ...)
    public var motherMobile = ""           // fictional in-game number for Mum Mere (027 555 ...)
    public var laptopModel = ""
    public var appointments: [GameAppointment] = []   // booked doctor/hospital/shop services
    // Inside a generated building interior (building_visit): where the way out leads.
    public var buildingReturnMap = ""
    public var buildingReturnX = 0
    public var buildingReturnY = 0
    public var buildingReturnName = ""
    public var textSize = "default"
    // 1.4.5 phone, laptop and sickness state. Older saves default safely.
    public var phoneMessages: [PhoneMessage] = []
    public var sicknessID = ""
    public var sicknessDaysLeft = 0
    public var sicknessCare = 0
    public var sicknessStrain = 0
    /// Neutral in-game starting weight, not Charlie's real weight; changes with food, activity, sickness and time.
    public var playerWeightKg = 80.0
    public var lastWeighDay = 0
    /// "day|who|kg" entries, newest last.
    public var weightHistory: [String] = []
    public var recentCalls: [String] = []
    public var missedCalls: [String] = []
    public var voicemails: [String] = []
    public var laptopReader = ""
    // 1.4.14 in-game device software state. Empty version/build means the
    // stable release that shipped with the device; older saves therefore
    // open on stable with the developer beta channel available.
    public var iphoneOSVersion = ""
    public var iphoneOSBuild = ""
    public var iphonePreviousOSVersion = ""
    public var iphonePreviousOSBuild = ""
    public var iphoneBetaChannel = "developer"
    public var ipadBetaVersion = ""
    public var ipadBetaBuild = ""
    public var ipadPreviousBetaVersion = ""
    public var ipadPreviousBetaBuild = ""
    public var ipadBetaChannel = "developer"
    // 1.4.15 Kindness Detector: people Charlie chose to protect.
    // Older saves decode with an empty list.
    public var protectedPeople: [ProtectedPerson] = []
    // 1.4.16 massive update. Older saves decode with empty defaults.
    public var pets: [Pet] = []
    public var villainStates: [VillainState] = Villains.defaultStates()
    public var voiceChatTranscript: [VoiceChatTranscriptEntry] = []
    // 1.4.19 random day sensations. Absolute game minutes (day * 1440 + minutes).
    // Older saves decode with no active sensation and scheduling starting fresh.
    public var sensationID = ""
    public var sensationStartedAt = 0
    public var sensationEndsAt = 0
    public var sensationNextAt = 0
    public var sensationReminded = false
    public var sensationCareDone = 0
    public var sensationCounts: [String: Int] = [:]
    public var sensationHistory: [String] = []
    // 1.4.19 Reality Portal: the clinic to return to from Charlie's bedroom.
    public var portalReturnClinic = ""
    public var portalReturnX = 0
    public var portalReturnY = 0
    public init() {}
    enum CodingKeys: String, CodingKey { case version, name, gender, map, x, y, facing, money, team, box, bag, flags, beaten, seen, caught, visited, unlocked, minutes, day, needs, steps, lastClinic, starter, settings, playSeconds, started, rngSeed, savings, ipadName, ipadPasscode, ipadOS, ipadCheckedDay, iphoneName, iphonePasscode, iphoneStorage, iphoneColour, iphonePlan, iphonePlanMonthly, iphoneBalance, iphoneTermMonths, iphoneNextBillDay, appleIDEmail, outfitColour, caneColour, hatStyle, backpackStyle, wallpaper, ringtone, darkMode, textSize, moneyCents, characterMobile, motherMobile, laptopModel, appointments, buildingReturnMap, buildingReturnX, buildingReturnY, buildingReturnName, phoneMessages, sicknessID, sicknessDaysLeft, sicknessCare, sicknessStrain, laptopReader, playerWeightKg, lastWeighDay, weightHistory, recentCalls, missedCalls, voicemails, iphoneOSVersion, iphoneOSBuild, iphonePreviousOSVersion, iphonePreviousOSBuild, iphoneBetaChannel, ipadBetaVersion, ipadBetaBuild, ipadPreviousBetaVersion, ipadPreviousBetaBuild, ipadBetaChannel, protectedPeople, pets, villainStates, voiceChatTranscript, sensationID, sensationStartedAt, sensationEndsAt, sensationNextAt, sensationReminded, sensationCareDone, sensationCounts, sensationHistory, portalReturnClinic, portalReturnX, portalReturnY }
    /// Every field is optional when loading, so saves from older versions still open.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let v = try c.decodeIfPresent(type(of: version), forKey: .version) { version = v }
        if let v = try c.decodeIfPresent(type(of: name), forKey: .name) { name = v }
        if let v = try c.decodeIfPresent(type(of: gender), forKey: .gender) { gender = v }
        if let v = try c.decodeIfPresent(type(of: map), forKey: .map) { map = v }
        if let v = try c.decodeIfPresent(type(of: x), forKey: .x) { x = v }
        if let v = try c.decodeIfPresent(type(of: y), forKey: .y) { y = v }
        if let v = try c.decodeIfPresent(type(of: facing), forKey: .facing) { facing = v }
        if let v = try c.decodeIfPresent(type(of: money), forKey: .money) { money = v }
        if let v = try c.decodeIfPresent(type(of: team), forKey: .team) { team = v }
        if let v = try c.decodeIfPresent(type(of: box), forKey: .box) { box = v }
        if let v = try c.decodeIfPresent(type(of: bag), forKey: .bag) { bag = v }
        if let v = try c.decodeIfPresent(type(of: flags), forKey: .flags) { flags = v }
        if let v = try c.decodeIfPresent(type(of: beaten), forKey: .beaten) { beaten = v }
        if let v = try c.decodeIfPresent(type(of: seen), forKey: .seen) { seen = v }
        if let v = try c.decodeIfPresent(type(of: caught), forKey: .caught) { caught = v }
        if let v = try c.decodeIfPresent(type(of: visited), forKey: .visited) { visited = v }
        if let v = try c.decodeIfPresent(type(of: unlocked), forKey: .unlocked) { unlocked = v }
        if let v = try c.decodeIfPresent(type(of: minutes), forKey: .minutes) { minutes = v }
        if let v = try c.decodeIfPresent(type(of: day), forKey: .day) { day = v }
        if let v = try c.decodeIfPresent(type(of: needs), forKey: .needs) { needs = v }
        if let v = try c.decodeIfPresent(type(of: steps), forKey: .steps) { steps = v }
        if let v = try c.decodeIfPresent(type(of: lastClinic), forKey: .lastClinic) { lastClinic = v }
        if let v = try c.decodeIfPresent(type(of: starter), forKey: .starter) { starter = v }
        if let v = try c.decodeIfPresent(type(of: settings), forKey: .settings) { settings = v }
        if let v = try c.decodeIfPresent(type(of: playSeconds), forKey: .playSeconds) { playSeconds = v }
        if let v = try c.decodeIfPresent(type(of: started), forKey: .started) { started = v }
        if let v = try c.decodeIfPresent(type(of: rngSeed), forKey: .rngSeed) { rngSeed = v }
        if let v = try c.decodeIfPresent(type(of: savings), forKey: .savings) { savings = v }
        if let v = try c.decodeIfPresent(type(of: ipadName), forKey: .ipadName) { ipadName = v }
        if let v = try c.decodeIfPresent(type(of: ipadPasscode), forKey: .ipadPasscode) { ipadPasscode = v }
        if let v = try c.decodeIfPresent(type(of: ipadOS), forKey: .ipadOS) { ipadOS = v }
        if let v = try c.decodeIfPresent(type(of: ipadCheckedDay), forKey: .ipadCheckedDay) { ipadCheckedDay = v }
        if let v = try c.decodeIfPresent(type(of: iphoneName), forKey: .iphoneName) { iphoneName = v }
        if let v = try c.decodeIfPresent(type(of: iphonePasscode), forKey: .iphonePasscode) { iphonePasscode = v }
        if let v = try c.decodeIfPresent(type(of: iphoneStorage), forKey: .iphoneStorage) { iphoneStorage = v }
        if let v = try c.decodeIfPresent(type(of: iphoneColour), forKey: .iphoneColour) { iphoneColour = v }
        if let v = try c.decodeIfPresent(type(of: iphonePlan), forKey: .iphonePlan) { iphonePlan = v }
        if let v = try c.decodeIfPresent(type(of: iphonePlanMonthly), forKey: .iphonePlanMonthly) { iphonePlanMonthly = v }
        if let v = try c.decodeIfPresent(type(of: iphoneBalance), forKey: .iphoneBalance) { iphoneBalance = v }
        if let v = try c.decodeIfPresent(type(of: iphoneTermMonths), forKey: .iphoneTermMonths) { iphoneTermMonths = v }
        if let v = try c.decodeIfPresent(type(of: iphoneNextBillDay), forKey: .iphoneNextBillDay) { iphoneNextBillDay = v }
        if let v = try c.decodeIfPresent(type(of: appleIDEmail), forKey: .appleIDEmail) { appleIDEmail = v }
        if let v = try c.decodeIfPresent(type(of: outfitColour), forKey: .outfitColour) { outfitColour = v }
        if let v = try c.decodeIfPresent(type(of: caneColour), forKey: .caneColour) { caneColour = v }
        if let v = try c.decodeIfPresent(type(of: hatStyle), forKey: .hatStyle) { hatStyle = v }
        if let v = try c.decodeIfPresent(type(of: backpackStyle), forKey: .backpackStyle) { backpackStyle = v }
        if let v = try c.decodeIfPresent(type(of: wallpaper), forKey: .wallpaper) { wallpaper = v }
        if let v = try c.decodeIfPresent(type(of: ringtone), forKey: .ringtone) { ringtone = v }
        if let v = try c.decodeIfPresent(type(of: darkMode), forKey: .darkMode) { darkMode = v }
        if let v = try c.decodeIfPresent(type(of: textSize), forKey: .textSize) { textSize = v }
        if let v = try c.decodeIfPresent(type(of: moneyCents), forKey: .moneyCents) { moneyCents = v }
        if let v = try c.decodeIfPresent(type(of: characterMobile), forKey: .characterMobile) { characterMobile = v }
        if let v = try c.decodeIfPresent(type(of: motherMobile), forKey: .motherMobile) { motherMobile = v }
        if let v = try c.decodeIfPresent(type(of: laptopModel), forKey: .laptopModel) { laptopModel = v }
        if let v = try c.decodeIfPresent(type(of: appointments), forKey: .appointments) { appointments = v }
        if let v = try c.decodeIfPresent(type(of: buildingReturnMap), forKey: .buildingReturnMap) { buildingReturnMap = v }
        if let v = try c.decodeIfPresent(type(of: buildingReturnX), forKey: .buildingReturnX) { buildingReturnX = v }
        if let v = try c.decodeIfPresent(type(of: buildingReturnY), forKey: .buildingReturnY) { buildingReturnY = v }
        if let v = try c.decodeIfPresent(type(of: buildingReturnName), forKey: .buildingReturnName) { buildingReturnName = v }
        if let v = try c.decodeIfPresent(type(of: phoneMessages), forKey: .phoneMessages) { phoneMessages = v }
        if let v = try c.decodeIfPresent(type(of: sicknessID), forKey: .sicknessID) { sicknessID = v }
        if let v = try c.decodeIfPresent(type(of: sicknessDaysLeft), forKey: .sicknessDaysLeft) { sicknessDaysLeft = v }
        if let v = try c.decodeIfPresent(type(of: sicknessCare), forKey: .sicknessCare) { sicknessCare = v }
        if let v = try c.decodeIfPresent(type(of: sicknessStrain), forKey: .sicknessStrain) { sicknessStrain = v }
        if let v = try c.decodeIfPresent(type(of: laptopReader), forKey: .laptopReader) { laptopReader = v }
        if let v = try c.decodeIfPresent(type(of: playerWeightKg), forKey: .playerWeightKg) { playerWeightKg = v }
        if let v = try c.decodeIfPresent(type(of: lastWeighDay), forKey: .lastWeighDay) { lastWeighDay = v }
        if let v = try c.decodeIfPresent(type(of: weightHistory), forKey: .weightHistory) { weightHistory = v }
        if let v = try c.decodeIfPresent(type(of: recentCalls), forKey: .recentCalls) { recentCalls = v }
        if let v = try c.decodeIfPresent(type(of: missedCalls), forKey: .missedCalls) { missedCalls = v }
        if let v = try c.decodeIfPresent(type(of: voicemails), forKey: .voicemails) { voicemails = v }
        if let v = try c.decodeIfPresent(type(of: iphoneOSVersion), forKey: .iphoneOSVersion) { iphoneOSVersion = v }
        if let v = try c.decodeIfPresent(type(of: iphoneOSBuild), forKey: .iphoneOSBuild) { iphoneOSBuild = v }
        if let v = try c.decodeIfPresent(type(of: iphonePreviousOSVersion), forKey: .iphonePreviousOSVersion) { iphonePreviousOSVersion = v }
        if let v = try c.decodeIfPresent(type(of: iphonePreviousOSBuild), forKey: .iphonePreviousOSBuild) { iphonePreviousOSBuild = v }
        if let v = try c.decodeIfPresent(type(of: iphoneBetaChannel), forKey: .iphoneBetaChannel) { iphoneBetaChannel = v }
        if let v = try c.decodeIfPresent(type(of: ipadBetaVersion), forKey: .ipadBetaVersion) { ipadBetaVersion = v }
        if let v = try c.decodeIfPresent(type(of: ipadBetaBuild), forKey: .ipadBetaBuild) { ipadBetaBuild = v }
        if let v = try c.decodeIfPresent(type(of: ipadPreviousBetaVersion), forKey: .ipadPreviousBetaVersion) { ipadPreviousBetaVersion = v }
        if let v = try c.decodeIfPresent(type(of: ipadPreviousBetaBuild), forKey: .ipadPreviousBetaBuild) { ipadPreviousBetaBuild = v }
        if let v = try c.decodeIfPresent(type(of: ipadBetaChannel), forKey: .ipadBetaChannel) { ipadBetaChannel = v }
        if let v = try c.decodeIfPresent(type(of: protectedPeople), forKey: .protectedPeople) { protectedPeople = v }
        if let v = try c.decodeIfPresent(type(of: pets), forKey: .pets) { pets = v }
        if let v = try c.decodeIfPresent(type(of: villainStates), forKey: .villainStates), !v.isEmpty { villainStates = v }
        if let v = try c.decodeIfPresent(type(of: voiceChatTranscript), forKey: .voiceChatTranscript) { voiceChatTranscript = v }
        if let v = try c.decodeIfPresent(type(of: sensationID), forKey: .sensationID) { sensationID = v }
        if let v = try c.decodeIfPresent(type(of: sensationStartedAt), forKey: .sensationStartedAt) { sensationStartedAt = v }
        if let v = try c.decodeIfPresent(type(of: sensationEndsAt), forKey: .sensationEndsAt) { sensationEndsAt = v }
        if let v = try c.decodeIfPresent(type(of: sensationNextAt), forKey: .sensationNextAt) { sensationNextAt = v }
        if let v = try c.decodeIfPresent(type(of: sensationReminded), forKey: .sensationReminded) { sensationReminded = v }
        if let v = try c.decodeIfPresent(type(of: sensationCareDone), forKey: .sensationCareDone) { sensationCareDone = v }
        if let v = try c.decodeIfPresent(type(of: sensationCounts), forKey: .sensationCounts) { sensationCounts = v }
        if let v = try c.decodeIfPresent(type(of: sensationHistory), forKey: .sensationHistory) { sensationHistory = v }
        if let v = try c.decodeIfPresent(type(of: portalReturnClinic), forKey: .portalReturnClinic) { portalReturnClinic = v }
        if let v = try c.decodeIfPresent(type(of: portalReturnX), forKey: .portalReturnX) { portalReturnX = v }
        if let v = try c.decodeIfPresent(type(of: portalReturnY), forKey: .portalReturnY) { portalReturnY = v }
    }

    public var badges: Int { (1...8).filter { flags.contains("badge\($0)") }.count }
    public var night: Bool { let h = minutes / 60; return h >= 20 || h < 6 }
    public var timeText: String {
        let h = minutes / 60, mm = minutes % 60
        let h12 = h % 12 == 0 ? 12 : h % 12
        return "\(h12):\(mm < 10 ? "0" : "")\(mm) \(h < 12 ? "a m" : "p m"), day \(day)"
    }
    public var totalMoneyCents: Int { money * 100 + moneyCents }
    public var moneyText: String { MoneyText.format(cents: totalMoneyCents) }
    public mutating func spendCents(_ cents: Int) -> Bool {
        guard totalMoneyCents >= cents else { return false }
        let left = totalMoneyCents - cents; money = left / 100; moneyCents = left % 100; return true
    }
    public func count(_ item: String) -> Int { bag[item] ?? 0 }
    public mutating func add(_ item: String, _ n: Int) {
        let v = (bag[item] ?? 0) + n
        bag[item] = v <= 0 ? nil : v
    }
}

public final class SaveStore {
    public let url: URL
    public var d: SaveData
    public init(url: URL) {
        self.url = url
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(SaveData.self, from: data) { d = s } else { d = SaveData() }
    }
    public var exists: Bool { FileManager.default.fileExists(atPath: url.path) && d.started }
    @discardableResult public func save() -> Bool {
        let enc = JSONEncoder()
        guard let data = try? enc.encode(d) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }
}
