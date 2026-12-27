#ifndef POKEBW2_CONFIG_BATTLE_H
#define POKEBW2_CONFIG_BATTLE_H

#include "config/general.h"

// Edit the values under EXPANSION, which `configure.py --expansion` defines. Those under #else are the original
// game's, and the matching build needs them.
#ifdef EXPANSION

// GEN_6: critical hits are certain from stage 3. GEN_7: and the chance at stage 0 is 1 in 24 instead of 1 in 16
#define B_CRIT_CHANCE GEN_LATEST
// GEN_6: critical hits deal 1.5 times the damage instead of 2 times
#define B_CRIT_MULTIPLIER GEN_LATEST
// GEN_6: Steel no longer resists Ghost and Dark
#define B_STEEL_RESISTANCES GEN_LATEST
// The moves' power, accuracy, PP, priority, effect chances, targets and flags are those of this generation, from the
// "generations" of res/moves/<move>/data.json
#define B_UPDATED_MOVE_DATA GEN_LATEST
// The species' base stats are those of this generation, from the "generations" of res/pokemon/<species>/data.json
#define B_UPDATED_BASE_STATS GEN_LATEST
// The species' and the moves' types are those of this generation, from the same "generations": GEN_6 gives some the
// Fairy type. The type itself, with its matchups, is in every build
#define B_UPDATED_TYPES GEN_LATEST

#else

#define B_CRIT_CHANCE GEN_5
#define B_CRIT_MULTIPLIER GEN_5
#define B_STEEL_RESISTANCES GEN_5
#define B_UPDATED_MOVE_DATA GEN_5
#define B_UPDATED_BASE_STATS GEN_5
#define B_UPDATED_TYPES GEN_5

#endif // EXPANSION

#endif // POKEBW2_CONFIG_BATTLE_H
