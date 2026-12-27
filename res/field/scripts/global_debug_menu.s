// The debug menu, which SELECT opens in the field while R is held (config/debug.h's DEBUG_MENU). Species, items, trainers
// and flags are picked by their number.
#include "asm/field_script.inc"
#include "text/script/global_debug_menu.h"

#define VAR_RESULT 0x8010
// The option picked from the last list, its value, or MENU_CANCELLED
#define VAR_OPTION 0x8020
#define VAR_MAIN_CURSOR 0x8021
#define VAR_WARP_CURSOR 0x8022
// DebugMenu_PickNumber's: what the number is (PICK_*), the number, its highest value, whether it was confirmed, the
// cursor and the amount to add or subtract
#define VAR_KIND 0x8023
#define VAR_NUMBER 0x8024
#define VAR_MAX 0x8025
#define VAR_PICKED 0x8026
#define VAR_PICK_CURSOR 0x8027
#define VAR_STEP 0x8028
#define VAR_FLAG_STATE 0x8029
// The last numbers picked, where the next pick starts
#define VAR_LAST_SPECIES 0x802b
#define VAR_LAST_LEVEL 0x802c
#define VAR_LAST_ITEM 0x802d
#define VAR_LAST_TRAINER 0x802e
#define VAR_LAST_FLAG 0x802f

#define MENU_CANCELLED 0xfffe

// The scripts don't include types.h, and the assembler takes an undefined name as 0
#define TRUE 1
#define FALSE 0

#define PICK_SPECIES 0
#define PICK_ITEM 1
#define PICK_LEVEL 2
#define PICK_QUANTITY 3
#define PICK_TRAINER 4
#define PICK_FLAG 5

// PokemonPartyGetCount's count of the Pokémon that can battle
#define PARTY_COUNT_BATTLE_READY 2

    // Jumps to the label if the variable has the value
    .macro JumpIfEqual var, value, label
    WorkCmpConst \var, \value
    VMJumpIf CMP_EQ, \label
    .endm

    ScriptEntry DebugMenu_Global_Open
    ScriptEntriesEnd

DebugMenu_Global_Open:
    ActorsPauseAll
    WorkSetConst VAR_MAIN_CURSOR, 0
    WorkSetConst VAR_WARP_CURSOR, 0
    WorkSetConst VAR_LAST_SPECIES, 1
    WorkSetConst VAR_LAST_LEVEL, 50
    WorkSetConst VAR_LAST_ITEM, 1
    WorkSetConst VAR_LAST_TRAINER, 1
    WorkSetConst VAR_LAST_FLAG, 1

DebugMenu_Main:
    // "What would you like to do?"
    SystemMessage GlobalDebugMenu_Text_WhatToDo, 2
    ListMenuAnchorTopRight 31, 1, VAR_MAIN_CURSOR, 1, VAR_OPTION
    ListMenuAdd GlobalDebugMenu_Text_HealParty, 65535, 0
    ListMenuAdd GlobalDebugMenu_Text_GivePokemon, 65535, 1
    ListMenuAdd GlobalDebugMenu_Text_GiveItem, 65535, 2
    ListMenuAdd GlobalDebugMenu_Text_WildBattle, 65535, 3
    ListMenuAdd GlobalDebugMenu_Text_TrainerBattle, 65535, 4
    ListMenuAdd GlobalDebugMenu_Text_Warp, 65535, 5
    ListMenuAdd GlobalDebugMenu_Text_OpenPc, 65535, 6
    ListMenuAdd GlobalDebugMenu_Text_EditFlag, 65535, 7
    ListMenuAdd GlobalDebugMenu_Text_AddMoney, 65535, 8
    ListMenuAdd GlobalDebugMenu_Text_AllBadges, 65535, 9
    ListMenuAdd GlobalDebugMenu_Text_NationalDex, 65535, 10
    ListMenuShow2
    SystemMessageClose
    JumpIfEqual VAR_OPTION, MENU_CANCELLED, DebugMenu_End
    WorkSet VAR_MAIN_CURSOR, VAR_OPTION
    JumpIfEqual VAR_OPTION, 0, DebugMenu_HealParty
    JumpIfEqual VAR_OPTION, 1, DebugMenu_GivePokemon
    JumpIfEqual VAR_OPTION, 2, DebugMenu_GiveItem
    JumpIfEqual VAR_OPTION, 3, DebugMenu_WildBattle
    JumpIfEqual VAR_OPTION, 4, DebugMenu_TrainerBattle
    JumpIfEqual VAR_OPTION, 5, DebugMenu_Warp
    JumpIfEqual VAR_OPTION, 6, DebugMenu_OpenPc
    JumpIfEqual VAR_OPTION, 7, DebugMenu_EditFlag
    JumpIfEqual VAR_OPTION, 8, DebugMenu_AddMoney
    JumpIfEqual VAR_OPTION, 9, DebugMenu_AllBadges
    JumpIfEqual VAR_OPTION, 10, DebugMenu_NationalDex

