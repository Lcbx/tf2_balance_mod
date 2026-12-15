#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define DECAPITATE_ATTRIBUTE "decapitate type"
#define HIT_BOOST_ATTRIBUTE "speed_boost_on_hit"
#define HIT_BOOST_SECONDS 3.0

public Plugin myinfo =
{
    name = "Eyelander Balance",
    author = "TF2 balance mod",
    description = "Replace Eyelander head collection with speed on hit",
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
        bool decapitateRestored = BalanceRestoreDisabledAttribute(weapon, DECAPITATE_ATTRIBUTE, "decapitate");
        BalanceRestoreAttribute(weapon, HIT_BOOST_ATTRIBUTE, "hit_boost");
        if (decapitateRestored)
            RecalculateSpeed(client);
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

// These conditions cause TF2 to recalculate speed on both addition and removal.
// Preserve any existing condition and its duration by using one that is absent.
void RecalculateSpeed(int client)
{
    if (!BalanceIsClass(client, TFClass_DemoMan) || !IsPlayerAlive(client))
        return;
    TFCond condition = TFCond_SpeedBuffAlly;
    if (TF2_IsPlayerInCondition(client, condition))
        condition = TFCond_DisguisedAsDispenser;
    if (TF2_IsPlayerInCondition(client, condition))
    {
        LogError("Could not recalculate speed for client %d: both refresh conditions are active", client);
        return;
    }
    TF2_AddCondition(client, condition);
    TF2_RemoveCondition(client, condition);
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
    if (g_Swords.FindValue(reference) != -1)
    {
        bool decapitateRestored = BalanceRestoreDisabledAttribute(weapon, DECAPITATE_ATTRIBUTE, "decapitate");
        bool boostRestored = BalanceRestoreAttribute(weapon, HIT_BOOST_ATTRIBUTE, "hit_boost");
        if (decapitateRestored)
            RecalculateSpeed(client);
        if (!decapitateRestored || !boostRestored)
            return;
    }
    else
        g_Swords.Push(reference);

    if (BalanceDisableAttribute(weapon, DECAPITATE_ATTRIBUTE, "decapitate"))
    {
        BalanceSetAttribute(weapon, HIT_BOOST_ATTRIBUTE, "hit_boost", HIT_BOOST_SECONDS);
        RecalculateSpeed(client);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_DemoMan) && IsEyelander(weapon))
    {
        PrintToChat(client, "\x04[Balance]\x01 Eyelander: no head bonuses; speed boost for %.0f seconds on hit.", HIT_BOOST_SECONDS);
    }
}
