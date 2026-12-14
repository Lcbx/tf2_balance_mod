#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define WINGER_INDEX 449

public Plugin myinfo =
{
    name = "Winger Balance",
    author = "TF2 balance mod",
    description = "Prevent fall damage while the Winger is equipped",
    version = "1.0"
};

public void OnPluginStart()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
}

bool IsWinger(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_handgun_scout_secondary")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == WINGER_INDEX;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damageType)
{
    if ((damageType & DMG_FALL) != 0 && BalanceIsClass(victim, TFClass_Scout)
        && IsWinger(GetPlayerWeaponSlot(victim, TFWeaponSlot_Secondary)))
        return Plugin_Handled;
    return Plugin_Continue;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsWinger(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Winger: no fall damage while equipped.");
}