DebugMenu_End:
    FinishAllEvents
    ActorsUnpauseAll
    VMHalt

DebugMenu_HealParty:
    PokemonPartyRecoverAll
    // "Your party was healed."
    SystemMessage GlobalDebugMenu_Text_PartyHealed, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_GivePokemon:
    WorkSetConst VAR_KIND, PICK_SPECIES
    WorkSetConst VAR_MAX, SPECIES_GENESECT
    WorkSet VAR_NUMBER, VAR_LAST_SPECIES
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_SPECIES, VAR_NUMBER
    WorkSetConst VAR_KIND, PICK_LEVEL
    WorkSetConst VAR_MAX, 100
    WorkSet VAR_NUMBER, VAR_LAST_LEVEL
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_LEVEL, VAR_NUMBER
    PokemonPartyAdd VAR_RESULT, VAR_LAST_SPECIES, 0, VAR_LAST_LEVEL
    JumpIfEqual VAR_RESULT, FALSE, DebugMenu_PartyFull
    WordSetPokemonSpecies 0, VAR_LAST_SPECIES
    // "{0101:0} joined your party."
    SystemMessage GlobalDebugMenu_Text_PokemonAdded, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_PartyFull:
    // "Your party is full."
    SystemMessage GlobalDebugMenu_Text_PartyFull, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_GiveItem:
    WorkSetConst VAR_KIND, PICK_ITEM
    WorkSetConst VAR_MAX, ITEM_LAST
    WorkSet VAR_NUMBER, VAR_LAST_ITEM
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_ITEM, VAR_NUMBER
    WorkSetConst VAR_KIND, PICK_QUANTITY
    WorkSetConst VAR_MAX, 99
    WorkSetConst VAR_NUMBER, 1
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    ItemAdd VAR_LAST_ITEM, VAR_NUMBER, VAR_RESULT
    JumpIfEqual VAR_RESULT, FALSE, DebugMenu_BagFull
    WordSetItemName 0, VAR_LAST_ITEM
    // "Added to your Bag:\n{0109:0}"
    SystemMessage GlobalDebugMenu_Text_ItemAdded, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_BagFull:
    // "There is no room for that item."
    SystemMessage GlobalDebugMenu_Text_BagFull, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_WildBattle:
    PokemonPartyGetCount VAR_RESULT, PARTY_COUNT_BATTLE_READY
    JumpIfEqual VAR_RESULT, 0, DebugMenu_NeedPokemon
    WorkSetConst VAR_KIND, PICK_SPECIES
    WorkSetConst VAR_MAX, SPECIES_GENESECT
    WorkSet VAR_NUMBER, VAR_LAST_SPECIES
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_SPECIES, VAR_NUMBER
    WorkSetConst VAR_KIND, PICK_LEVEL
    WorkSetConst VAR_MAX, 100
    WorkSet VAR_NUMBER, VAR_LAST_LEVEL
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_LEVEL, VAR_NUMBER
    CallWildBattle VAR_LAST_SPECIES, VAR_LAST_LEVEL, 0
    WildBattleIsVictory VAR_RESULT
    JumpIfEqual VAR_RESULT, FALSE, DebugMenu_WildBattleLost
    CallWildBattleEnd
    VMJump DebugMenu_End

