// SPDX-License-Identifier: GPL-2.0-or-later
// 1.4.16 massive update menus: 54,000 NZ Joyomon, pets, voice chat with
// your character, and four villain factions. Same update as Windows 1.0.1.
import Foundation

public enum MassiveUpdateSounds {
    public static let catalogueRows: [SoundRow] = [
        SoundRow(key: "mus_kindness", desc: "Kindness and healing music, warm and gentle. Generated unless you supply mus_kindness.wav", loops: true, ext: "wav"),
        SoundRow(key: "svc_pet_adopt", desc: "Adopting a pet, happy welcome chime. Generated unless you supply svc_pet_adopt.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_voice_chat", desc: "Voice chat listening chime. Generated unless you supply svc_voice_chat.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_villain_warn", desc: "Villain warning sting, pet alert. Generated unless you supply svc_villain_warn.wav", loops: false, ext: "wav"),
        SoundRow(key: "svc_villain_win", desc: "Villain defeated, joyful resolution. Generated unless you supply svc_villain_win.wav", loops: false, ext: "wav"),
    ]
}

extension GameApp {
    // MARK: NZ catalogue

    public func openNZCatalogue() {
        let seenNZ = d.seen.filter { $0.hasPrefix("nz") }.count
        let caughtNZ = d.caught.filter { $0.hasPrefix("nz") }.count
        push(menu("NZ Joyomon catalogue, 54,000 types", [
            MenuItem("About the 54,000", { [unowned self] in
                self.push(Reader(self, "54,000 NZ Joyomon", [
                    NZCatalogue.sourceNote,
                    "18,000 families, three evolution stages each. Types: " + NZCatalogue.types.joined(separator: ", ") + ".",
                    "Habitats: " + NZCatalogue.habitats.joined(separator: ", ") + ".",
                    "You have seen \(seenNZ) and caught \(caughtNZ) catalogue Joyomon. Your original \(Dex.all.count) Joyomon are unchanged.",
                ]))
            }),
            MenuItem("Search the catalogue", { [unowned self] in self.searchNZCatalogue() }),
            MenuItem("Browse by habitat", { [unowned self] in
                self.push(self.menu("Habitats", NZCatalogue.habitats.map { h in
                    MenuItem(h.capitalized, { [unowned self] in
                        let found = NZCatalogue.speciesForHabitat(h, seed: self.rng.next(), count: 12)
                        self.nzResults(found, title: "\(h.capitalized) Joyomon")
                    })
                }, intro: "Choose a habitat."))
            }),
            MenuItem("Random catalogue Joyomon", { [unowned self] in
                if let s = NZCatalogue.random(seed: self.rng.next()) { self.nzDetail(s) }
            }),
            MenuItem("Encounter a wild catalogue Joyomon here", { [unowned self] in self.nzEncounter() }),
        ], intro: "As many Joyomon types as New Zealand has known species. Search by name, creature, habitat, type or rarity. Macrons optional."))
    }

    func searchNZCatalogue() {
        requestText(title: "Search 54,000 Joyomon", message: "Type a name or word, like kiwi, tui, cave, legendary. Macrons optional.", initial: "") { [unowned self] text in
            guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else {
                self.say("Search cancelled.", true); return
            }
            let found = NZCatalogue.search(query: text, limit: 30)
            if found.isEmpty {
                self.say("No catalogue Joyomon matched \(text). Try kiwi, weta, coast, or legendary.", true)
            } else {
                self.nzResults(found, title: "Results for \(text)")
            }
        }
    }

    func nzResults(_ found: [NZSpecies], title: String) {
        push(menu(title, found.map { s in
            MenuItem("\(s.name), number \(s.id + 1), \(s.rarity), \(s.habitat)", { [unowned self] in self.nzDetail(s) },
                     info: { s.description })
        }, intro: "\(found.count) Joyomon, nearest matches first. Enter hears the full entry."))
    }

