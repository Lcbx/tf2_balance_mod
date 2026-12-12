#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define HEALTH_PER_SECOND 10

public Plugin myinfo =
{
    name = "Wrangler Balance",
    author = "TF2 balance mod",
    description = "The Wrangler drains health while active",
    version = "1.0"
};

float g_NextDrain[MAXPLAYERS + 1];

public void OnMapStart()
{
    for (int client = 1; client <= MaxClients; client++)
        g_NextDrain[client] = 0.0;
}

public void OnClientDisconnect(int client)
{
    g_NextDrain[client] = 0.0;
}

bool IsWrangler(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_laser_pointer");
}

public void OnGameFrame()
{
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client)
            || !IsWrangler(GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon")))
        {
            g_NextDrain[client] = 0.0;
            continue;
        }

        if (g_NextDrain[client] == 0.0)
            g_NextDrain[client] = now + 1.0;
        else if (now >= g_NextDrain[client])
        {
            int health = GetClientHealth(client);
            if (health > 1)
                SetEntityHealth(client, health > HEALTH_PER_SECOND ? health - HEALTH_PER_SECOND : 1);
            g_NextDrain[client] = now + 1.0;
        }
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsWrangler(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Wrangler: loses %d health per second while active (minimum 1 health).", HEALTH_PER_SECOND);
}
