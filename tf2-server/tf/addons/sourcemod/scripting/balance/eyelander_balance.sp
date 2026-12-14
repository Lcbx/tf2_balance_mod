#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define EYELANDER_SPEED_SCALE 0.95
#define SPEED_ATTRIBUTE "mult_player_movespeed_active"

public Plugin myinfo =
{
    name = "Eyelander Balance",
    author = "TF2 balance mod",
    description = "Reduce movement speed while the Eyelander is active",
    version = "1.0"
};

ArrayList g_Swords;

public void OnPluginStart()
{
    g_Swords = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Swords.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Swords.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Swords.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;
        int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
        if (BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
            AdjustActiveSpeed(client, weapon, 1.0 / EYELANDER_SPEED_SCALE);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsEyelander(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_sword"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    // Eyelander, Headtaker, Nessie's Nine Iron and Festive Eyelander.
    return item == 132 || item == 266 || item == 482 || item == 1082;
}

// Attribute changes do not themselves recalculate the player's cached speed.
void AdjustActiveSpeed(int client, int weapon, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_DemoMan) || !IsPlayerAlive(client)
        || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_DemoMan) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsEyelander(weapon))
        return;

    BalancePruneEntityRefs(g_Swords);
    int reference = EntIndexToEntRef(weapon);
    int index = g_Swords.FindValue(reference);
    if (index != -1)
    {
        if (!BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
            return;
        g_Swords.Erase(index);
        AdjustActiveSpeed(client, weapon, 1.0 / EYELANDER_SPEED_SCALE);
    }
    if (BalanceApplyAttributeMultiplier(weapon, SPEED_ATTRIBUTE, "speed", EYELANDER_SPEED_SCALE))
    {
        g_Swords.Push(reference);
        AdjustActiveSpeed(client, weapon, EYELANDER_SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_DemoMan) && IsEyelander(weapon))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), EYELANDER_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Eyelander: %s movement speed while active.", speed);
    }
}
