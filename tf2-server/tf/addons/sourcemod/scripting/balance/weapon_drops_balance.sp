#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

public Plugin myinfo =
{
    name = "Dropped Weapons Balance",
    author = "TF2 balance mod",
    description = "Remove dropped weapons so balanced weapons cannot change hands",
    version = "1.0"
};

public void OnPluginStart()
{
    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "tf_dropped_weapon")) != -1)
        RemoveEntity(entity);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_dropped_weapon"))
        SDKHook(entity, SDKHook_SpawnPost, OnDroppedWeaponSpawned);
}

// RemoveEntity marks the entity for deletion, allowing TF2 to finish setting it up.
public void OnDroppedWeaponSpawned(int entity)
{
    RemoveEntity(entity);
}
