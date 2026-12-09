#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define LOCH_N_LOAD_INDEX 308
#define BLAST_RADIUS_SCALE 0.65
#define RELOAD_SPEED_SCALE 0.80
#define RELOAD_TIME_SCALE (1.0 / RELOAD_SPEED_SCALE)

public Plugin myinfo =
{
    name = "Loch-n-Load Balance",
    author = "TF2 balance mod",
    description = "Adjusts the Loch-n-Load's clip, building damage, blast radius and reload speed",
    version = "1.0"
};

ArrayList g_LochNLoads;

public void OnPluginStart()
{
    g_LochNLoads = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    BalanceHookConnectedClients();
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_LochNLoads.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_LochNLoads.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_LochNLoads.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;

        bool restoredClip = BalanceRestoreAttribute(weapon, "clip size penalty", "clip");
        BalanceRestoreAttribute(weapon, "dmg bonus vs buildings", "buildings");
        BalanceRestoreAttribute(weapon, "Blast radius decreased", "radius");
        BalanceRestoreAttribute(weapon, "Reload time increased", "reload");
        if (restoredClip)
            ClampClip(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsLochNLoad(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_grenadelauncher")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == LOCH_N_LOAD_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_DemoMan) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsLochNLoad(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_LochNLoads.FindValue(reference) == -1)
        g_LochNLoads.Push(reference);
    else
    {
        bool restoredClip = BalanceRestoreAttribute(weapon, "clip size penalty", "clip");
        bool restoredBuildings = BalanceRestoreAttribute(weapon, "dmg bonus vs buildings", "buildings");
        bool restoredRadius = BalanceRestoreAttribute(weapon, "Blast radius decreased", "radius");
        bool restoredReload = BalanceRestoreAttribute(weapon, "Reload time increased", "reload");
        if (!restoredClip || !restoredBuildings || !restoredRadius || !restoredReload)
            return;
    }

    // Override the built-in multipliers: 1.0 removes each bonus or penalty.
    BalanceSetAttribute(weapon, "clip size penalty", "clip", 1.0);
    BalanceSetAttribute(weapon, "dmg bonus vs buildings", "buildings", 1.0);
    BalanceSetAttribute(weapon, "Blast radius decreased", "radius", BLAST_RADIUS_SCALE);
    BalanceApplyAttributeMultiplier(weapon, "Reload time increased", "reload", RELOAD_TIME_SCALE);
}

void ClampClip(int weapon)
{
    // Unloading restores the smaller clip; don't leave an extra loaded round.
    char code[384];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null){local max=w.GetMaxClip1();if(max>=0){if(w.Clip1()>max)w.SetClip1(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}",
        weapon);
    if (!BalanceAttributesRun(code))
        LogError("Could not clamp Loch-n-Load clip on entity %d", weapon);
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_DemoMan) && IsLochNLoad(weapon))
    {
        char radius[24];
        char reload[24];
        BalanceFormatPercentChange(radius, sizeof(radius), BLAST_RADIUS_SCALE);
        BalanceFormatPercentChange(reload, sizeof(reload), RELOAD_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Loch-n-Load: no building damage bonus or clip size penalty; %s blast radius; %s reload speed.", radius, reload);
    }
}