DebugMenu_WildBattleLost:
    CallWildLose
    VMJump DebugMenu_End

DebugMenu_TrainerBattle:
    PokemonPartyGetCount VAR_RESULT, PARTY_COUNT_BATTLE_READY
    JumpIfEqual VAR_RESULT, 0, DebugMenu_NeedPokemon
    WorkSetConst VAR_KIND, PICK_TRAINER
    WorkSetConst VAR_MAX, TRAINER_COLRESS_2
    WorkSet VAR_NUMBER, VAR_LAST_TRAINER
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_TRAINER, VAR_NUMBER
    CallTrainerBattle VAR_LAST_TRAINER, 0, 0
    TrainerBattleIsVictory VAR_RESULT
    JumpIfEqual VAR_RESULT, FALSE, DebugMenu_TrainerBattleLost
    CallTrainerBattleEnd
    VMJump DebugMenu_End

DebugMenu_TrainerBattleLost:
    CallTrainerLose
    VMJump DebugMenu_End

DebugMenu_NeedPokemon:
    // "You need a Pokémon that can battle."
    SystemMessage GlobalDebugMenu_Text_NeedPokemon, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

// MapChangeFlyWarp only takes grid maps, which leaves out Castelia City
DebugMenu_Warp:
    // "Where would you like to go?"
    SystemMessage GlobalDebugMenu_Text_WhereTo, 2
    ListMenuAnchorTopRight 31, 1, VAR_WARP_CURSOR, 1, VAR_OPTION
    ListMenuAdd GlobalDebugMenu_Text_AspertiaCity, 65535, 0
    ListMenuAdd GlobalDebugMenu_Text_FloccesyTown, 65535, 1
    ListMenuAdd GlobalDebugMenu_Text_VirbankCity, 65535, 2
    ListMenuAdd GlobalDebugMenu_Text_NimbasaCity, 65535, 3
    ListMenuAdd GlobalDebugMenu_Text_DriftveilCity, 65535, 4
    ListMenuAdd GlobalDebugMenu_Text_MistraltonCity, 65535, 5
    ListMenuAdd GlobalDebugMenu_Text_LentimasTown, 65535, 6
    ListMenuAdd GlobalDebugMenu_Text_UndellaTown, 65535, 7
    ListMenuAdd GlobalDebugMenu_Text_LacunosaTown, 65535, 8
    ListMenuAdd GlobalDebugMenu_Text_OpelucidCity, 65535, 9
    ListMenuAdd GlobalDebugMenu_Text_HumilauCity, 65535, 10
    ListMenuAdd GlobalDebugMenu_Text_StriatonCity, 65535, 11
    ListMenuAdd GlobalDebugMenu_Text_NacreneCity, 65535, 12
    ListMenuAdd GlobalDebugMenu_Text_IcirrusCity, 65535, 13
    ListMenuAdd GlobalDebugMenu_Text_AccumulaTown, 65535, 14
    ListMenuAdd GlobalDebugMenu_Text_NuvemaTown, 65535, 15
    ListMenuAdd GlobalDebugMenu_Text_AnvilleTown, 65535, 16
    ListMenuAdd GlobalDebugMenu_Text_VictoryRoad, 65535, 17
    ListMenuAdd GlobalDebugMenu_Text_PokemonLeague, 65535, 18
    ListMenuShow2
    SystemMessageClose
    JumpIfEqual VAR_OPTION, MENU_CANCELLED, DebugMenu_Main
    JumpIfEqual VAR_OPTION, 0, DebugMenu_WarpAspertiaCity
    JumpIfEqual VAR_OPTION, 1, DebugMenu_WarpFloccesyTown
    JumpIfEqual VAR_OPTION, 2, DebugMenu_WarpVirbankCity
    JumpIfEqual VAR_OPTION, 3, DebugMenu_WarpNimbasaCity
    JumpIfEqual VAR_OPTION, 4, DebugMenu_WarpDriftveilCity
    JumpIfEqual VAR_OPTION, 5, DebugMenu_WarpMistraltonCity
    JumpIfEqual VAR_OPTION, 6, DebugMenu_WarpLentimasTown
    JumpIfEqual VAR_OPTION, 7, DebugMenu_WarpUndellaTown
    JumpIfEqual VAR_OPTION, 8, DebugMenu_WarpLacunosaTown
    JumpIfEqual VAR_OPTION, 9, DebugMenu_WarpOpelucidCity
    JumpIfEqual VAR_OPTION, 10, DebugMenu_WarpHumilauCity
    JumpIfEqual VAR_OPTION, 11, DebugMenu_WarpStriatonCity
    JumpIfEqual VAR_OPTION, 12, DebugMenu_WarpNacreneCity
    JumpIfEqual VAR_OPTION, 13, DebugMenu_WarpIcirrusCity
    JumpIfEqual VAR_OPTION, 14, DebugMenu_WarpAccumulaTown
    JumpIfEqual VAR_OPTION, 15, DebugMenu_WarpNuvemaTown
    JumpIfEqual VAR_OPTION, 16, DebugMenu_WarpAnvilleTown
    JumpIfEqual VAR_OPTION, 17, DebugMenu_WarpVictoryRoad
    JumpIfEqual VAR_OPTION, 18, DebugMenu_WarpPokemonLeague
    VMJump DebugMenu_Main

