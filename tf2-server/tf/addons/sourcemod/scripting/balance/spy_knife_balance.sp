#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_attributes.spinc"

#define KNIFE_SPEED_SCALE 0.95

public Plugin myinfo =
{
    name = "Spy Knife Balance",
    author = "TF2 balance mod",
    description = "Spy moves slower with a knife active",
    version = "1.0"
};

ArrayList g_Knives;
ArrayList g_PenaltyApplied;
ArrayList g_RetryAfter;
int g_ClientKnife[MAXPLAYERS + 1];
int g_ClientKnifeIndex[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Knives = new ArrayList();
    g_PenaltyApplied = new ArrayList();
    g_RetryAfter = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        ResetKnifeCache(client);
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Knives.Clear();
    g_PenaltyApplied.Clear();
    g_RetryAfter.Clear();
    for (int client = 1; client <= MaxClients; client++)
        ResetKnifeCache(client);
}

public void OnClientDisconnect(int client)
{
    ResetKnifeCache(client);
}

void ResetKnifeCache(int client)
{
    g_ClientKnife[client] = INVALID_ENT_REFERENCE;
    g_ClientKnifeIndex[client] = -1;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Knives.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Knives.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon) && g_PenaltyApplied.Get(i))
        {
            int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
            if (BalanceRestoreAttribute(weapon, "mult_player_movespeed_active", "speed"))
                AdjustActiveSpeed(client, weapon, 1.0 / KNIFE_SPEED_SCALE);
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    // Keep per-frame lookups bounded as weapons are replaced over a map.
    for (int i = g_Knives.Length - 1; i >= 0; i--)
    {
        int weapon = EntRefToEntIndex(g_Knives.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
        {
            g_Knives.Erase(i);
            g_PenaltyApplied.Erase(i);
            g_RetryAfter.Erase(i);
        }
    }
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void OnGameFrame()
{
    // Condition forwards are not reliable on every server build. Only change
    // an attribute when the desired state differs from the tracked state.
    for (int client = 1; client <= MaxClients; client++)
    {
        if (BalanceIsClass(client, TFClass_Spy) && IsPlayerAlive(client))
            UpdateClientKnife(client);
    }
}

// TF2 recalculates speed on weapon switches, but changing an attribute alone
// doesn't necessarily do so. Update the cached speed when this plugin changes
// its multiplier on the currently active weapon.
void AdjustActiveSpeed(int client, int weapon, float multiplier)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client)
        || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

bool IsKnife(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_knife");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;
    UpdateClientKnife(client);
}

void UpdateClientKnife(int client)
{
    int weapon = GetPlayerWeaponSlot(client, 2);
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    int index = g_ClientKnifeIndex[client];
    // Pruning can shift list positions, so verify the cached index as well as
    // the entity reference before avoiding the classname and linear searches.
    if (g_ClientKnife[client] != reference || index < 0 || index >= g_Knives.Length
        || g_Knives.Get(index) != reference)
    {
        if (!IsKnife(weapon))
        {
            ResetKnifeCache(client);
            return;
        }
        index = g_Knives.FindValue(reference);
        if (index == -1)
        {
            index = g_Knives.Push(reference);
            g_PenaltyApplied.Push(false);
            g_RetryAfter.Push(0.0);
        }
        g_ClientKnife[client] = reference;
        g_ClientKnifeIndex[client] = index;
    }

    bool shouldApply = !TF2_IsPlayerInCondition(client, TFCond_Cloaked)
        && !TF2_IsPlayerInCondition(client, TFCond_Stealthed)
        && !TF2_IsPlayerInCondition(client, TFCond_StealthedUserBuffFade)
        && !TF2_IsPlayerInCondition(client, TFCond_Disguised)
        && !TF2_IsPlayerInCondition(client, TFCond_DisguisedAsDispenser);
    bool applied = view_as<bool>(g_PenaltyApplied.Get(index));
    if (shouldApply == applied || GetGameTime() < view_as<float>(g_RetryAfter.Get(index)))
        return;
    // Avoid flooding the log if the game rejects an attribute operation.
    g_RetryAfter.Set(index, GetGameTime() + 5.0);
    if (shouldApply)
    {
        if (BalanceApplyAttributeMultiplier(weapon, "mult_player_movespeed_active", "speed", KNIFE_SPEED_SCALE))
        {
            g_PenaltyApplied.Set(index, true);
            g_RetryAfter.Set(index, 0.0);
            AdjustActiveSpeed(client, weapon, KNIFE_SPEED_SCALE);
        }
    }
    else if (BalanceRestoreAttribute(weapon, "mult_player_movespeed_active", "speed"))
    {
        g_PenaltyApplied.Set(index, false);
        g_RetryAfter.Set(index, 0.0);
        AdjustActiveSpeed(client, weapon, 1.0 / KNIFE_SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (!BalanceIsClass(client, TFClass_Spy) || !IsKnife(weapon))
        return;

    char speed[24];
    BalanceFormatPercentChange(speed, sizeof(speed), KNIFE_SPEED_SCALE);
    PrintToChat(client, "\x04[Balance]\x01 Spy knife: %s movement speed while active, unless disguised or cloaked.", speed);
}
