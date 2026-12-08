#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>

public Plugin myinfo =
{
    name = "Huntsman Balance",
    author = "TF2 balance mod",
    description = "Huntsman arrows travel 15% faster",
    version = "1.0"
};

public void OnPluginStart()
{
    RegConsoleCmd("sm_balance", Command_Balance);
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            OnClientPutInServer(client);
    }
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitch);
}

bool IsHuntsman(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;
    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "tf_weapon_compound_bow");
}

public void OnWeaponSwitch(int client, int weapon)
{
    if (IsHuntsman(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Huntsman: +15%% arrow projectile speed.");
}

public Action Command_Balance(int client, int args)
{
    if (client > 0)
        PrintToChat(client, "\x04[Balance]\x01 Huntsman: +15%% arrow projectile speed.");
    return Plugin_Handled;
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_projectile_arrow"))
        SDKHook(entity, SDKHook_SpawnPost, OnArrowSpawned);
}

public void OnArrowSpawned(int entity)
{
    RequestFrame(BoostArrow, EntIndexToEntRef(entity));
}

public void BoostArrow(any reference)
{
    int arrow = EntRefToEntIndex(reference);
    if (arrow == INVALID_ENT_REFERENCE || !HasEntProp(arrow, Prop_Send, "m_hLauncher"))
        return;
    int weapon = GetEntPropEnt(arrow, Prop_Send, "m_hLauncher");
    if (!IsHuntsman(weapon))
        return;
    float velocity[3];
    GetEntPropVector(arrow, Prop_Data, "m_vecAbsVelocity", velocity);
    ScaleVector(velocity, 1.15);
    TeleportEntity(arrow, NULL_VECTOR, NULL_VECTOR, velocity);
}