DebugMenu_WarpAspertiaCity:
    MapChangeFlyWarp ZONE_ASPERTIA_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpFloccesyTown:
    MapChangeFlyWarp ZONE_FLOCCESY_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpVirbankCity:
    MapChangeFlyWarp ZONE_VIRBANK_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpNimbasaCity:
    MapChangeFlyWarp ZONE_NIMBASA_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpDriftveilCity:
    MapChangeFlyWarp ZONE_DRIFTVEIL_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpMistraltonCity:
    MapChangeFlyWarp ZONE_MISTRALTON_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpLentimasTown:
    MapChangeFlyWarp ZONE_LENTIMAS_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpUndellaTown:
    MapChangeFlyWarp ZONE_UNDELLA_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpLacunosaTown:
    MapChangeFlyWarp ZONE_LACUNOSA_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpOpelucidCity:
    MapChangeFlyWarp ZONE_OPELUCID_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpHumilauCity:
    MapChangeFlyWarp ZONE_HUMILAU_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpStriatonCity:
    MapChangeFlyWarp ZONE_STRIATON_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpNacreneCity:
    MapChangeFlyWarp ZONE_NACRENE_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpIcirrusCity:
    MapChangeFlyWarp ZONE_ICIRRUS_CITY, 1
    VMJump DebugMenu_End

DebugMenu_WarpAccumulaTown:
    MapChangeFlyWarp ZONE_ACCUMULA_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpNuvemaTown:
    MapChangeFlyWarp ZONE_NUVEMA_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpAnvilleTown:
    MapChangeFlyWarp ZONE_ANVILLE_TOWN, 1
    VMJump DebugMenu_End

DebugMenu_WarpVictoryRoad:
    MapChangeFlyWarp ZONE_VICTORY_ROAD, 1
    VMJump DebugMenu_End

DebugMenu_WarpPokemonLeague:
    MapChangeFlyWarp ZONE_POKEMON_LEAGUE, 1
    VMJump DebugMenu_End

DebugMenu_OpenPc:
    FadeOutBlackQ
    FadeWait
    CallPC VAR_RESULT, 2
    FadeInBlackQ
    FadeWait
    VMJump DebugMenu_Main

