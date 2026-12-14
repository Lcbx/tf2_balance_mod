#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_common.spinc"

#define PRIMARY_AMMO_SCALE 1.50
// TF2 scales takeoff velocity; height varies with velocity squared.
#define PYRO_JUMP_VELOCITY_SCALE 1.07238053

public Plugin myinfo =
{
    name = "Stock Melee Balance",
    author = "TF2 balance mod",
    description = "Stock melee weapons grant primary ammo and Pyro jump height",
    version = "1.0"
};

ArrayList g_Melees;
int g_LastMelee[MAXPLAYERS + 1];

public void OnPluginStart()
{
    BalanceInitAmmoLimit();
    g_Melees = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        g_LastMelee[client] = INVALID_ENT_REFERENCE;
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Melees.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_LastMelee[client] = INVALID_ENT_REFERENCE;
}

public void OnClientDisconnect(int client)
{
    g_LastMelee[client] = INVALID_ENT_REFERENCE;
}

bool RestoreMelee(int melee)
{
    bool ammo = BalanceRestoreAttribute(melee, "maxammo primary increased", "stock_ammo");
    bool jump = BalanceRestoreAttribute(melee, "increased jump height from weapon", "stock_jump");
    return ammo && jump;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Melees.Length; i++)
    {
        int melee = EntRefToEntIndex(g_Melees.Get(i));
        if (melee != INVALID_ENT_REFERENCE && IsValidEntity(melee))
            RestoreMelee(melee);
    }
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_LastMelee[client] != INVALID_ENT_REFERENCE)
            BalanceClampPrimaryAmmo(client);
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
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    int melee = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    int previous = EntRefToEntIndex(g_LastMelee[client]);
    if (previous != INVALID_ENT_REFERENCE && IsValidEntity(previous) && !RestoreMelee(previous))
        return;
    g_LastMelee[client] = INVALID_ENT_REFERENCE;
    // Clamp on the following frame, after this and other inventory handlers finish.
    RequestFrame(ClampPrimaryAmmo, userid);
    if (!BalanceIsStockMelee(client, melee))
        return;
    BalancePruneEntityRefs(g_Melees);

    int reference = EntIndexToEntRef(melee);
    if (g_Melees.FindValue(reference) == -1)
        g_Melees.Push(reference);
    else if (previous != melee && !RestoreMelee(melee))
        return;

    if (!BalanceApplyAttributeMultiplier(melee, "maxammo primary increased", "stock_ammo", PRIMARY_AMMO_SCALE))
        return;
    g_LastMelee[client] = reference;
    if (TF2_GetPlayerClass(client) == TFClass_Pyro)
        BalanceApplyAttributeMultiplier(melee, "increased jump height from weapon", "stock_jump", PYRO_JUMP_VELOCITY_SCALE);
}

public void ClampPrimaryAmmo(any userid)
{
    BalanceClampPrimaryAmmo(GetClientOfUserId(userid));
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (!BalanceIsStockMelee(client, weapon) || weapon != GetPlayerWeaponSlot(client, TFWeaponSlot_Melee))
        return;
    char ammo[24];
    BalanceFormatPercentChange(ammo, sizeof(ammo), PRIMARY_AMMO_SCALE);
    if (TF2_GetPlayerClass(client) == TFClass_Pyro)
    {
        char jump[24];
        BalanceFormatPercentChange(jump, sizeof(jump), PYRO_JUMP_VELOCITY_SCALE * PYRO_JUMP_VELOCITY_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Stock melee: %s primary reserve ammo while equipped; %s jump height while active.", ammo, jump);
    }
    else
        PrintToChat(client, "\x04[Balance]\x01 Stock melee: %s primary reserve ammo while equipped.", ammo);
}
