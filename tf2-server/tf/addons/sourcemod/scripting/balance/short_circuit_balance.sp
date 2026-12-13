#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include "balance_common.spinc"

#define SHORT_CIRCUIT_INDEX 528
#define METAL_AMMO_INDEX 3
#define ORB_COST 120
#define VANILLA_ORB_COST 65

public Plugin myinfo =
{
    name = "Short Circuit Balance",
    author = "TF2 balance mod",
    description = "The Short Circuit energy ball costs 120 metal",
    version = "2.0"
};

int g_Weapon[MAXPLAYERS + 1];
int g_MetalBefore[MAXPLAYERS + 1];
float g_PreviousCooldown[MAXPLAYERS + 1];
float g_SuppressedUntil[MAXPLAYERS + 1];
bool g_Suppressed[MAXPLAYERS + 1];

public void OnPluginStart()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            HookClient(client);
}

public void OnClientPutInServer(int client)
{
    HookClient(client);
}

void HookClient(int client)
{
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    SDKHook(client, SDKHook_PostThink, OnPostThink);
    SDKHook(client, SDKHook_PostThinkPost, OnPostThinkPost);
}

bool IsShortCircuit(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_mechanical_arm")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHORT_CIRCUIT_INDEX;
}

// ItemPostFrame runs between these hooks. The engine hard-codes the orb's
// 65-metal cost, so prevent unaffordable attacks and charge the remainder only
// after the engine has actually consumed the original cost.
public void OnPostThink(int client)
{
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    if (!IsPlayerAlive(client) || (GetClientButtons(client) & IN_ATTACK2) == 0)
        return;

    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (!IsShortCircuit(weapon))
        return;

    float cooldown = GetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack");
    if (cooldown > GetGameTime())
        return;

    g_Weapon[client] = EntIndexToEntRef(weapon);
    g_MetalBefore[client] = GetEntProp(client, Prop_Send, "m_iAmmo", _, METAL_AMMO_INDEX);
    g_PreviousCooldown[client] = cooldown;
    g_Suppressed[client] = g_MetalBefore[client] < ORB_COST;
    if (g_Suppressed[client])
    {
        g_SuppressedUntil[client] = GetGameTime() + 0.1;
        SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", g_SuppressedUntil[client]);
    }
}

public void OnPostThinkPost(int client)
{
    int weapon = EntRefToEntIndex(g_Weapon[client]);
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
        return;

    float cooldown = GetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack");
    if (g_Suppressed[client])
    {
        if (cooldown == g_SuppressedUntil[client])
            SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", g_PreviousCooldown[client]);
        return;
    }

    int metal = GetEntProp(client, Prop_Send, "m_iAmmo", _, METAL_AMMO_INDEX);
    if (cooldown > g_PreviousCooldown[client] && g_MetalBefore[client] - metal >= VANILLA_ORB_COST)
    {
        metal -= ORB_COST - VANILLA_ORB_COST;
        SetEntProp(client, Prop_Send, "m_iAmmo", metal > 0 ? metal : 0, _, METAL_AMMO_INDEX);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsShortCircuit(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Short Circuit: energy balls cost %d metal.", ORB_COST);
}
