#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define BACKBURNER_INDEX 40
#define FESTIVE_BACKBURNER_INDEX 1146
#define AIRBLAST_COST_ATTRIBUTE "airblast cost increased"
#define AIRBLAST_COST_SCALE 2.0

public Plugin myinfo =
{
    name = "Backburner Balance",
    author = "TF2 balance mod",
    description = "Reduce the Backburner's airblast ammo cost penalty",
    version = "1.0"
};

ArrayList g_Backburners;

public void OnPluginStart()
{
    g_Backburners = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Backburners.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Backburners.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Backburners.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsBackburner(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_flamethrower")
        || !HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex"))
        return false;

    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == BACKBURNER_INDEX || item == FESTIVE_BACKBURNER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsBackburner(weapon))
        return;
    BalancePruneEntityRefs(g_Backburners);

    int reference = EntIndexToEntRef(weapon);
    if (g_Backburners.FindValue(reference) == -1)
        g_Backburners.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost"))
        return;

    BalanceSetAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost", AIRBLAST_COST_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsBackburner(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Backburner: +100%% airblast ammo cost.");
}
