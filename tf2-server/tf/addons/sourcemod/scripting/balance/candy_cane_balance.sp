#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define CANDY_CANE_INDEX 317
#define BLAST_ATTRIBUTE "dmg taken from blast increased"
#define SPEED_ATTRIBUTE "move speed penalty"
#define SPEED_SCALE 0.93

public Plugin myinfo =
{
    name = "Candy Cane Balance",
    author = "TF2 balance mod",
    description = "Replace explosive vulnerability with reduced movement speed",
    version = "1.0"
};

ArrayList g_Canes;
ArrayList g_SpeedCanes;

public void OnPluginStart()
{
    g_Canes = new ArrayList();
    g_SpeedCanes = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Canes.Clear();
    g_SpeedCanes.Clear();
}

// Updating a weapon attribute does not immediately recalculate cached speed.
void AdjustSpeed(int client, int weapon, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client)
        || GetPlayerWeaponSlot(client, TFWeaponSlot_Melee) != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Canes.Length; i++)
    {
        int reference = g_Canes.Get(i);
        int weapon = EntRefToEntIndex(reference);
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;
        int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
        BalanceRestoreAttribute(weapon, BLAST_ATTRIBUTE, "blast");
        if (BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed")
            && g_SpeedCanes.FindValue(reference) != -1)
            AdjustSpeed(client, weapon, 1.0 / SPEED_SCALE);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsCandyCane(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_bat")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == CANDY_CANE_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsCandyCane(weapon))
        return;

    BalancePruneEntityRefs(g_Canes);
    BalancePruneEntityRefs(g_SpeedCanes);
    int reference = EntIndexToEntRef(weapon);
    if (g_Canes.FindValue(reference) == -1)
        g_Canes.Push(reference);
    else
    {
        bool blastRestored = BalanceRestoreAttribute(weapon, BLAST_ATTRIBUTE, "blast");
        bool speedRestored = BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed");
        int index = g_SpeedCanes.FindValue(reference);
        if (speedRestored && index != -1)
        {
            g_SpeedCanes.Erase(index);
            AdjustSpeed(client, weapon, 1.0 / SPEED_SCALE);
        }
        if (!blastRestored || !speedRestored)
            return;
    }

    BalanceSetAttribute(weapon, BLAST_ATTRIBUTE, "blast", 1.0);
    if (BalanceApplyAttributeMultiplier(weapon, SPEED_ATTRIBUTE, "speed", SPEED_SCALE))
    {
        g_SpeedCanes.Push(reference);
        AdjustSpeed(client, weapon, SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsCandyCane(weapon))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Candy Cane: no explosive damage vulnerability; %s movement speed while equipped.", speed);
    }
}
