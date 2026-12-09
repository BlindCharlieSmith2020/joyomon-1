// SPDX-License-Identifier: GPL-2.0-or-later
// Trainers: route trainers, gym leaders, the rival and the Gorse Syndicate. All original characters.
import Foundation

public struct Trainer {
    public let id: String
    public let name: String
    public let cls: String
    public let team: [(String, Int, Int)]     // species (RIVAL = Tama's partner), level, form
    public let intro: String
    public let lose: String
    public let music: String
    public let canLose: Bool
    public var title: String { cls.isEmpty ? name : "\(cls) \(name)" }
    public var money: Int { (team.map { $0.1 }.max() ?? 5) * (music == "mus_battle_gym" ? 60 : music == "mus_battle_villain" ? 40 : 25) }
}

private func T(_ id: String, _ name: String, _ cls: String, _ team: String, _ intro: String, _ lose: String,
               music: String = "mus_battle_trainer", canLose: Bool = false) -> Trainer {
    let t = team.split(separator: ",").map { s -> (String, Int, Int) in
        let p = s.trimmingCharacters(in: .whitespaces).split(separator: ":")
        return (String(p[0]), Int(p[1])!, p.count > 2 ? Int(p[2])! : 0)
    }
    return Trainer(id: id, name: name, cls: cls, team: t, intro: intro, lose: lose, music: music, canLose: canLose)
}

