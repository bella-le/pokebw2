#ifndef POKEBW2_CONFIG_DEBUG_H
#define POKEBW2_CONFIG_DEBUG_H

#ifdef EXPANSION

// TRUE: pressing SELECT while holding R in the field opens the debug menu (res/field/scripts/global_debug_menu.s).
// Set it to FALSE for a release
#define DEBUG_MENU TRUE

#else

#define DEBUG_MENU FALSE

#endif // EXPANSION

#endif // POKEBW2_CONFIG_DEBUG_H
