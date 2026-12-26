#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../source/steam.h"

#define OWNED_DLC 366840

static CSteamID get_steam_id(void *self) { return (CSteamID){ 1 }; }
static const char *get_name(void *self) { return "original"; }
static int get_friend_count(void *self, int flags) { return 0; }
static bool owns(void *self, AppId_t app) { return app == OWNED_DLC; }

static ISteamUser user = { .GetSteamID = get_steam_id };
static ISteamFriends friends = { .GetPersonaName = get_name, .GetFriendCount = get_friend_count };
static ISteamApps apps = { .BIsSubscribedApp = owns, .BIsDlcInstalled = owns };
static ISteamUser *userInterface = &user;
static ISteamFriends *friendsInterface = &friends;
static ISteamApps *appsInterface = &apps;

static const char *hooked_name(void *self) { return "spoofed"; }
static bool hooked_owns(void *self, AppId_t app) { return steam_dlc_owns(app); }
static bool hooked_installed(void *self, AppId_t app) { return steam_dlc_installed(app); }

// stands in for the CSteamAPIContext_Init hook, which overwrites the vtables after reading them
static void start_steam(CSteamAPIContext *context) {
    init_steam_context(context);
    steam_dlc_refresh_cache();
    friends.GetPersonaName = hooked_name;
    apps.BIsSubscribedApp = hooked_owns;
    apps.BIsDlcInstalled = hooked_installed;
}

int main(void) {
    CSteamAPIContext context = {
        .m_pSteamUser = &userInterface,
        .m_pSteamFriends = &friendsInterface,
        .m_pSteamApps = &appsInterface,
    };
    start_steam(&context);
    start_steam(&context);
    assert(steam_dlc_owns(OWNED_DLC));
    assert(steam_dlc_installed(OWNED_DLC));
    assert(strcmp(steam_name(), "original") == 0);
    puts("steam tests passed");
    return 0;
}