public enum Trainers {
    static let gym = "mus_battle_gym", villain = "mus_battle_villain"
    public static let all: [Trainer] = [
        // Rival
        T("rival1", "Tama", "Rival", "RIVAL:5", "Kia ora, {p}! Let's see whose partner is stronger. Ready?", "Aw, not bad! I'll get you next time.", canLose: true),
        T("rival2", "Tama", "Rival", "weka:16,korimako:16,RIVAL:18", "Two badges each! Let's find out who's been training harder.", "Ka pai. You're getting really good."),
        T("rival3", "Tama", "Rival", "weka:26,tui:26,keajuv:25,RIVAL:28", "The air's thin up here. Perfect for a battle!", "Okay, okay. Go on, the gym's all yours."),
        T("rival4", "Tama", "Rival", "weka:36,tui:36,kea:36,tupoupou:35,RIVAL:38", "Saw the dolphins from the ferry? Me too. Now, battle!", "Every time I think I've caught up..."),
        T("rival5", "Tama", "Rival", "weka:50,tui:50,kea:51,tupoupou:50,kotuku:50,RIVAL:53", "We started in Whangārei and ended up at the bottom of the country. One last battle, for real this time!", "That was the best battle of my life. Thanks, {p}."),
        // Version 1.1: the new towns, the Champion Cups and the last of the Gorse Syndicate
        T("t_taupo", "Hine", "Kayaker", "kotare:27,tuna:28,whio:28", "The lake's flat calm today. Perfect for a battle!", "Ka pai! I'm off for a paddle to cool down."),
        T("t_waitahanui", "Bruce", "Angler", "tunaelver:24,koura:26,tuna:27", "Shh, you'll scare the trout. Fine, a quick battle.", "Reckon I'll catch more fish than battles today."),
        T("t_tepuke", "Raj", "Orchardist", "huhu:26,kaka:27,hihi:27", "My Joyomon guard the orchard from possums. Let's see how they go against you!", "Fair enough. Have a kiwifruit for the road."),
        T("t_tauranga", "Logan", "Sailor", "titi:31,toroa:33,kekeno:33", "Wind's up on the harbour, and so am I. Battle!", "Blown away. Literally."),
        T("t_taihape", "Gus", "Farmer", "weka:28,pukeko:28,kea:29", "Gumboots on? Let's go!", "You'd do well at Gumboot Day, I reckon."),
        T("t_mangaweka", "Jess", "Rafter", "whio:29,kotare:29,karearea:30", "The rapids are nothing next to my team!", "Swept away. Nice one."),
        T("t_opunake", "Ana", "Surfer", "korora:30,kekeno:31,titi:31", "Paddle out with me? Battle first!", "Wiped out. Choice battle though."),
        T("t_nelson", "Sione", "Tramper", "kereru:37,kaka:37,kea:38", "I've tramped the whole Abel Tasman. Let's see your stamina.", "Phew. Time for an ice cream on Trafalgar Street."),
        T("t_christchurch", "Olivia", "Punter", "kotuku:39,whio:38,tuna:39", "Mind the punt pole! Let's battle on the riverbank.", "You've sunk me. Gently."),
        T("cup1a", "Wiremu", "Ace trainer", "toroa:52,kekeno:52,tupoupou:53", "Only champions make it in here.", "You belong here."),
        T("cup1b", "Grace", "Ace trainer", "tawaki:53,kotuku:53,titi:52", "Ready to feel the sea breeze?", "Swept off my feet!"),
        T("cup1", "Moana", "Cup champion", "toroa:56,kekeno:56,tupoupou:57,kotuku:57,tawaki:58,korora:56", "Welcome to the Mauao Cup. I don't hold back.", "The Mauao Cup is yours. Mauao would be proud.", music: gym),
        T("cup2a", "Fergus", "Ace trainer", "kea:53,piwauwau:53,takahe:54", "The Southern Alps made my team tough.", "Not tough enough!"),
        T("cup2b", "Mei Ling", "Ace trainer", "wetapunga:53,karearea:54,kokako:53", "I trained in the Port Hills every morning.", "You're stronger than a southerly."),
        T("cup2", "Harriet", "Cup champion", "takahe:58,kea:58,karearea:58,wetapunga:58,kokako:59,eldertuatara:59", "The Ōtautahi Cup. Only the best trainers in Aotearoa have won it. Ready?", "Remarkable. The Ōtautahi Cup is yours.", music: gym),
        T("thistle", "Kev Thistle", "Gorse leftover", "katipo:58,wetapunga:59,huhu:58,kea:60", "Seeds everywhere, kid. You can't stop gorse.", "Alright, alright! I'll pull the gorse out myself.", music: villain),
        // Gorse Syndicate
        T("grunt_r1", "Darren", "Gorse grunt", "weta:6,katipo:7", "Oi! This kiwi egg is worth a fortune. Back off!", "Fine! Take the egg, see if I care.", music: villain),
        T("stacey1", "Stacey Vane", "Gorse admin", "katipo:13,huhugrub:12,weta:14", "The Gorse Syndicate grows wherever it likes, just like gorse. Out of my way.", "Hmph. Victor won't be pleased.", music: villain),
        T("grant1", "Grant Marsh", "Gorse admin", "koura:18:1,pukeko:19:1,katipo:18", "This geothermal field could power a fortune. Who cares about a few mud pools?", "You've cost us a whole drilling rig, kid.", music: villain),
        T("stacey2", "Stacey Vane", "Gorse admin", "katipo:27,wetapunga:28,huhu:27", "You again? Let's settle this on the coast.", "Wellington. That's where Victor is. Not that I told you.", music: villain),
        T("grunt_we", "Shane", "Gorse grunt", "huhu:29,katipo:29", "Members only on this wharf!", "Ugh, the boss is right behind me.", music: villain),
        T("victor1", "Victor Thorne", "Gorse boss", "katipo:31,karearea:32,wetapunga:33", "Native forest, native birds... wasted land. Gorse spreads, and so shall we.", "Interesting. You'll regret following me south.", music: villain),
        T("grunt_ka", "Kev", "Gorse grunt", "katipo:34,wetapunga:34", "We're just moving these seals off the rocks. Nothing to see.", "Alright, alright, we'll leave the seals alone!", music: villain),
        T("grant2", "Grant Marsh", "Gorse admin", "koura:38:1,takahe:39,karearea:40", "The great eagle of the peaks will make Victor unstoppable. You're too late.", "It's free... The eagle's flying free...", music: villain),
        T("victor2", "Victor Thorne", "Gorse boss", "katipo:48,huhu:48,wetapunga:49,toroa:49,karearea:51", "The end of the line, at the end of the country. Show me what your native creatures can really do.", "So this is what it means to belong to a place. I... understand.", music: villain),
        // Gym leaders
        T("g1", "Rāwiri Paki", "Leader", "mokokakariki:9,huhugrub:10,kaka:12", "Kia ora! The forests of Te Tai Tokerau taught me patience. Let's see what you've learned.", "Ka pai! You've earned the Kauri Badge.", music: gym),
        T("g2", "Priya Sharma", "Leader", "weka:15:1,weka:16:1,karearea:17", "Auckland sits on more than fifty volcanoes. Feel the heat!", "Brilliant battle. The Cone Badge is yours.", music: gym),
        T("g3", "Hēmi Rangi", "Leader", "koura:20:1,pukeko:21:1,koura:22:1", "Rotorua's steam has warmed my family for generations. Let's see if you can handle it.", "You kept your cool. Here's the Geyser Badge.", music: gym),
        T("g4", "Ellie McKenzie", "Leader", "piwauwau:25,pupurangi:26,wetapunga:27", "Mountains don't move for anyone. Neither do my Joyomon.", "Solid as rock. Take the Summit Badge.", music: gym),
        T("g5", "Sam Faleolo", "Leader", "whio:30,whio:31,toroa:32", "You can't beat Wellington on a good day! Hang on to your hat.", "Blown away! The Gale Badge is yours.", music: gym),
        T("g6", "Mei Chen", "Leader", "tupoupou:35,kekeno:36,kotuku:37", "The sea at Kaikōura goes down kilometres just offshore. Dive in!", "Like the tide, you just kept coming. The Tide Badge.", music: gym),
        T("g7", "Callum Fraser", "Leader", "piwauwau:40,kekeno:41,kea:41,tawaki:42", "Snow, ice and rain, all in one day. That's Fiordland. Ready?", "Ach, well fought. The Fiord Badge.", music: gym),
        T("g8", "Kahurangi Tipene", "Leader", "ruru:45,pekapeka:45,korora:46,roroa:47,kakapo:48", "On Rakiura the night sky glows. My Joyomon see in the dark. Do yours?", "You shine brighter than the aurora. The Aurora Badge, the last one.", music: gym),
        // Gym trainers
        T("g1a", "Mere", "Ranger", "piwakawaka:7,weka:7", "The bush is full of surprises!", "Ka pai."),
        T("g1b", "Joe", "Ranger", "huhugrub:8", "Huhu grubs are tougher than they look.", "Okay, maybe not that tough."),
        T("g2a", "Liam", "Geologist", "weka:13:1", "Scoria everywhere!", "Rocked."),
        T("g2b", "Ana", "Geologist", "karearea:14", "Fast as a falcon!", "Too slow this time."),
        T("g3a", "Tia", "Spa guide", "koura:18:1", "Mind the hot pools.", "Steamed."),
        T("g3b", "Wiremu", "Spa guide", "pukeko:18:1,koura:18:1", "Smell that sulphur!", "Phew."),
        T("g4a", "Kyle", "Climber", "piwauwau:22,pupurangi:23", "Up we go!", "Down I go."),
        T("g4b", "Sophie", "Climber", "wetapunga:24", "Big wētā, big heart.", "Fair enough."),
        T("g5a", "Hamish", "Windsurfer", "whio:27", "Feel the breeze!", "Becalmed."),
        T("g5b", "Losa", "Windsurfer", "toroa:28,whio:28", "Wind's picking up!", "Gone with the wind."),
        T("g6a", "Ben", "Diver", "kekeno:32", "Deep breath!", "Glug."),
        T("g6b", "Nina", "Diver", "kotuku:33,tupoupou:33", "Splash!", "Soaked."),
        T("g7a", "Fergus", "Mountaineer", "piwauwau:37,kea:37", "Cold enough for you?", "Brr."),
        T("g7b", "Isla", "Mountaineer", "kekeno:38", "Snow's coming.", "Thawed."),
        T("g8a", "Ari", "Stargazer", "ruru:42,pekapeka:42", "Lights off!", "Lights out for me."),
        T("g8b", "Moana", "Stargazer", "korora:43,kiwi:43", "Can you hear them?", "I heard you loud and clear."),
        // Route trainers
        T("r1a", "Kate", "Tramper", "piwakawaka:6,weka:6", "Good boots, good battles!", "Better tie my laces."),
        T("r1b", "Tom", "Birdwatcher", "kereru:7,tuifledge:7", "Shh, listen to that song. Now, battle!", "What a performance."),
        T("r2a", "Mike", "Angler", "tuna:12,koura:13", "Nothing's biting, so let's battle!", "Ah, the one that got away."),
        T("r2b", "Jess", "Farmer", "pukeko:13,weka:13", "Pūkeko got into the paddock again!", "Back to the milking."),
        T("r2c", "Leah", "Kayaker", "whio:14", "White water, here we come!", "Capsized."),
        T("r3a", "Ben", "Hiker", "kaka:17,hihi:17", "Lovely day for it.", "Lovely battle too."),
        T("r3b", "Lily", "Mud pool fan", "pukeko:18:1,koura:18:1", "Blub blub blub!", "Splat."),
        T("r3c", "Rob", "Mountain biker", "kereru:19,keajuv:19", "Downhill all the way!", "Puncture."),
        T("r4a", "Hannah", "Skier", "piwauwau:24,keajuv:24", "Fresh powder!", "Wipe out."),
        T("r4b", "Jake", "Surfer", "titi:24,kotare:24", "Choice waves today, bro.", "Dumped."),
        T("r4c", "Grace", "Birdwatcher", "kotare:25,korora:25", "Did you hear the kororā last night?", "Lovely."),
        T("r5a", "Emma", "Tramper", "kea:32,wetapunga:32", "The pass is just ahead!", "Need a breather."),
        T("r5b", "Sione", "Fisher", "toroa:33,kekeno:33", "Big swell today.", "Reeled in."),
        T("r5c", "Ruby", "Climber", "piwauwau:33,kea:34", "On belay!", "Off belay."),
        T("r6a", "Harriet", "Guide", "kokako:38,kereru:38", "Stay on the track, please!", "Good on you."),
        T("r6b", "Arjun", "Photographer", "karearea:39,kotuku:39", "Smile!", "Blurry."),
        T("r7a", "Kiri", "Ranger", "roroa:44,kaka:44", "Kiwi outnumber people here.", "Kia kaha."),
        T("r7b", "Finn", "Kayaker", "titi:45,korora:45", "Paddle hard!", "Washed up."),
        T("r7c", "Olivia", "Botanist", "hihi:45,kokako:46", "Look at these orchids!", "Wilted."),
    ]
    public static let byId: [String: Trainer] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// The rival's partner at a level: the starter the player did not take, evolved as it would be.
    public static func rivalSpecies(playerStarter: String, level: Int) -> String {
        // The original three lines are kept exactly as in 1.0 and 1.1.
        let line: [String]
        switch playerStarter {
        case "kiwipi": line = ["tuataraegg", "tuatara", "eldertuatara"]
        case "tuataraegg": line = ["hoihochick", "hoiho", "tawaki"]
        case "hoihochick": line = ["kiwipi", "kiwi", "roroa"]
        default:
            // 1.2.0 starters: the rival takes the partner named in data/extras_1_2.json, evolved along its own line.
            var chain = [ExtrasData.starterRival[playerStarter] ?? "kiwipi"]
            while chain.count < 3, let next = Dex.get(chain.last!).evo.first.map({ Dex.evoTarget($0) }), next != chain.last! { chain.append(next) }
            while chain.count < 3 { chain.append(chain.last!) }
            line = chain
        }
        return level >= 34 ? line[2] : level >= 16 ? line[1] : line[0]
    }

    public static func team(_ t: Trainer, playerStarter: String, rng: inout RNG) -> [Creature] {
        t.team.map { s in
            let key = s.0 == "RIVAL" ? rivalSpecies(playerStarter: playerStarter, level: s.1) : s.0
            let c = Creature(species: key, level: s.1, rng: &rng, form: s.2)
            c.happy = 80; c.hunger = 90; c.thirst = 90; c.clean = 90; c.energy = 90
            return c
        }
    }
}