    func nzDetail(_ s: NZSpecies) {
        let evo = s.evolvesTo.flatMap { NZCatalogue.species(at: $0) }
        var lines = [
            "\(s.name). Catalogue number \(s.id + 1) of 54,000. Family \(s.family + 1), stage \(s.stage + 1) of 3.",
            "Types: \(s.types.joined(separator: " and ")). Habitat: \(s.habitat). Rarity: \(s.rarity). Inspired by \(s.origin).",
            s.description,
            "Health \(s.baseStats[0]), attack \(s.baseStats[1]), defence \(s.baseStats[2]), song power \(s.baseStats[3]), spirit \(s.baseStats[4]), speed \(s.baseStats[5]).",
        ]
        if let evo, let lv = s.evolutionLevel { lines.append("Evolves into \(evo.name) at level \(lv).") }
        else { lines.append("Fully evolved elder form.") }
        lines.append(d.caught.contains(s.key) ? "You have caught this Joyomon." : d.seen.contains(s.key) ? "You have seen this Joyomon." : "Not yet seen in the wild.")
        push(menu(s.name, [
            MenuItem("Hear the full entry", { [unowned self] in self.push(Reader(self, s.name, lines)) }),
            MenuItem("Encounter this Joyomon in the wild", { [unowned self] in self.nzEncounter(species: s) }),
        ], intro: lines[0] + " " + lines[1]))
    }

    public func nzEncounter(species: NZSpecies? = nil) {
        guard !d.team.isEmpty, d.team.contains(where: { !$0.fainted }) else {
            say("Your team needs a healthy Joyomon before a wild encounter.", true); return
        }
        let s = species ?? NZCatalogue.random(seed: rng.next())!
        let lead = d.team.first { !$0.fainted }?.level ?? 5
        let level = max(2, min(100, lead + rng.int(-2, 3) + s.stage * 4))
        let c = Creature(species: s.key, level: level, rng: &rng)
        c.metAt = currentMap.name
        d.seen.insert(s.key)
        say("A wild \(s.name) appears in \(currentMap.name)! \(s.rarity.capitalized), \(s.habitat), inspired by \(s.origin).", true)
        wildBattle(c, music: "mus_battle_wild") { [unowned self] _ in
            if self.d.team.contains(where: { $0.species == s.key }) || self.d.box.contains(where: { $0.species == s.key }) {
                self.d.caught.insert(s.key); self.save()
            }
        }
    }

    // MARK: pets

    public func openPets() {
        let m = MenuScreen(self, "Pets", [], intro: Pets.summary(d.pets) + " " + Pets.followText(d.pets))
        m.builder = { [unowned self] in
            var items = self.d.pets.enumerated().map { (i, pet) in
                MenuItem("\(pet.label), \(pet.moodWord)", { [unowned self] in self.petMenu(index: i) }, info: { pet.summary })
            }
            items.append(MenuItem("Pet Shelter, adopt a pet", { [unowned self] in self.openPetShelter() }))
            items.append(MenuItem("Hear my pets", { [unowned self] in
                self.say(Pets.summary(self.d.pets) + " " + Pets.followText(self.d.pets), true)
                if let lead = Pets.leadPet(self.d.pets) { self.sfx(lead.species.soundKey) }
            }))
            return items
        }
        push(m)
    }

    func openPetShelter() {
        push(menu("Pet Shelter", PetShelter.catalogue.map { entry in
            MenuItem(entry.label, { [unowned self] in self.adoptPet(entry) }, info: { entry.detail })
        }, intro: PetShelter.greeting + " You have \(d.pets.count) of \(PetShelter.maxPets) pets. Money \(d.moneyText)."))
    }

    func adoptPet(_ entry: ShelterPet) {
        guard PetShelter.canAdopt(currentCount: d.pets.count) else { say(PetShelter.fullText, true); return }
        guard d.totalMoneyCents >= entry.priceCents else {
            say("\(entry.suggestedName) the \(entry.species.displayName) costs \(entry.priceText). You have \(d.moneyText). No pet is turned away forever; come back when you can.", true); return
        }
        requestText(title: "Name your \(entry.species.displayName)", message: "Type a name, or leave empty for \(entry.suggestedName).", initial: entry.suggestedName) { [unowned self] text in
            let name = (text ?? "").trimmingCharacters(in: .whitespaces)
            guard self.d.spendCents(entry.priceCents) else { self.say("Not enough money.", true); return }
            let pet = entry.adopt(id: "pet\(self.rng.next())", name: name, adoptedDay: self.d.day)
            self.d.pets.append(pet)
            self.sfx("svc_pet_adopt"); self.sfx(pet.species.soundKey); self.haptic("kindness_added")
            self.say(PetShelter.adoptionText(pet) + " " + pet.followText, true)
            self.save(); self.pop()
        }
    }

