#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define NATASCHA_INDEX 41
#define ACTIVE_SPEED_SCALE 1.15
#define SLOW_ATTRIBUTE "slow enemy on hit"
#define SPEED_ATTRIBUTE "mult_player_movespeed_active"
#define RESIST_ATTRIBUTE "spunup_damage_resistance"

public Plugin myinfo =
{
    name = "Natascha Balance",
    author = "TF2 balance mod",
    description = "Remove Natascha slow and resistance and add active movement speed",
    version = "1.0"
};

ArrayList g_Nataschas;
ArrayList g_SpeedWeapons;

public void OnPluginStart()
{
    g_Nataschas = new ArrayList();
    g_SpeedWeapons = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Nataschas.Clear();
    g_SpeedWeapons.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Nataschas.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Nataschas.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreNatascha(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsNatascha(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_minigun")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == NATASCHA_INDEX;
}

// Runtime attribute changes do not immediately update the cached speed.
void AdjustActiveSpeed(int client, int weapon, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client)
        || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

void RestoreNatascha(int weapon)
{
    BalanceRestoreAttribute(weapon, SLOW_ATTRIBUTE, "slow");
    int index = g_SpeedWeapons.FindValue(EntIndexToEntRef(weapon));
    if (index != -1 && BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
    {
        g_SpeedWeapons.Erase(index);
        AdjustActiveSpeed(GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity"), weapon, 1.0 / ACTIVE_SPEED_SCALE);
    }
    BalanceRestoreAttribute(weapon, RESIST_ATTRIBUTE, "resistance");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsNatascha(weapon))
        return;

    BalancePruneEntityRefs(g_Nataschas);
    BalancePruneEntityRefs(g_SpeedWeapons);
    int reference = EntIndexToEntRef(weapon);
    if (g_Nataschas.FindValue(reference) == -1)
        g_Nataschas.Push(reference);
    else
        RestoreNatascha(weapon);

    BalanceSetAttribute(weapon, SLOW_ATTRIBUTE, "slow", 0.0);
    BalanceSetAttribute(weapon, RESIST_ATTRIBUTE, "resistance", 1.0);
    if (g_SpeedWeapons.FindValue(reference) == -1
        && BalanceApplyAttributeMultiplier(weapon, SPEED_ATTRIBUTE, "speed", ACTIVE_SPEED_SCALE))
    {
        g_SpeedWeapons.Push(reference);
        AdjustActiveSpeed(client, weapon, ACTIVE_SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsNatascha(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Natascha: +15%% movement speed while active; no slow on hit or low-health resistance.");
}
