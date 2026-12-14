#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define FIRE_ATTRIBUTE "fire rate penalty"
#define FIRE_DELAY_SCALE 1.30

public Plugin myinfo =
{
    name = "Ubersaw Balance",
    author = "TF2 balance mod",
    description = "Increase the Ubersaw's swing speed penalty to 30%",
    version = "1.0"
};

ArrayList g_Ubersaws;

public void OnPluginStart()
{
    g_Ubersaws = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Ubersaws.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Ubersaws.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Ubersaws.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsUbersaw(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_bonesaw"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 37 || item == 1003;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Medic) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsUbersaw(weapon))
        return;
    BalancePruneEntityRefs(g_Ubersaws);

    int reference = EntIndexToEntRef(weapon);
    if (g_Ubersaws.FindValue(reference) == -1)
        g_Ubersaws.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire"))
        return;

    BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", FIRE_DELAY_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Medic) && IsUbersaw(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Ubersaw: 30%% slower swing speed.");
}
