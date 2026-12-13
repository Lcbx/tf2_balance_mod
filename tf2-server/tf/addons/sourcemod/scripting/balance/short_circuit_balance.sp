#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include "balance_common.spinc"

#define SHORT_CIRCUIT_INDEX 528
#define METAL_AMMO_INDEX 3
#define ORB_COST 120
#define VANILLA_ORB_COST 65
#define HEALTH_PENALTY 25
#define HEALTH_ATTRIBUTE "max health additive penalty"

public Plugin myinfo =
{
    name = "Short Circuit Balance",
    author = "TF2 balance mod",
    description = "Increase energy ball cost and reduce maximum health",
    version = "2.0"
};

int g_Weapon[MAXPLAYERS + 1];
ArrayList g_ShortCircuits;
int g_LastShortCircuit[MAXPLAYERS + 1];
int g_MetalBefore[MAXPLAYERS + 1];
float g_PreviousCooldown[MAXPLAYERS + 1];
float g_SuppressedUntil[MAXPLAYERS + 1];
bool g_Suppressed[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_ShortCircuits = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
        {
            HookClient(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_ShortCircuits.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_LastShortCircuit[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_ShortCircuits.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_ShortCircuits.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health");
    }
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    HookClient(client);
}

void HookClient(int client)
{
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    g_LastShortCircuit[client] = INVALID_ENT_REFERENCE;
    SDKHook(client, SDKHook_PostThink, OnPostThink);
    SDKHook(client, SDKHook_PostThinkPost, OnPostThinkPost);
}

public void OnClientDisconnect(int client)
{
    g_LastShortCircuit[client] = INVALID_ENT_REFERENCE;
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        g_LastShortCircuit[client] = INVALID_ENT_REFERENCE;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsShortCircuit(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_mechanical_arm")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHORT_CIRCUIT_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    for (int i = g_ShortCircuits.Length - 1; i >= 0; i--)
    {
        int tracked = EntRefToEntIndex(g_ShortCircuits.Get(i));
        if (tracked == INVALID_ENT_REFERENCE || !IsValidEntity(tracked))
            g_ShortCircuits.Erase(i);
    }

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!BalanceIsClass(client, TFClass_Engineer) || !IsShortCircuit(weapon))
    {
        g_LastShortCircuit[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int reference = EntIndexToEntRef(weapon);
    if (g_ShortCircuits.FindValue(reference) == -1)
        g_ShortCircuits.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health"))
        return;

    if (!BalanceSetAttribute(weapon, HEALTH_ATTRIBUTE, "health", float(-HEALTH_PENALTY)))
        return;

    // Clamp when the penalty is first equipped or after spawning, not on resupply.
    if (g_LastShortCircuit[client] != reference)
    {
        char code[384];
        Format(code, sizeof(code),
            "local p=EntIndexToHScript(%d);if(p!=null){local max=p.GetMaxHealth();if(p.GetHealth()>max)p.SetHealth(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
            client);
        if (!BalanceAttributesRun(code))
            LogError("Could not clamp health after applying the Short Circuit penalty to client %d", client);
        g_LastShortCircuit[client] = reference;
    }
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
        PrintToChat(client, "\x04[Balance]\x01 Short Circuit: -%d maximum health; energy balls cost %d metal.", HEALTH_PENALTY, ORB_COST);
}
