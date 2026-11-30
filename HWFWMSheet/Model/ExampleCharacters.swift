import Foundation

/// Built-in example characters. Seeded on first launch and re-addable from the character list.
enum ExampleCharacters {
    static var all: [PlayerCharacter] { [timELess()] }

    /// Tim E. Less, "The Man Outside Time" (Diamond rank, homebrew / DM review).
    static func timELess() -> PlayerCharacter {
        var c = PlayerCharacter()
        c.name = "Tim E. Less"
        c.rank = "Diamond"
        c.notes = """
        The Man Outside Time • Human • Diamond rank • Chaotic Good

        Origin: When Gun, Time and Split awakened Paradox, Tim's existence fractured across countless realities. \
        He can glimpse the experiences of alternate selves and travel between worlds, but lost the connection to \
        his original universe. Now a Diamond-rank wanderer seeking a place to call home.

        Personality: composed, curious, observant, reserved, adaptable; compassionate but distant, with dry humor. \
        Fears becoming detached from humanity; haunted by the choices of alternate selves.

        Appearance: male human, apparent age 35–40, 185 cm, lean. Dark brown hair with silver streaks, short beard, \
        steel-grey right eye and muted-violet left eye. Long charcoal coat. His reflection sometimes moves on its own.

        Equipment: Tick & Tock (twin soulbound revolvers), The Long Second (precision rifle), Split Second \
        (magical shotgun), End of Time (heavy magical cannon), The Endless Journey (traveler's coat), \
        The Broken Hour (cracked silver pocket watch, sentimental).

        Human traits (proposed, DM approval): Human Adaptability, Limitless Potential, Multiversal Awareness, \
        Reality Walker.

        Shared combat rules (all numbers subject to DM approval):
        • Campaign constraints: one shared action across manifestations; no unrestricted bonus turns. Up to two \
        failures per applicable attack resolution, one failure per healing activation, death at five failures unless \
        prevented before resolution, and no resurrection. Opposing rolls apply to contested effects.
        • Dice: essence dice are Gun d12, Time d10, Split d8, Paradox d20. Adding the attribute modifiers \
        (+3/+2/+3/+3) to essence dice is pending DM confirmation. Human racial bonuses are not applied.
        • Shared limits (proposed): four bodies, six autonomous weapons globally, one temporal anchor, eight \
        projectile fragments per attack projectile, one major spatial contradiction at a time. All bodies share \
        essence, actions, failures and use limits. Sustained abilities consume essence; costs, duration and range \
        not yet set.
        • Reactions and stacking (proposed): use the highest applicable bonus rather than stacking ability bonuses \
        on a single roll. Alternate Outcome: two uses per encounter, one reroll per event. Discarded Self: once per \
        encounter. DM decides reaction allowance and whether reactions interact or consume the turn's action.
        • Signature combinations (normal action economy, no extra abilities): Quantum Barrage (Schrödinger's \
        Bullet + Split Projectile + Autonomous Arsenal); Absolute Dominion (Temporal Dominion + Paradox Domain); \
        Temporal Retreat (Personal Acceleration + Temporal Anchor + Temporal Rewind); Guardian of Fragments \
        (Separate Self + Shared Burden + Divide the Wound).
        • Narrative powers: reality travel and alternate-self memories come from Tim's origin and proposed racial \
        traits. They are narrative tools, not free combat actions or unrestricted access to knowledge, equipment \
        or alternate timelines.
        """

        c.stats = [
            .str: Stat(die: .d8, score: 13),
            .dex: Stat(die: .d12, score: 17), // Gun
            .con: Stat(die: .d8, score: 17),  // Split
            .int: Stat(die: .d20, score: 17), // Paradox
            .wis: Stat(die: .d10, score: 15), // Time
            .cha: Stat(die: .d8, score: 15),
        ]

        c.essences = [
            Essence(name: "Gun (Power)", linkedAttribute: .dex, abilities: [
                ability("Soulbound Arsenal", "ACTIVE / CONJURATION",
                        "Manifest, dismiss, recall and transform soulbound magical firearms. Generate ammunition from essence energy; weapon forms provide situational advantages. All manifestations benefit from the other Gun abilities.",
                        "Use the normal action rules for manifestation and changes of form. Pistols, rifles, shotguns and heavy cannons do not provide extra actions or unrestricted damage."),
                ability("Unyielding Arsenal", "PASSIVE / WEAPON ENHANCEMENT",
                        "Your manifestations resist physical and magical destruction, disarmament, suppression and external manipulation. Damaged weapons can be restored using essence energy.",
                        "Not immunity: sufficiently powerful conceptual effects can contest the resistance. Ordinary destruction cannot permanently remove the arsenal."),
                ability("Autonomous Arsenal", "SUSTAINED / WEAPON MANIPULATION",
                        "Control floating soulbound weapons independently of your body. Reposition and aim them remotely, attack from different points and maintain defensive formations.",
                        "Proposed maximum six weapons across all bodies. A coordinated volley is one offensive action; no independent turns or damage multiplication."),
                ability("Perfect Marksmanship", "PASSIVE / OFFENSIVE ENHANCEMENT",
                        "Supernatural precision, trajectory awareness, moving-target tracking and coordination of autonomous weapons, including unusual firing positions.",
                        "Proposed +2 to Gun offensive rolls. Does not reveal hidden targets, guarantee hits or predict future events."),
                ability("Cataclysm Round", "ACTIVE / AREA DAMAGE",
                        "Release a devastating explosion of magical destructive energy from a manifested firearm. Can damage barriers and constructs; adjust the blast area and use autonomous weapons as the point of origin.",
                        "One action; Power/DEX contest. Up to two failures per applicable target resolution, subject to DM approval of area-damage rules. Each affected target can contest."),
            ]),
            Essence(name: "Time (Speed)", linkedAttribute: .wis, abilities: [
                ability("Temporal Anchor", "ACTIVE / REACTIVE RELOCATION",
                        "Record your current position in your personal timeline; later return to that position without traversing the intervening space. Retain memories, equipment and current physical condition.",
                        "One active anchor shared by all bodies; setting it costs one action and returning consumes it. Speed/WIS contest against interference. No healing or resource restoration; range and return timing TBD."),
                ability("Temporal Dominion", "SUSTAINED / DOMAIN",
                        "Establish a field of selective temporal influence: accelerate allies, slow enemies, affect objects and magical projectiles, exempt chosen entities and contest hostile time effects.",
                        "Proposed +2 to relevant allied Speed rolls and -2 to affected enemy Speed rolls after a successful contest. Ongoing essence cost; no extra actions or automatic freezing."),
                ability("Temporal Rewind", "REACTIVE / RESTORATION",
                        "Reverse recent physical changes to your own body while retaining memories. Can undo a recent injury, restore damaged tissue or contest a recent affliction or incapacitating effect.",
                        "Restore at most one failure OR address one affliction unless approved otherwise. No resurrection, energy restoration, cooldown reset or battlefield-wide rewind.",
                        heals: true),
                ability("Temporal Perception", "PASSIVE / PERCEPTION",
                        "Accelerate conscious processing to perceive fast events and magical projectiles, analyze threats, detect temporal disturbances and coordinate weapons or multiple bodies.",
                        "Proposed +2 to initiative and perception-related Speed rolls. Does not confer precognition or make the body automatically fast enough to evade an attack."),
                ability("Personal Acceleration", "SUSTAINED / SELF-ENHANCEMENT",
                        "Accelerate personal time to increase movement, reaction speed, weapon handling and physical task execution. Complements the accelerated mind of Temporal Perception.",
                        "Proposed double movement and +2 to relevant movement and physical-reaction Speed rolls; ongoing essence cost. No extra actions, turns or automatic evasion."),
            ]),
            Essence(name: "Split (Recovery)", linkedAttribute: .con, abilities: [
                ability("Separate Self", "ACTIVE / SUSTAINED DUPLICATION",
                        "Divide into physically real, identical bodies with no privileged original. Each can move, communicate, investigate, manifest weapons and access all 20 abilities. Memories and sensory information are shared; bodies can recombine.",
                        "Proposed four bodies total; one shared action per turn, essence pool, failure track and global weapon/anchor limits. One action to activate. Creating or dismissing bodies never heals or resets resources."),
                ability("Divide the Wound", "ACTIVE / HEALING",
                        "Separate physical injuries from yourself or another living target. Restore healthy tissue and potentially address older wounds or damaged organs; can be delivered through any body.",
                        "One action, Recovery/CON roll as appropriate; restore at most one failure. Persistent conceptual injuries may resist. No resurrection.",
                        heals: true),
                ability("Shared Burden", "REACTIVE / DAMAGE REDISTRIBUTION",
                        "Redistribute incoming damage between willing entities, take part of an ally's injury, or spread localized harm among your own bodies.",
                        "Proposed Recovery/CON contest to transfer one of two incoming failures to yourself. Total failures are conserved. Moving injury between your bodies cannot reduce their shared failure count."),
                ability("Split Projectile", "OFFENSIVE ENHANCEMENT / DIVISION",
                        "Divide a manifested magical projectile into independently directed fragments that preserve a share of its properties. Compatible with ordinary shots and Cataclysm Round.",
                        "Proposed up to eight fragments as part of one attack. Use Gun for ordinary attacks or Spirit for conceptual shots; Recovery if division is contested. Fragments share power, not full-strength extra attacks."),
                ability("Discarded Self", "REACTIVE / EMERGENCY SURVIVAL",
                        "Before a fatal fifth failure resolves, attempt to separate the dying portion of your existence from the viable portion. An existing body can become the surviving manifestation; use without a duplicate is subject to approval.",
                        "Proposed once per encounter, Recovery/CON opposing roll. Success prevents the fatal failure and leaves four failures; failure has normal fatal consequences. Cannot activate after death or restore prior failures."),
            ]),
        ]

        c.confluence = Essence(name: "Paradox (Spirit)", linkedAttribute: .int, abilities: [
            ability("Alternate Outcome", "REACTIVE / PROBABILITY",
                    "Access an alternate viable possibility when an eligible roll fails, attempting to replace the unfavorable result before its consequences are final. May potentially assist an ally if approved.",
                    "Proposed reroll with the original attribute die; new result replaces old. Two activations per encounter, one attempt per event. No impossible outcomes, guaranteed success or reversal of death."),
            ability("Schrödinger's Bullet", "ACTIVE / CONCEPTUAL OFFENSE",
                    "A supernatural projectile exists in multiple unresolved states and trajectories until its interaction resolves. It can contest physical, magical, spiritual and intangible defenses and combine with the arsenal or Split Projectile.",
                    "One action; Spirit/INT opposing roll; single target by default, up to two failures. Multiple trajectories are one attack, not guaranteed penetration or separate full damage rolls."),
            ability("Paradox Domain", "SUSTAINED / CONCEPTUAL DOMAIN",
                    "Establish a region where incompatible states can coexist, challenging space, probability, causality, identity and existence. Supports your selected conceptual abilities and can coexist with Temporal Dominion.",
                    "One action to establish; ongoing essence cost. Proposed +2 to relevant Paradox conceptual rolls. Hostile changes require appropriate activations and contests. Does not grant unselected abilities or unrestricted reality editing."),
            ability("Anchor of Existence", "PASSIVE / CONCEPTUAL DEFENSE",
                    "Stabilize your identity across realities and bodies. Resist soul destruction, erasure, possession, forced timeline changes, spiritual suppression, identity manipulation and severance of your shared existence.",
                    "Proposed +2 to Spirit defensive rolls against conceptual or existential effects. Not immunity, immortality or an exception to the shared five-failure threshold."),
            ability("Impossible Geometry", "ACTIVE / SPATIAL MANIPULATION",
                    "Temporarily impose a spatial contradiction: fold distances, create a passage, challenge barriers, redirect magical effects or connect remote positions. A location can be both inside and outside a boundary.",
                    "One action, Spirit/INT contest for unwilling targets or protected locations. One major contradiction maintained at a time. Range/duration TBD; no automatic bypass, permanent imprisonment or unrestricted interdimensional travel."),
        ])

        return c
    }

    private static func ability(_ name: String, _ type: String, _ description: String,
                                _ rules: String, heals: Bool = false) -> Ability {
        Ability(name: name,
                details: "\(type)\n\n\(description)\n\nProposed rules: \(rules)",
                isHeal: heals)
    }
}
