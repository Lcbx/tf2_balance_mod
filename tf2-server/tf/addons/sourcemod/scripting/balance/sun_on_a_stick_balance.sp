#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define SUN_ON_A_STICK_INDEX 349
#define HITS_TO_IGNITE 3
#define IGNITE_DURATION 10.0

public Plugin myinfo =
{
    name = "Sun-on-a-Stick Balance",
    author = "TF2 balance mod",
    description = "Ignite enemies on every third Sun-on-a-Stick hit",
    version = "1.0"
};

// Store entity references and hit counts together, so targets and owners do
// not have separate counters and recycled entity indexes start fresh.
ArrayList g_Weapons;

public void OnPluginStart()
{
    g_Weapons = new ArrayList(2);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);
}

public void OnMapStart()
{
    g_Weapons.Clear();
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

bool IsSunOnAStick(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_bat")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SUN_ON_A_STICK_INDEX;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage,
    int damageType, int weapon, const float damageForce[3], const float damagePosition[3])
{
    if (inflictor != attacker || damage <= 0.0 || (damageType & DMG_CLUB) == 0
        || (damageType & DMG_BURN) != 0
        || victim <= 0 || victim > MaxClients || !IsClientInGame(victim)
        || attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || !IsPlayerAlive(attacker) || attacker == victim
        || GetClientTeam(attacker) == GetClientTeam(victim)
        || !IsSunOnAStick(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    int index = g_Weapons.FindValue(reference, 0);
    if (index == -1)
    {
        // Prune destroyed weapons when a new one is first encountered.
        for (int i = g_Weapons.Length - 1; i >= 0; i--)
            if (EntRefToEntIndex(g_Weapons.Get(i, 0)) == INVALID_ENT_REFERENCE)
                g_Weapons.Erase(i);
        int entry[2];
        entry[0] = reference;
        index = g_Weapons.PushArray(entry);
    }

    int count = g_Weapons.Get(index, 1) + 1;
    if (count >= HITS_TO_IGNITE)
    {
        count = 0;
        if (IsPlayerAlive(victim))
            TF2_IgnitePlayer(victim, attacker, IGNITE_DURATION);
    }
    g_Weapons.Set(index, count, 1);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsSunOnAStick(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Sun-on-a-Stick: every %d enemy hits ignite the victim.", HITS_TO_IGNITE);
}