    func petMenu(index: Int) {
        guard d.pets.indices.contains(index) else { return }
        let pet = d.pets[index]
        var items = [MenuItem("Summary", { [unowned self] in self.say(self.d.pets[index].summary + " " + self.d.pets[index].followText, true) })]
        for action in PetCareAction.allCases {
            items.append(MenuItem(action.menuLabel(for: pet), { [unowned self] in self.petCare(index: index, action: action) }))
        }
        items.append(MenuItem("Rename \(pet.name)", { [unowned self] in
            self.requestText(title: "Rename pet", message: "Type a new name.", initial: self.d.pets[index].name) { [unowned self] text in
                let name = (text ?? "").trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { self.d.pets[index].name = name; self.save() }
                self.say("Your pet is called \(self.d.pets[index].name).", true)
            }
        }))
        push(menu(pet.label, items, intro: pet.summary))
    }

    func petCare(index: Int, action: PetCareAction) {
        guard d.pets.indices.contains(index) else { return }
        let pet = d.pets[index]
        let plan = DailyLife.Plan(kind: "care_pet_\(action.rawValue)", title: "\(action.displayName) \(pet.name)",
                                  minutes: action.minutes(for: pet),
                                  stages: [DailyLife.Stage(fraction: 0, title: action.displayName,
                                                           narration: action.narration(for: pet),
                                                           sound: action.soundKey, haptic: "care", pan: 0)],
                                  repeatSound: action.soundKey, repeatHaptic: "care")
        startDailyLife(plan) { [unowned self] in
            guard self.d.pets.indices.contains(index) else { return }
            let result = self.d.pets[index].care(action)
            self.passTime(result.minutes)
            self.sfx(result.soundKey); self.sfx(self.d.pets[index].species.soundKey)
            self.say(result.narration + " " + result.summary, true)
            self.save()
        }
    }

    // MARK: voice chat

    func voiceChatContext() -> VoiceChatContext {
        VoiceChatContext(characterName: d.name, location: currentMap.name,
                         partyNames: d.team.map { "\($0.name) level \($0.level)" },
                         petNames: d.pets.map { $0.label },
                         protectedCount: d.protectedPeople.count,
                         villainSummary: Villains.summaries(d.villainStates).joined(separator: " "),
                         kindness: "\(d.protectedPeople.count) people protected")
    }

    public func openVoiceChat() {
        let ctx = voiceChatContext()
        var items = [
            MenuItem("Push to talk to \(d.name)", { [unowned self] in self.voiceChatSpeak() }),
            MenuItem("Type to \(d.name)", { [unowned self] in self.voiceChatType() }),
        ]
        for prompt in VoiceChat.suggestedPrompts(context: ctx).prefix(6) {
            items.append(MenuItem("Ask: \(prompt)", { [unowned self] in self.voiceChatAnswer(prompt) }))
        }
        items.append(MenuItem("Read our conversation", { [unowned self] in
            if self.d.voiceChatTranscript.isEmpty { self.say("No conversation yet. Push to talk, type, or choose a question.", true) }
            else { self.push(Reader(self, "Voice chat conversation", self.d.voiceChatTranscript.map { "\($0.speaker == .player ? "You" : self.d.name): \($0.text)" })) }
        }))
        push(menu("Voice chat with \(d.name)", items,
                  intro: VoiceChat.greeting(context: ctx) + " " + VoiceChat.onDeviceNote))
    }

    func voiceChatSpeak() {
        sfx("svc_voice_chat")
        say("Listening. Speak now, then pause. \(VoiceChat.onDeviceNote)", true)
        hostPromptDepth += 1
        silenceNavigationAudio()
        let done: (String?) -> Void = { [weak self] text in
            guard let self else { return }
            self.hostPromptDepth = max(0, self.hostPromptDepth - 1)
            if let text, !text.trimmingCharacters(in: .whitespaces).isEmpty {
                self.voiceChatAnswer(text)
            } else {
                self.say(VoiceChat.speechRecognitionUnavailableMessage + " Type instead, or choose a question.", true)
            }
        }
        if host?.requestVoiceChat(done: done) != true {
            hostPromptDepth = max(0, hostPromptDepth - 1)
            say(VoiceChat.speechRecognitionUnavailableMessage + " Type instead, or choose a question.", true)
        }
    }