DebugMenu_EditFlag:
    WorkSetConst VAR_KIND, PICK_FLAG
    WorkSetConst VAR_MAX, 3063
    WorkSet VAR_NUMBER, VAR_LAST_FLAG
    VMCall DebugMenu_PickNumber
    JumpIfEqual VAR_PICKED, FALSE, DebugMenu_Main
    WorkSet VAR_LAST_FLAG, VAR_NUMBER
    FlagGet VAR_NUMBER, VAR_FLAG_STATE
    JumpIfEqual VAR_FLAG_STATE, TRUE, DebugMenu_ResetFlag
    FlagSet VAR_NUMBER
    VMJump DebugMenu_EditFlag

DebugMenu_ResetFlag:
    FlagReset VAR_NUMBER
    VMJump DebugMenu_EditFlag

DebugMenu_AddMoney:
    MoneyAdd 10000
    MoneyAdd 10000
    MoneyAdd 10000
    MoneyAdd 10000
    MoneyAdd 10000
    // "$50,000 was added."
    SystemMessage GlobalDebugMenu_Text_MoneyAdded, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_AllBadges:
    TrainerCardAddBadge 0
    TrainerCardAddBadge 1
    TrainerCardAddBadge 2
    TrainerCardAddBadge 3
    TrainerCardAddBadge 4
    TrainerCardAddBadge 5
    TrainerCardAddBadge 6
    TrainerCardAddBadge 7
    // "You now have every badge."
    SystemMessage GlobalDebugMenu_Text_BadgesAdded, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

DebugMenu_NationalDex:
    PokemonDexEnable
    PokemonDexGiveNational
    // "You now have the National Pokédex."
    SystemMessage GlobalDebugMenu_Text_DexAdded, 2
    LastKeyWait
    SystemMessageClose
    VMJump DebugMenu_Main

// Lets the player change VAR_NUMBER, from 1 to VAR_MAX, and sets VAR_PICKED to whether they confirmed it
DebugMenu_PickNumber:
    WorkSetConst VAR_PICKED, FALSE
    WorkSetConst VAR_PICK_CURSOR, 0

DebugMenu_PickLoop:
    WordSetNumber 1, VAR_NUMBER, 4
    JumpIfEqual VAR_KIND, PICK_SPECIES, DebugMenu_ShowSpecies
    JumpIfEqual VAR_KIND, PICK_ITEM, DebugMenu_ShowItem
    JumpIfEqual VAR_KIND, PICK_LEVEL, DebugMenu_ShowLevel
    JumpIfEqual VAR_KIND, PICK_QUANTITY, DebugMenu_ShowQuantity
    JumpIfEqual VAR_KIND, PICK_TRAINER, DebugMenu_ShowTrainer
    FlagGet VAR_NUMBER, VAR_FLAG_STATE
    JumpIfEqual VAR_FLAG_STATE, TRUE, DebugMenu_ShowFlagOn
    // "Flag No. {0203:1}: off\nOK turns it on."
    SystemMessage GlobalDebugMenu_Text_PickFlagOff, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowFlagOn:
    // "Flag No. {0203:1}: on\nOK turns it off."
    SystemMessage GlobalDebugMenu_Text_PickFlagOn, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowSpecies:
    WordSetPokemonSpecies 0, VAR_NUMBER
    // "Pokémon No. {0202:1}\n{0101:0}"
    SystemMessage GlobalDebugMenu_Text_PickPokemon, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowItem:
    WordSetItemName 0, VAR_NUMBER
    // "Item No. {0202:1}\n{0109:0}"
    SystemMessage GlobalDebugMenu_Text_PickItem, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowLevel:
    // "Level {0202:1}"
    SystemMessage GlobalDebugMenu_Text_PickLevel, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowQuantity:
    // "Quantity: {0202:1}"
    SystemMessage GlobalDebugMenu_Text_PickQuantity, 2
    VMJump DebugMenu_PickList

DebugMenu_ShowTrainer:
    // "Trainer No. {0202:1}"
    SystemMessage GlobalDebugMenu_Text_PickTrainer, 2
    VMJump DebugMenu_PickList

