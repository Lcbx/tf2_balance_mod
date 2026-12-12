#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define VITA_SAW_INDEX 173
#define SPAWN_CHARGE 0.40
#define PRESERVE_ATTRIBUTE "ubercharge_preserved_on_spawn_max"

public Plugin myinfo =
{
    name = "Vita-Saw Balance",
    author = "TF2 balance mod",
    description = "Start with UberCharge and lose it when replacing the Vita-Saw",
    version = "1.0"
};

ArrayList g_VitaSaws;
bool g_HadVitaSaw[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_VitaSaws = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client) && IsPlayerAlive(client))
            RequestFrame(RefreshInventory, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_VitaSaws.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_HadVitaSaw[client] = false;
}

public void OnClientPutInServer(int client)
{
    g_HadVitaSaw[client] = false;
}

public void OnClientDisconnect(int client)
{
    g_HadVitaSaw[client] = false;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_VitaSaws.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_VitaSaws.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreDisabledAttribute(weapon, PRESERVE_ATTRIBUTE, "preserve");
    }
    BalanceAttributesShutdown();
}

bool IsVitaSaw(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_bonesaw")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == VITA_SAW_INDEX;
}

void SetMedigunCharge(int client, float charge)
{
    int medigun = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    char classname[64];
    if (BalanceWeaponClassname(medigun, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_medigun")
        && HasEntProp(medigun, Prop_Send, "m_flChargeLevel"))
        SetEntPropFloat(medigun, Prop_Send, "m_flChargeLevel", charge);
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(RefreshInventory, event.GetInt("userid"));
}

public void RefreshInventory(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    bool hasVitaSaw = BalanceIsClass(client, TFClass_Medic) && IsVitaSaw(weapon);
    if (g_HadVitaSaw[client] && !hasVitaSaw && BalanceIsClass(client, TFClass_Medic))
        SetMedigunCharge(client, 0.0);
    g_HadVitaSaw[client] = hasVitaSaw;

    for (int i = g_VitaSaws.Length - 1; i >= 0; i--)
    {
        int tracked = EntRefToEntIndex(g_VitaSaws.Get(i));
        if (tracked == INVALID_ENT_REFERENCE || !IsValidEntity(tracked))
            g_VitaSaws.Erase(i);
    }
    if (!hasVitaSaw)
        return;
    int reference = EntIndexToEntRef(weapon);
    if (g_VitaSaws.FindValue(reference) == -1
        && BalanceDisableAttribute(weapon, PRESERVE_ATTRIBUTE, "preserve"))
        g_VitaSaws.Push(reference);
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplySpawnCharge, event.GetInt("userid"));
}

public void ApplySpawnCharge(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client)
        || !BalanceIsClass(client, TFClass_Medic)
        || !IsVitaSaw(GetPlayerWeaponSlot(client, TFWeaponSlot_Melee)))
        return;
    SetMedigunCharge(client, SPAWN_CHARGE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Medic) && IsVitaSaw(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Vita-Saw: spawn with %d%% UberCharge instead of preserving it with organs; replacing the Vita-Saw empties your charge.",
            RoundToNearest(SPAWN_CHARGE * 100.0));
}
