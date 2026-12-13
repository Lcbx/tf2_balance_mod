#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define BUSHWACKA_INDEX 232
#define VULNERABILITY_ATTRIBUTE "dmg taken increased"
#define HEALTH_ATTRIBUTE "max health additive penalty"
#define HEALTH_PENALTY 15

public Plugin myinfo =
{
    name = "Bushwacka Balance",
    author = "TF2 balance mod",
    description = "Replace damage vulnerability with reduced maximum health",
    version = "1.0"
};

ArrayList g_Weapons;
bool g_HealthApplied[MAXPLAYERS + 1];
int g_LastWeapon[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Weapons = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Weapons.Clear();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_HealthApplied[client] = false;
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
    }
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        RemoveHealthPenalty(client);
    for (int i = 0; i < g_Weapons.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Weapons.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability");
    }
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    g_HealthApplied[client] = false;
    g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnClientDisconnect(int client)
{
    RemoveHealthPenalty(client);
    g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsBushwacka(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_club")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == BUSHWACKA_INDEX;
}

void RemoveHealthPenalty(int client)
{
    if (!g_HealthApplied[client] || !IsClientInGame(client))
        return;
    char code[256];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){p.RemoveCustomAttribute(\"%s\");self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
        client, HEALTH_ATTRIBUTE);
    if (BalanceAttributesRun(code))
        g_HealthApplied[client] = false;
    else
        LogError("Could not remove Bushwacka health penalty from client %d", client);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsBushwacka(weapon))
    {
        RemoveHealthPenalty(client);
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int reference = EntIndexToEntRef(weapon);
    if (g_Weapons.FindValue(reference) == -1)
        g_Weapons.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability"))
        return;
    if (!BalanceSetAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability", 1.0))
        return;

    // The Bushwacka only provides weapon attributes while active. Apply the
    // loadout health penalty to the wearer so it also works while holstered.
    char code[512];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){p.AddCustomAttribute(\"%s\",-%d.0,-1.0);if(%d){local max=p.GetMaxHealth();if(p.GetHealth()>max)p.SetHealth(max);}self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
        client, HEALTH_ATTRIBUTE, HEALTH_PENALTY, g_LastWeapon[client] != reference);
    if (!BalanceAttributesRun(code))
    {
        LogError("Could not apply Bushwacka health penalty to client %d", client);
        return;
    }
    g_HealthApplied[client] = true;
    g_LastWeapon[client] = reference;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsBushwacka(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Bushwacka: no damage vulnerability; -%d maximum health while equipped.", HEALTH_PENALTY);
}
