#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_attributes.spinc"

#define DAMAGE_SCALE (0.75)
#define AMMO_SCALE (14.0 / 25.0)
#define CHARGE_RATE_SCALE (1.25)
#define INTERVAL_SCALE (1.0 / 1.25)

public Plugin myinfo =
{
    name = "Sniper Rifle Balance",
    author = "TF2 balance mod",
    description = "Sniper rifle has less ammo & dmg, fires and charges faster, has tracers",
    version = "1.0"
};

ArrayList g_Rifles;

public void OnPluginStart()
{
    BalanceInitAmmoLimit();
    g_Rifles = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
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

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsRifle(weapon))
        return;

    char damage[24], ammo[24], rate[24], charge[24];
    BalanceFormatPercentChange(damage, sizeof(damage), DAMAGE_SCALE);
    BalanceFormatPercentChange(ammo, sizeof(ammo), AMMO_SCALE);
    BalanceFormatPercentChange(rate, sizeof(rate), 1.0 / INTERVAL_SCALE);
    BalanceFormatPercentChange(charge, sizeof(charge), CHARGE_RATE_SCALE);
    PrintToChat(client, "\x04[Balance]\x01 Sniper Rifle: %s damage, %s max ammo, %s firing rate, %s charge rate; shots leave tracers.", damage, ammo, rate, charge);
}

void RestoreRifle(int weapon)
{
    BalanceRestoreAttribute(weapon, "damage penalty", "damage");
    BalanceRestoreAttribute(weapon, "maxammo primary reduced", "ammo");
    BalanceRestoreAttribute(weapon, "faster reload rate", "reload");
    BalanceRestoreAttribute(weapon, "SRifle Charge rate increased", "charge");
    BalanceRestoreAttribute(weapon, "sniper fires tracer", "tracer");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsRifle(weapon))
        return;
    BalancePruneEntityRefs(g_Rifles);

    int reference = EntIndexToEntRef(weapon);
    if (g_Rifles.FindValue(reference) == -1)
        g_Rifles.Push(reference);
    else
        RestoreRifle(weapon);

    BalanceApplyAttributeMultiplier(weapon, "damage penalty", "damage", DAMAGE_SCALE);
    BalanceApplyWeaponAmmoMultiplier(client, weapon, "maxammo primary reduced", AMMO_SCALE);
    RequestFrame(ClampPrimaryAmmo, userid);
    BalanceApplyAttributeMultiplier(weapon, "faster reload rate", "reload", INTERVAL_SCALE);
    BalanceApplyAttributeMultiplier(weapon, "SRifle Charge rate increased", "charge", CHARGE_RATE_SCALE);
    BalanceSetAttribute(weapon, "sniper fires tracer", "tracer", 1.0);
}

// Let the stock-melee plugin apply its wearer bonus before calculating the cap.
public void ClampPrimaryAmmo(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsRifle(weapon))
        return;
    BalanceClampPrimaryAmmo(client);
}
