local _, ns = ...

ns.ACTIVITY_ORDER = { "attack", "healSelf", "healOther", "buff", "resurrect" }

ns.ACTIVITY_LABELS = {
    attack    = "Attack",
    healSelf  = "Heal Self",
    healOther = "Heal Other",
    buff      = "Buff",
    resurrect = "Resurrect",
}

ns.DEFAULTS = {
    enabled  = true,
    cooldown = 5,
    activities = {
        attack = {
            enabled = true,
            chance = 25,
            phrases = {
                "Have at thee, %t!",
                "You picked the wrong day, %t.",
                "Time to die, %t!",
                "I've seen tougher prey in the Tirisfal woods.",
                "Stand and fight, %t!",
            },
        },
        healSelf = {
            enabled = true,
            chance = 30,
            phrases = {
                "Just a flesh wound.",
                "Patching up.",
                "Light, mend me!",
                "Walk it off...",
                "That's gonna leave a mark.",
            },
        },
        healOther = {
            enabled = true,
            chance = 30,
            phrases = {
                "Hold the line, %t!",
                "I've got you, %t.",
                "Stay with me, %t!",
                "Mending you up, %t.",
                "Don't you dare die on me, %t!",
            },
        },
        buff = {
            enabled = true,
            chance = 20,
            phrases = {
                "Stay strong, %t.",
                "May the Light watch over you, %t.",
                "A little something for the road, %t.",
                "Carry this with you, %t.",
                "For the journey ahead, %t.",
            },
        },
        resurrect = {
            enabled = true,
            chance = 60,
            phrases = {
                "Rise, %t!",
                "Back to the fight, %t.",
                "Not today, %t. Get up.",
                "The fight isn't over yet, %t.",
                "Return to us, %t.",
            },
        },
    },
}
