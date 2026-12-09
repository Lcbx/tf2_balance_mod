#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define ENFORCER_INDEX 460
#define CLIP_SIZE_SCALE (3.0 / 6.0)
#define SPY_BASE_RESERVE_AMMO 24.0
#define RESERVE_AMMO_SCALE (3.0 / SPY_BASE_RESERVE_AMMO)
#define RESERVE_AMMO_LIMIT (RoundToFloor(SPY_BASE_RESERVE_AMMO * RESERVE_AMMO_SCALE))

public Plugin myinfo =
{
    name = "Enforcer Balance",
    author = "TF2 balance mod",
    description = "The Enforcer marks enemies for death and has reduced ammo",
    version = "1.0"
};

ArrayList g_Enforcers;

public void OnPluginStart()
{
    g_Enforcers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    BalanceHookConnectedClients();
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Enforcers.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Enforcers.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Enforcers.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreDisabledAttribute(weapon, "dmg pierces resists absorbs", "piercing");
            BalanceRestoreAttribute(weapon, "mark for death", "mark");
            BalanceRestoreAttribute(weapon, "clip size penalty", "clip");
            BalanceRestoreAttribute(weapon, "maxammo secondary reduced", "ammo");
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsEnforcer(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_revolver")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == ENFORCER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsEnforcer(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Enforcers.FindValue(reference) == -1)
        g_Enforcers.Push(reference);
    else
    {
        bool restoredMark = BalanceRestoreAttribute(weapon, "mark for death", "mark");
        bool restoredClip = BalanceRestoreAttribute(weapon, "clip size penalty", "clip");
        bool restoredAmmo = BalanceRestoreAttribute(weapon, "maxammo secondary reduced", "ammo");
        if (!restoredMark || !restoredClip || !restoredAmmo)
            return;
    }

    BalanceDisableAttribute(weapon, "dmg pierces resists absorbs", "piercing");
    BalanceSetAttribute(weapon, "mark for death", "mark", 1.0);
    if (BalanceApplyAttributeMultiplier(weapon, "clip size penalty", "clip", CLIP_SIZE_SCALE))
        ClampEnforcerClip(weapon);
    BalanceApplyWeaponAmmoMultiplier(client, weapon, "maxammo secondary reduced", RESERVE_AMMO_SCALE, RESERVE_AMMO_LIMIT);
}

void ClampEnforcerClip(int weapon)
{
    // Applying an attribute does not remove rounds already loaded. Ask TF2 for
    // the actual maximum so other clip-size modifiers still work.
    char code[384];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null){local max=w.GetMaxClip1();if(max>=0){if(w.Clip1()>max)w.SetClip1(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}",
        weapon);
    if (!BalanceAttributesRun(code))
        LogError("Could not clamp Enforcer clip on entity %d", weapon);
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsEnforcer(weapon))
    {
        char clip[24];
        BalanceFormatPercentChange(clip, sizeof(clip), CLIP_SIZE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Enforcer: marks an enemy for death on hit; no resistance piercing; %s clip size; %d reserve ammo.", clip, RESERVE_AMMO_LIMIT);
    }
}
