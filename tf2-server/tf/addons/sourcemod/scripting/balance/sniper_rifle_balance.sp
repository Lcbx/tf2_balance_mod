#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_attributes.spinc"

#define DAMAGE_SCALE (0.75)
#define INTERVAL_SCALE (1.0 / 1.3)
#define AMMO_SCALE (14.0 / 25.0)

public Plugin myinfo =
{
    name = "Sniper Rifle Balance",
    author = "TF2 balance mod",
    description = "Sniper rifle has less ammo & dmg, fires faster",
    version = "1.0"
};

ArrayList g_Rifles;

public void OnPluginStart()
{
    g_Rifles = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    BalanceHookConnectedClients();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Rifles.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Rifles.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Rifles.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreRifle(weapon);
    }

    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsRifle(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname)))
        return false;
    return StrEqual(classname, "tf_weapon_sniperrifle")
        || StrEqual(classname, "tf_weapon_sniperrifle_decap")
        || StrEqual(classname, "tf_weapon_sniperrifle_classic");
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsRifle(weapon))
        return;

    char damage[24], rate[24], ammo[24];
    BalanceFormatPercentChange(damage, sizeof(damage), DAMAGE_SCALE);
    BalanceFormatPercentChange(rate, sizeof(rate), 1.0 / INTERVAL_SCALE);
    BalanceFormatPercentChange(ammo, sizeof(ammo), AMMO_SCALE);
    PrintToChat(client, "\x04[Balance]\x01 Sniper Rifle: %s damage, %s firing rate, %s max primary ammo.", damage, rate, ammo);
}

void RestoreRifle(int weapon)
{
    BalanceRestoreAttribute(weapon, "damage penalty", "damage");
    BalanceRestoreAttribute(weapon, "faster reload rate", "reload");
    BalanceRestoreAttribute(weapon, "maxammo primary reduced", "ammo");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsRifle(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Rifles.FindValue(reference) == -1)
        g_Rifles.Push(reference);
    else
        RestoreRifle(weapon);

    BalanceApplyAttributeMultiplier(weapon, "damage penalty", "damage", DAMAGE_SCALE);
    BalanceApplyAttributeMultiplier(weapon, "faster reload rate", "reload", INTERVAL_SCALE);
    BalanceApplyWeaponAmmoMultiplier(client, weapon, "maxammo primary reduced", AMMO_SCALE);
}
