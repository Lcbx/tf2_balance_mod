#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define SHORTSTOP_INDEX 220
#define RELOAD_SPEED_SCALE 1.30
#define RELOAD_TIME_SCALE (1.0 / RELOAD_SPEED_SCALE)
#define RELOAD_ATTRIBUTE "reload time increased hidden"
#define FORCE_ATTRIBUTE "damage force increase hidden"
#define AIRBLAST_ATTRIBUTE "airblast vulnerability multiplier hidden"

public Plugin myinfo =
{
    name = "Shortstop Balance",
    author = "TF2 balance mod",
    description = "Improves reload speed and removes knockback vulnerability",
    version = "1.0"
};

ArrayList g_Shortstops;

public void OnPluginStart()
{
    g_Shortstops = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Shortstops.Clear();
}

bool RestoreShortstop(int weapon)
{
    bool reload = BalanceRestoreAttribute(weapon, RELOAD_ATTRIBUTE, "reload");
    bool force = BalanceRestoreAttribute(weapon, FORCE_ATTRIBUTE, "force");
    bool airblast = BalanceRestoreAttribute(weapon, AIRBLAST_ATTRIBUTE, "airblast");
    return reload && force && airblast;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Shortstops.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Shortstops.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreShortstop(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsShortstop(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_handgun_scout_primary")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHORTSTOP_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsShortstop(weapon))
        return;
    BalancePruneEntityRefs(g_Shortstops);

    int reference = EntIndexToEntRef(weapon);
    if (g_Shortstops.FindValue(reference) == -1)
        g_Shortstops.Push(reference);
    else if (!RestoreShortstop(weapon))
        return;

    BalanceApplyAttributeMultiplier(weapon, RELOAD_ATTRIBUTE, "reload", RELOAD_TIME_SCALE);
    BalanceSetAttribute(weapon, FORCE_ATTRIBUTE, "force", 1.0);
    BalanceSetAttribute(weapon, AIRBLAST_ATTRIBUTE, "airblast", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsShortstop(weapon))
    {
        char reload[24];
        BalanceFormatPercentChange(reload, sizeof(reload), RELOAD_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Shortstop: %s reload speed; no extra damage or airblast knockback while active.", reload);
    }
}
