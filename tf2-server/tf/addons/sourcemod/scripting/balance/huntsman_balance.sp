#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_attributes.spinc"

#define ARROW_SPEED_SCALE 1.15
#define AMMO_SCALE (9.0 / 12.0)

public Plugin myinfo =
{
    name = "Huntsman Balance",
    author = "TF2 balance mod",
    description = "Huntsman arrow speed, crit, and ammo changes",
    version = "1.0"
};

ArrayList g_Bows;

public void OnPluginStart()
{
    BalanceInitAmmoLimit();
    g_Bows = new ArrayList();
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
    g_Bows.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Bows.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Bows.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreAttribute(weapon, "crits_become_minicrits", "crits");
            BalanceRestoreAttribute(weapon, "maxammo primary reduced", "ammo");
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 0);
    if (!IsHuntsman(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Bows.FindValue(reference) == -1)
        g_Bows.Push(reference);
    else
    {
        bool restoredCrits = BalanceRestoreAttribute(weapon, "crits_become_minicrits", "crits");
        bool restoredAmmo = BalanceRestoreAttribute(weapon, "maxammo primary reduced", "ammo");
        if (!restoredCrits || !restoredAmmo)
            return;
    }

    if (!TF2_IsPlayerInCondition(client, TFCond_Kritzkrieged))
        BalanceSetAttribute(weapon, "crits_become_minicrits", "crits", 1.0);
    BalanceApplyWeaponAmmoMultiplier(client, weapon, "maxammo primary reduced", AMMO_SCALE);
    RequestFrame(ClampPrimaryAmmo, userid);
}

bool IsHuntsman(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_compound_bow");
}

void PrintHuntsmanBalance(int client)
{
    char speed[24], ammo[24];
    BalanceFormatPercentChange(speed, sizeof(speed), ARROW_SPEED_SCALE);
    BalanceFormatPercentChange(ammo, sizeof(ammo), AMMO_SCALE);
    PrintToChat(client, "\x04[Balance]\x01 Huntsman: %s arrow projectile speed; %s max arrows; crits become mini-crits except during Kritzkrieg.", speed, ammo);

}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsHuntsman(weapon))
        PrintHuntsmanBalance(client);
}

// Keep Kritzkrieg critical hits while retaining the bow's usual crit penalty.
public void TF2_OnConditionAdded(int client, TFCond condition)
{
    if (condition == TFCond_Kritzkrieged)
        UpdateCritPenalty(client, false);
}

public void TF2_OnConditionRemoved(int client, TFCond condition)
{
    if (condition == TFCond_Kritzkrieged)
        UpdateCritPenalty(client, true);
}

void UpdateCritPenalty(int client, bool enabled)
{
    if (!BalanceIsClass(client, TFClass_Sniper))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsHuntsman(weapon) || g_Bows.FindValue(EntIndexToEntRef(weapon)) == -1)
        return;
    if (enabled)
        BalanceSetAttribute(weapon, "crits_become_minicrits", "crits", 1.0);
    else
        BalanceRestoreAttribute(weapon, "crits_become_minicrits", "crits");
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
    ScaleVector(velocity, ARROW_SPEED_SCALE);
    TeleportEntity(arrow, NULL_VECTOR, NULL_VECTOR, velocity);
}

// Let the stock-melee plugin apply its wearer bonus before calculating the cap.
public void ClampPrimaryAmmo(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsHuntsman(weapon))
        return;
    BalanceClampPrimaryAmmo(client);
}
