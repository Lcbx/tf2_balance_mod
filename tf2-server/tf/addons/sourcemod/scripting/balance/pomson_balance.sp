#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define POMSON_INDEX 588
#define FIRE_RATE_SCALE 0.9
#define ENERGY_FULL 20.0
#define MEDIGUN_ATTRIBUTE "subtract victim medigun charge on hit"
#define CLOAK_ATTRIBUTE "subtract victim cloak on hit"
#define FIRE_ATTRIBUTE "fire rate penalty"
#define CRIT_ATTRIBUTE "crit mod disabled"

public Plugin myinfo =
{
    name = "Pomson Balance",
    author = "TF2 balance mod",
    description = "Remove charge drain, reloading and random crits, and reduce firing speed",
    version = "1.0"
};

ArrayList g_Pomsons;

public void OnPluginStart()
{
    g_Pomsons = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Pomsons.Clear();
}

bool RestorePomson(int weapon)
{
    bool medic = BalanceRestoreDisabledAttribute(weapon, MEDIGUN_ATTRIBUTE, "medic");
    bool cloak = BalanceRestoreDisabledAttribute(weapon, CLOAK_ATTRIBUTE, "cloak");
    bool fire = BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    bool crit = BalanceRestoreAttribute(weapon, CRIT_ATTRIBUTE, "crit");
    return medic && cloak && fire && crit;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Pomsons.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Pomsons.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestorePomson(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsPomson(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_drg_pomson")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == POMSON_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsPomson(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Pomsons.FindValue(reference) == -1)
        g_Pomsons.Push(reference);
    else if (!RestorePomson(weapon))
        return;

    BalanceDisableAttribute(weapon, MEDIGUN_ATTRIBUTE, "medic");
    BalanceDisableAttribute(weapon, CLOAK_ATTRIBUTE, "cloak");
    BalanceApplyAttributeMultiplier(weapon, FIRE_ATTRIBUTE, "fire", 1.0 / FIRE_RATE_SCALE);
    BalanceSetAttribute(weapon, CRIT_ATTRIBUTE, "crit", 0.0);
}

public void OnGameFrame()
{
    for (int i = g_Pomsons.Length - 1; i >= 0; i--)
    {
        int weapon = EntRefToEntIndex(g_Pomsons.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
        {
            g_Pomsons.Erase(i);
            continue;
        }
        if (HasEntProp(weapon, Prop_Send, "m_flEnergy")
            && GetEntPropFloat(weapon, Prop_Send, "m_flEnergy") < ENERGY_FULL)
            SetEntPropFloat(weapon, Prop_Send, "m_flEnergy", ENERGY_FULL);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsPomson(weapon))
    {
        char fire[24];
        BalanceFormatPercentChange(fire, sizeof(fire), FIRE_RATE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Pomson 6000: no UberCharge or cloak drain; %s firing speed; no reload or random crits.", fire);
    }
}
