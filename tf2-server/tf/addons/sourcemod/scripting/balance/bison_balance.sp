#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define BISON_INDEX 442
#define PROJECTILE_SPEED_SCALE 1.7

public Plugin myinfo =
{
    name = "Righteous Bison Balance",
    author = "TF2 balance mod",
    description = "Increase the Righteous Bison's projectile speed",
    version = "1.0"
};

bool IsBison(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_raygun")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == BISON_INDEX;
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_projectile_energy_ring"))
        SDKHook(entity, SDKHook_SpawnPost, OnProjectileSpawned);
}

public void OnProjectileSpawned(int entity)
{
    // TF2 can call Spawn twice for energy rings; boost each projectile once.
    SDKUnhook(entity, SDKHook_SpawnPost, OnProjectileSpawned);
    RequestFrame(BoostProjectile, EntIndexToEntRef(entity));
}

public void BoostProjectile(any reference)
{
    int projectile = EntRefToEntIndex(reference);
    if (projectile == INVALID_ENT_REFERENCE || !HasEntProp(projectile, Prop_Send, "m_hLauncher"))
        return;
    int weapon = GetEntPropEnt(projectile, Prop_Send, "m_hLauncher");
    if (!IsBison(weapon))
        return;

    float velocity[3];
    GetEntPropVector(projectile, Prop_Data, "m_vecAbsVelocity", velocity);
    ScaleVector(velocity, PROJECTILE_SPEED_SCALE);
    TeleportEntity(projectile, NULL_VECTOR, NULL_VECTOR, velocity);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Soldier) && IsBison(weapon))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), PROJECTILE_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Righteous Bison: %s projectile speed.", speed);
    }
}
