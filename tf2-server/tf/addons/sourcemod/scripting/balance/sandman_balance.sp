#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define SANDMAN_INDEX 44
#define HEALTH_ATTRIBUTE "max health additive penalty"
#define DAMAGE_ATTRIBUTE "damage penalty"
#define DAMAGE_SCALE 0.50
#define FIRE_ATTRIBUTE "fire rate penalty"
#define FIRE_DELAY_SCALE 1.30
#define DEFAULT_MARK_DURATION 15.0

public Plugin myinfo =
{
    name = "Sandman Balance",
    author = "TF2 balance mod",
    description = "Replace the Sandman's health penalty and mark enemies hit by its ball",
    version = "1.0"
};

ArrayList g_Sandmen;
int g_MarkedTarget[MAXPLAYERS + 1];
ConVar g_MarkDuration;

public void OnPluginStart()
{
    g_Sandmen = new ArrayList();
    g_MarkDuration = FindConVar("tf_dev_marked_for_death_lifetime");
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
        {
            OnClientPutInServer(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Sandmen.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_MarkedTarget[client] = 0;
}

public void OnClientPutInServer(int client)
{
    g_MarkedTarget[client] = 0;
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

public void OnClientDisconnect(int client)
{
    g_MarkedTarget[client] = 0;
}

bool RestoreSandman(int weapon)
{
    bool healthRestored = BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health");
    bool damageRestored = BalanceRestoreAttribute(weapon, DAMAGE_ATTRIBUTE, "damage");
    bool fireRestored = BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    return healthRestored && damageRestored && fireRestored;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Sandmen.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Sandmen.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreSandman(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsSandman(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_bat_wood")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SANDMAN_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsSandman(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Sandmen.FindValue(reference) == -1)
        g_Sandmen.Push(reference);
    else if (!RestoreSandman(weapon))
        return;

    BalanceSetAttribute(weapon, HEALTH_ATTRIBUTE, "health", 0.0);
    BalanceApplyAttributeMultiplier(weapon, DAMAGE_ATTRIBUTE, "damage", DAMAGE_SCALE);
    BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", FIRE_DELAY_SCALE);
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage,
    int damageType, int weapon, const float damageForce[3], const float damagePosition[3])
{
    // TF2 uses the launcher as both inflictor and weapon for a baseball hit;
    // a bat swing instead uses the player as inflictor.
    if (victim <= 0 || victim > MaxClients || !IsClientInGame(victim) || !IsPlayerAlive(victim)
        || attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || attacker == victim || GetClientTeam(attacker) == GetClientTeam(victim)
        || damage <= 0.0 || inflictor != weapon || !IsSandman(weapon))
        return;

    // Match TF2's normal mark-for-death duration and one-target limit.
    int previous = GetClientOfUserId(g_MarkedTarget[attacker]);
    if (previous > 0 && IsClientInGame(previous)
        && TF2_IsPlayerInCondition(previous, TFCond_MarkedForDeath))
        TF2_RemoveCondition(previous, TFCond_MarkedForDeath);
    float duration = g_MarkDuration == null ? DEFAULT_MARK_DURATION : g_MarkDuration.FloatValue;
    if (HasEntProp(victim, Prop_Send, "m_bIsMiniBoss")
        && GetEntProp(victim, Prop_Send, "m_bIsMiniBoss"))
        duration *= 0.5;
    TF2_AddCondition(victim, TFCond_MarkedForDeath, duration, attacker);
    g_MarkedTarget[attacker] = GetClientUserId(victim);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsSandman(weapon))
    {
        char damage[24], delay[24];
        BalanceFormatPercentChange(damage, sizeof(damage), DAMAGE_SCALE);
        BalanceFormatPercentChange(delay, sizeof(delay), FIRE_DELAY_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Sandman: no health penalty; %s damage; %s swing delay; ball hits mark enemies for death.", damage, delay);
    }
}