DebugMenu_PickList:
    ListMenuAnchorTopRight 31, 1, VAR_PICK_CURSOR, 1, VAR_OPTION
    ListMenuAdd GlobalDebugMenu_Text_Ok, 65535, 0
    ListMenuAdd GlobalDebugMenu_Text_Plus1, 65535, 1
    ListMenuAdd GlobalDebugMenu_Text_Plus10, 65535, 2
    ListMenuAdd GlobalDebugMenu_Text_Plus100, 65535, 3
    ListMenuAdd GlobalDebugMenu_Text_Minus1, 65535, 4
    ListMenuAdd GlobalDebugMenu_Text_Minus10, 65535, 5
    ListMenuAdd GlobalDebugMenu_Text_Minus100, 65535, 6
    WorkCmpConst VAR_KIND, PICK_FLAG
    VMJumpIf CMP_NE, DebugMenu_PickShow
    ListMenuAdd GlobalDebugMenu_Text_Plus1000, 65535, 7
    ListMenuAdd GlobalDebugMenu_Text_Minus1000, 65535, 8

DebugMenu_PickShow:
    ListMenuShow2
    SystemMessageClose
    JumpIfEqual VAR_OPTION, MENU_CANCELLED, DebugMenu_PickReturn
    JumpIfEqual VAR_OPTION, 0, DebugMenu_PickConfirm
    WorkSet VAR_PICK_CURSOR, VAR_OPTION
    JumpIfEqual VAR_OPTION, 1, DebugMenu_PickPlus1
    JumpIfEqual VAR_OPTION, 2, DebugMenu_PickPlus10
    JumpIfEqual VAR_OPTION, 3, DebugMenu_PickPlus100
    JumpIfEqual VAR_OPTION, 4, DebugMenu_PickMinus1
    JumpIfEqual VAR_OPTION, 5, DebugMenu_PickMinus10
    JumpIfEqual VAR_OPTION, 6, DebugMenu_PickMinus100
    JumpIfEqual VAR_OPTION, 7, DebugMenu_PickPlus1000
    JumpIfEqual VAR_OPTION, 8, DebugMenu_PickMinus1000
    VMJump DebugMenu_PickLoop

DebugMenu_PickPlus1:
    WorkSetConst VAR_STEP, 1
    VMJump DebugMenu_Add

DebugMenu_PickPlus10:
    WorkSetConst VAR_STEP, 10
    VMJump DebugMenu_Add

DebugMenu_PickPlus100:
    WorkSetConst VAR_STEP, 100
    VMJump DebugMenu_Add

DebugMenu_PickMinus1:
    WorkSetConst VAR_STEP, 1
    VMJump DebugMenu_Subtract

DebugMenu_PickMinus10:
    WorkSetConst VAR_STEP, 10
    VMJump DebugMenu_Subtract

DebugMenu_PickMinus100:
    WorkSetConst VAR_STEP, 100
    VMJump DebugMenu_Subtract

DebugMenu_PickPlus1000:
    WorkSetConst VAR_STEP, 1000
    VMJump DebugMenu_Add

DebugMenu_PickMinus1000:
    WorkSetConst VAR_STEP, 1000
    VMJump DebugMenu_Subtract

DebugMenu_Add:
    WorkAdd VAR_NUMBER, VAR_STEP
    WorkCmpWork VAR_NUMBER, VAR_MAX
    VMJumpIf CMP_LE, DebugMenu_PickLoop
    WorkSet VAR_NUMBER, VAR_MAX
    VMJump DebugMenu_PickLoop

DebugMenu_Subtract:
    WorkCmpWork VAR_NUMBER, VAR_STEP
    VMJumpIf CMP_LE, DebugMenu_SetLowest
    WorkSub VAR_NUMBER, VAR_STEP
    VMJump DebugMenu_PickLoop

DebugMenu_SetLowest:
    WorkSetConst VAR_NUMBER, 1
    VMJump DebugMenu_PickLoop

DebugMenu_PickConfirm:
    WorkSetConst VAR_PICKED, TRUE

DebugMenu_PickReturn:
    VMReturn
    .balign 4, 0