    func voiceChatType() {
        requestText(title: "Talk to \(d.name)", message: "Type anything. Encouragement, pets, villains, Optislim, music, where we are.", initial: "") { [unowned self] text in
            guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else { self.say("Voice chat cancelled.", true); return }
            self.voiceChatAnswer(text)
        }
    }

    func voiceChatAnswer(_ input: String) {
        let ctx = voiceChatContext()
        let entries = VoiceChat.exchange(for: input, context: ctx,
                                         idPrefix: "chat\(d.voiceChatTranscript.count)", timeText: d.timeText)
        d.voiceChatTranscript.append(contentsOf: entries)
        if d.voiceChatTranscript.count > 200 { d.voiceChatTranscript.removeFirst(d.voiceChatTranscript.count - 200) }
        save()
        // Character replies use the cast player voice group.
        sayDialogue(caption: "\(d.name): \(entries[1].text)", spoken: entries[1].text, speaker: d.name)
    }

    // MARK: villains

    func villainStateIndex(_ id: VillainFactionID) -> Int {
        if let i = d.villainStates.firstIndex(where: { $0.faction == id }) { return i }
        d.villainStates = Villains.defaultStates()
        return d.villainStates.firstIndex { $0.faction == id }!
    }

    public func openVillains() {
        push(menu("Villains", Villains.all.map { f in
            MenuItem(label: { [unowned self] in
                let st = self.d.villainStates[self.villainStateIndex(f.id)]
                return "\(f.label). \(st.leaderDefeated ? "Defeated, \(f.badge) earned" : st.progressText)"
            }, { [unowned self] in self.villainMenu(f.id) }, info: { f.lore })
        }, intro: "Four factions. Kindness, protected people and pets are your strongest weapons. Sonar pauses in menus, as always."))
    }

    func villainMenu(_ id: VillainFactionID) {
        let f = Villains.faction(id)
        let st = d.villainStates[villainStateIndex(id)]
        push(menu(f.name, [
            MenuItem("Hear about \(f.name)", { [unowned self] in
                self.push(Reader(self, f.name, [self.d.villainStates[self.villainStateIndex(id)].summary,
                                                "They fight: \(f.ai). Weakness: \(f.weakness).",
                                                "Status: \(f.status.displayName). \(f.status.description)"]))
            }),
            MenuItem("Help people: \(st.currentQuest?.title ?? "celebrate")", { [unowned self] in
                let i = self.villainStateIndex(id)
                _ = self.d.villainStates[i].recordQuestHelp()
                self.sfx("svc_kindness_found"); self.music("mus_kindness")
                self.say(Villains.questHelpText(faction: id, pet: Pets.leadPet(self.d.pets)) + " " + self.d.villainStates[i].progressText, true)
                self.save()
            }),
            MenuItem(label: { [unowned self] in
                let s = self.d.villainStates[self.villainStateIndex(id)]
                return s.leaderIsNext ? "Face \(f.leader), \(f.leaderTitle)" : "Face a \(f.kind) grunt"
            }, { [unowned self] in self.villainBattle(id) }),
            MenuItem("Preview \(f.name) music and sound", { [unowned self] in
                self.say(self.host?.previewSound(f.musicKey) ?? "", true)
                self.after(2) { [weak self] in self?.sfx(f.soundKey) }
            }),
        ], intro: st.summary))
    }

    func villainBattle(_ id: VillainFactionID) {
        guard !d.team.isEmpty, d.team.contains(where: { !$0.fainted }) else {
            say("Your team needs a healthy Joyomon first. The villains can wait; kindness regroups.", true); return
        }
        let i = villainStateIndex(id)
        _ = d.villainStates[i].recordEncounter()
        let opponent = d.villainStates[i].nextOpponent(rng: &rng)
        let f = Villains.faction(id)
        music(f.musicKey); sfx(f.soundKey); sfx("svc_villain_warn")
        if Pets.leadPet(d.pets) != nil { sfx("pet_warn") }
        say(Villains.encounterText(faction: id, opponent: opponent, pet: Pets.leadPet(d.pets)), true)
        let leadLevel = d.team.first { !$0.fainted }?.level ?? 5
        villainTurn(id, opponent: opponent, enemyHP: 40 + (leadLevel + opponent.levelBonus) * 4,
                    statusActive: true, fog: id == .mind ? 3 : 0)
        save()
    }

