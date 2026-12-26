// SPDX-License-Identifier: GPL-2.0-or-later
// Cyber-attack scene, handled with care: Charlie is capable, recovery
// is always possible, no permanent loss of money, saves, voices or
// files, no game over, attackers never glamorised, no real hacking
// instructions. Default Rare; Charlie can turn it Off, or start a
// drill himself whenever he chooses so he controls when he faces it.
import Foundation

public enum CyberAttack {
    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "cyber_garbled_tts", desc: "Garbled TTS during cyber attack scene. Generated unless you supply cyber_garbled_tts.wav", loops: false, ext: "wav"),
        SoundRow(key: "cyber_warning", desc: "Fake warning message buzz. Generated unless you supply cyber_warning.wav", loops: false, ext: "wav"),
        SoundRow(key: "cyber_restore", desc: "Devices restoring from backup. Generated unless you supply cyber_restore.wav", loops: false, ext: "wav"),
        SoundRow(key: "cyber_all_clear", desc: "All clear, devices back to normal. Generated unless you supply cyber_all_clear.wav", loops: false, ext: "wav"),
    ]

    public static func shouldTrigger(setting: String, rng: inout RNG, drill: Bool) -> Bool {
        if drill { return true }
        switch setting {
        case "off": return false
        case "normal": return rng.chance(0.02)
        default: return rng.chance(0.003) // rare
        }
    }

    public static func opening(intensity: String) -> String {
        var text = "Something strange is happening with your devices. Your phone screen locks itself, the laptop voice garbles mid-sentence, the tablet shows a fake warning message, your watch buzzes over and over, and the network drops. In town, bank and shop systems are down too. This is a cyber attack scene, and you are not helpless: you know what to do, step by step."
        if intensity == "ultra" {
            text += " Ultra detail: hot phone in your palm, buzzing against the table, garbled voices overlapping, your heart thumping, then your breathing slowing as you remember your plan."
        } else if intensity == "extreme" {
            text += " The phone is hot against your palm and buzzes hard enough to walk across the table, garbled voices overlap in your ears, your watch taps your wrist again and again, your heart thumps in your throat, sweat prickles your forehead, then you breathe out slowly, set each device down in a row, and remember your plan step by step."
        }
        return text
    }

    public static let choices: [(String, String)] = [
        ("Disconnect Wi-Fi and mobile data", "You disconnect Wi-Fi and mobile data. The strange behaviour stops spreading. Calm, capable, exactly right."),
        ("Restart phone, laptop, tablet and watch", "You restart each device one by one: phone, laptop, tablet, watch. Each one chimes back to life, voices clear again."),
        ("Restore from your backups", "You restore from your backups. Voices, files, saves and settings all come back. Nothing precious is lost, because you backed up like a champion."),
        ("Call One NZ for help", "One NZ answers kindly, confirms the network attack is being fixed, and walks you through reconnecting safely."),
        ("Call Michael and family", "Michael, Aunty Treena and Uncle Basil rally round with cups of tea, chargers, and calm company. Cheryl and the kids check the neighbours are okay too."),
        ("Use your offline sanity list", "No internet, no problem: offline audiogames, audiobooks, Bible material and music from your offline sanity list keep you happy while systems recover."),
        ("Check on the neighbours", "You check on the neighbours. Everyone is okay, sharing torches, tea and encouragement. The street looks after each other."),
        ("Pray and read a comforting scripture", "You pray, and read a comforting scripture reference about not being afraid and being helped. Peace settles over the house."),
    ]

    public static let recoveryText = "All clear. Phone, laptop, tablet and watch are back to normal, voices clear, network restored, bank and shop systems in town working again. No money lost, no saves lost, no voices or files lost. You handled it, Charlie, with family and congregation rallying round. Recovery was always possible, and you proved it."
}

extension GameApp {
    public func cyberAttackDrill() {
        guard CyberAttack.shouldTrigger(setting: set.cyber_attack_events, rng: &rng, drill: true) else { return }
        cyberAttackScene(step: 0)
    }

    public func maybeCyberAttack() {
        guard CyberAttack.shouldTrigger(setting: set.cyber_attack_events, rng: &rng, drill: false) else { return }
        cyberAttackScene(step: 0)
    }

    func cyberAttackScene(step: Int) {
        silenceSonar()
        if step == 0 {
            sfx("cyber_warning"); haptic("ipad_wrong")
            say(CyberAttack.opening(intensity: set.description_intensity), true)
        }
        if step >= CyberAttack.choices.count {
            sfx("cyber_all_clear"); haptic("encourage")
            d.needs.add("mood", 12)
            say(extremeBeat(CyberAttack.recoveryText), true)
            save()
            openPhoneApp()
            return
        }
        let remaining = Array(CyberAttack.choices[step...])
        var items = remaining.enumerated().map { offset, choice in
            MenuItem(choice.0, { [unowned self] in
                self.sfx(offset == 2 ? "cyber_restore" : "cyber_garbled_tts")
                self.haptic("pat")
                self.say(self.extremeBeat(choice.1), true)
                self.d.needs.add("mood", 2)
                self.cyberAttackScene(step: step + 1)
            })
        }
        items.append(MenuItem("Pause the scene and come back later", { [unowned self] in
            self.say(self.extremeBeat("Scene paused. Your devices wait patiently, and you can restart the drill whenever you choose. You are in control."), true)
            self.openPhoneApp()
        }))
        let m = menu("Cyber attack scene, step \(step + 1) of \(CyberAttack.choices.count)", items,
                     intro: "Choose your next capable step. Every choice helps, recovery is always possible, and nothing precious can be permanently lost. Sonar and beacons are paused during the scene.")
        push(m)
    }
}
