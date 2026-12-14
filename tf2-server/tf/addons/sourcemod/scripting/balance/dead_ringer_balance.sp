#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define DEAD_RINGER_INDEX 59
#define DEPLOY_TIME_SCALE 2.0
#define BASE_DEPLOY_TIME 0.4
#define DEPLOY_ATTRIBUTE "single wep deploy time increased"

public Plugin myinfo =
{
    name = "Dead Ringer Balance",
    author = "TF2 balance mod",
    description = "Increase the Dead Ringer's deploy time",
    version = "1.0"
};

ArrayList g_Watches;
int g_LastWatch[MAXPLAYERS + 1];
bool g_WasReady[MAXPLAYERS + 1];
bool g_Suppressed[MAXPLAYERS + 1];
float g_ReadyAt[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Watches = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        ResetClient(client);
        if (IsClientInGame(client))
        {
            HookClient(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Watches.Clear();
    for (int client = 1; client <= MaxClients; client++)
        ResetClient(client);
}

public void OnClientPutInServer(int client)
{
    ResetClient(client);
    HookClient(client);
}

public void OnClientDisconnect(int client)
{
    ResetClient(client);
}

void ResetClient(int client)
{
    g_LastWatch[client] = INVALID_ENT_REFERENCE;
    g_WasReady[client] = false;
    g_Suppressed[client] = false;
    g_ReadyAt[client] = 0.0;
}

void HookClient(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

bool HasDeadRinger(int client)
{
    int watch = EntRefToEntIndex(g_LastWatch[client]);
    return watch != INVALID_ENT_REFERENCE && IsValidEntity(watch)
        && GetEntPropEnt(watch, Prop_Send, "m_hOwnerEntity") == client;
}

void TrackReadyState(int client)
{
    bool ready = IsPlayerAlive(client) && HasDeadRinger(client)
        && GetEntProp(client, Prop_Send, "m_bFeignDeathReady") != 0;
    if (ready && !g_WasReady[client])
        g_ReadyAt[client] = GetGameTime() + BASE_DEPLOY_TIME * DEPLOY_TIME_SCALE;
    g_WasReady[client] = ready;
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            TrackReadyState(client);
}

// TF2 sets feign-death readiness immediately, independently of deploy time.
// Temporarily clear it during damage processing until the draw has finished.
public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damageType)
{
    if (!IsPlayerAlive(victim) || !HasDeadRinger(victim))
        return Plugin_Continue;
    TrackReadyState(victim);
    if (g_WasReady[victim] && GetGameTime() < g_ReadyAt[victim])
    {
        g_Suppressed[victim] = true;
        SetEntProp(victim, Prop_Send, "m_bFeignDeathReady", 0);
    }
    return Plugin_Continue;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage, int damageType)
{
    if (!g_Suppressed[victim])
        return;
    g_Suppressed[victim] = false;
    if (IsPlayerAlive(victim) && HasDeadRinger(victim))
        SetEntProp(victim, Prop_Send, "m_bFeignDeathReady", 1);
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Watches.Length; i++)
    {
        int watch = EntRefToEntIndex(g_Watches.Get(i));
        if (watch != INVALID_ENT_REFERENCE && IsValidEntity(watch))
            BalanceRestoreAttribute(watch, DEPLOY_ATTRIBUTE, "deploy");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client)
        || TF2_GetPlayerClass(client) != TFClass_Spy)
        return;

    int watch = -1;
    while ((watch = FindEntityByClassname(watch, "tf_weapon_invis")) != -1)
    {
        if (GetEntPropEnt(watch, Prop_Send, "m_hOwnerEntity") != client
            || GetEntProp(watch, Prop_Send, "m_iItemDefinitionIndex") != DEAD_RINGER_INDEX)
            continue;
        BalancePruneEntityRefs(g_Watches);

        int reference = EntIndexToEntRef(watch);
        int index = g_Watches.FindValue(reference);
        if (index != -1 && !BalanceRestoreAttribute(watch, DEPLOY_ATTRIBUTE, "deploy"))
            return;
        if (!BalanceApplyAttributeMultiplier(watch, DEPLOY_ATTRIBUTE, "deploy", DEPLOY_TIME_SCALE))
            return;
        if (index == -1)
            g_Watches.Push(reference);

        g_LastWatch[client] = reference;
        return;
    }
    g_LastWatch[client] = INVALID_ENT_REFERENCE;
}

public void BalanceOnLoadoutItem(int client, int watch)
{
    if (TF2_GetPlayerClass(client) == TFClass_Spy && IsValidEntity(watch)
        && HasEntProp(watch, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(watch, Prop_Send, "m_iItemDefinitionIndex") == DEAD_RINGER_INDEX)
    {
        char deploy[24];
        BalanceFormatPercentChange(deploy, sizeof(deploy), DEPLOY_TIME_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Dead Ringer: %s deploy time.", deploy);
    }
}