    func villainTurn(_ id: VillainFactionID, opponent: VillainOpponent, enemyHP: Int, statusActive: Bool, fog: Int) {
        let f = Villains.faction(id)
        if enemyHP <= 0 { villainVictory(id, opponent: opponent); return }
        let items = VillainBattleAction.allCases.map { action in
            MenuItem("\(action.displayName). \(action.menuDetail)", { [unowned self] in
                self.villainAction(id, opponent: opponent, enemyHP: enemyHP,
                                   statusActive: statusActive, fog: fog, action: action)
            })
        }
        push(menu("\(opponent.name), \(f.name)", items,
                  intro: "\(opponent.name) has \(enemyHP) strength left. \(statusActive ? f.status.description : "Status cleared.") \(fog > 0 ? "Mind fog \(fog)." : "") Choose how to answer."))
    }

    func villainAction(_ id: VillainFactionID, opponent: VillainOpponent, enemyHP: Int,
                       statusActive: Bool, fog: Int, action: VillainBattleAction) {
        let f = Villains.faction(id)
        if action == .flee {
            say(extremeBeat(Villains.resist(.flee, faction: id).text), true); pop(); return
        }
        var hp = enemyHP, active = statusActive, fogLeft = fog
        if action == .attack {
            let lead = d.team.first { !$0.fainted }
            let power = 10 + (lead?.level ?? 5)
            hp -= power
            sfx("hit_neutral")
            say(extremeBeat("\(lead?.name ?? "Your Joyomon") attacks for \(power). \(opponent.name) has \(max(0, hp)) strength left."), true)
        } else {
            let outcome = Villains.resist(action, faction: id, protectedCount: d.protectedPeople.count,
                                          altruistsNearby: kindnessDetections().count, pet: Pets.leadPet(d.pets))
            say(extremeBeat(outcome.text), true)
            if !outcome.available { return }
            hp -= outcome.power
            if outcome.clearsStatus { active = false }
            fogLeft = max(0, fogLeft - outcome.fogCleared)
            sfx(action == .kindness ? "svc_kindness_found" : action == .petHelp ? "pet_happy" : "encourage")
        }
        if hp <= 0 { pop(); villainVictory(id, opponent: opponent); return }
        // Faction AI retaliates gently; nobody faints from villain status.
        let retaliation: String
        switch id {
        case .cyber: retaliation = rng.chance(0.3) ? "\(opponent.name)'s glitch crashes their own move. Erratic, as always." : "\(opponent.name) glitches your apps again. Disconnect, restart, backup."
        case .mind: fogLeft += active ? 1 : 0; retaliation = active ? "The Quiet Choir hums. Mind fog \(fogLeft). Encourage, kindness, protected people and pets clear it." : "The Choir hums, but your own song holds."
        case .gorse: retaliation = "A snare twangs nearby. \(Pets.leadPet(d.pets) != nil ? "Your pet warned you; you step around it." : "You free it gently; nobody is hurt.")"
        case .silence: retaliation = "A jar lid twists; a town sound wobbles. Name sounds you love and it returns."
        }
        after(1.2) { [weak self] in
            guard let self else { return }
            self.say(retaliation, true)
            self.pop()
            self.villainTurn(id, opponent: opponent, enemyHP: hp, statusActive: active, fog: fogLeft)
        }
    }

    func villainVictory(_ id: VillainFactionID, opponent: VillainOpponent) {
        let i = villainStateIndex(id)
        let f = Villains.faction(id)
        sfx("svc_villain_win"); music("mus_kindness")
        if opponent.isLeader {
            let event = d.villainStates[i].recordLeaderDefeated()
            if case .leaderDefeated(let badge) = event {
                d.flags.insert("villain_\(id.rawValue)_defeated")
                say("\(f.leader) is defeated. \(f.name) is finished. You earned \(badge). Reward: \(f.reward). Kindness wins.", true)
            } else {
                say("\(opponent.name) is defeated again. \(f.reward).", true)
            }
        } else {
            _ = d.villainStates[i].recordGruntDefeated()
            say("\(opponent.name) is defeated and sent packing. " + d.villainStates[i].progressText, true)
        }
        save()
    }
}
