#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define DIAMONDBACK_INDEX 525
#define HEAL_PER_HIT 10
#define HEAL_PER_KILL 50
#define RESERVE_AMMO_SCALE (6.0 / 24.0)
#define SPY_BASE_RESERVE_AMMO 24.0
#define RESERVE_AMMO_LIMIT (RoundToFloor(SPY_BASE_RESERVE_AMMO * RESERVE_AMMO_SCALE))

public Plugin myinfo =
{
    name = "Diamondback Balance",
    author = "TF2 balance mod",
    description = "Diamondback has no stored crits. it now heals on hit and kill and has reduced ammo",
    version = "1.0"
};

ArrayList g_Diamondbacks;

public void OnPluginStart()
{
    g_Diamondbacks = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_hurt", OnPlayerHurt, EventHookMode_Post);
    HookEvent("player_death", OnPlayerDeath, EventHookMode_Post);
    BalanceHookConnectedClients();
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Diamondbacks.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Diamondbacks.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Diamondbacks.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreDiamondback(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsDiamondback(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_revolver")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == DIAMONDBACK_INDEX;
}

void RestoreDiamondback(int weapon)
{
    BalanceRestoreDisabledAttribute(weapon, "sapper kills collect crits", "crits");
    BalanceRestoreAttribute(weapon, "maxammo secondary reduced", "ammo");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsDiamondback(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    bool firstApply = g_Diamondbacks.FindValue(reference) == -1;
    if (firstApply)
        g_Diamondbacks.Push(reference);
    else
        BalanceRestoreAttribute(weapon, "maxammo secondary reduced", "ammo");

    // Clear an already active Diamondback crit boost before disabling its source.
    if (firstApply && GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == weapon
        && GetEntProp(client, Prop_Send, "m_iRevengeCrits") > 0)
        TF2_RemoveCondition(client, TFCond_Kritzkrieged);
    BalanceDisableAttribute(weapon, "sapper kills collect crits", "crits");
    BalanceApplyWeaponAmmoMultiplier(client, weapon, "maxammo secondary reduced", RESERVE_AMMO_SCALE, RESERVE_AMMO_LIMIT);
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsDiamondback(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Diamondback: +%d health on hit, +%d on kill; no stored crits; %d reserve ammo.", HEAL_PER_HIT, HEAL_PER_KILL, RESERVE_AMMO_LIMIT);
}

public void OnPlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int attacker = BalanceKillAttacker(event);
    if (event.GetInt("weapon_def_index") != DIAMONDBACK_INDEX
        || !(event.GetInt("damagebits") & DMG_BULLET)
        || !BalanceIsClass(attacker, TFClass_Spy))
        return;

    BalanceHealClient(attacker, HEAL_PER_KILL);
}

public void OnPlayerHurt(Event event, const char[] name, bool dontBroadcast)
{
    int attacker = BalanceDamageAttacker(event);
    // Revolver bullets have no custom damage type; exclude afterburn, bleeding,
    // and other delayed effects that can occur while the revolver is active.
    if (event.GetInt("custom") != 0 || !BalanceIsClass(attacker, TFClass_Spy)
        || !IsDiamondback(GetEntPropEnt(attacker, Prop_Send, "m_hActiveWeapon")))
        return;

    BalanceHealClient(attacker, HEAL_PER_HIT);
}
