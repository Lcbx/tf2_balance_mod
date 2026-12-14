#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_jar_resupply.spinc"

#define JARATE_SPEED_SCALE 0.95
#define SPEED_ATTRIBUTE "move speed penalty"

public Plugin myinfo =
{
    name = "Jarate Balance",
    author = "TF2 balance mod",
    description = "Reduce movement speed and prevent Jarate refills at resupply cabinets",
    version = "1.0"
};

ArrayList g_Jars;

public void OnPluginStart()
{
    BalanceJarResupplyStart();
    g_Jars = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Jars.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Jars.Length; i++)
    {
        int jar = EntRefToEntIndex(g_Jars.Get(i));
        if (jar == INVALID_ENT_REFERENCE || !IsValidEntity(jar))
            continue;
        int client = GetEntPropEnt(jar, Prop_Send, "m_hOwnerEntity");
        if (BalanceRestoreAttribute(jar, SPEED_ATTRIBUTE, "speed"))
            AdjustSpeed(client, jar, 1.0 / JARATE_SPEED_SCALE);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsJarate(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_jar"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 58 || item == 1083 || item == 1105;
}

bool BalanceIsResupplyProtectedJar(int weapon)
{
    return IsJarate(weapon);
}

// Attribute changes do not immediately update the player's cached speed.
void AdjustSpeed(int client, int jar, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client)
        || GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary) != jar)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int jar = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsJarate(jar))
        return;

    BalancePruneEntityRefs(g_Jars);
    int reference = EntIndexToEntRef(jar);
    int index = g_Jars.FindValue(reference);
    if (index != -1)
    {
        if (!BalanceRestoreAttribute(jar, SPEED_ATTRIBUTE, "speed"))
            return;
        g_Jars.Erase(index);
        AdjustSpeed(client, jar, 1.0 / JARATE_SPEED_SCALE);
    }
    if (BalanceApplyAttributeMultiplier(jar, SPEED_ATTRIBUTE, "speed", JARATE_SPEED_SCALE))
    {
        g_Jars.Push(reference);
        AdjustSpeed(client, jar, JARATE_SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsJarate(weapon))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), JARATE_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Jarate: %s movement speed while equipped; does not refill at resupply cabinets.", speed);
    }
}
