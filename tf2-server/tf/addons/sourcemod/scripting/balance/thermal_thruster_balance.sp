#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define THRUSTER_INDEX 1179
#define HOLSTER_ATTRIBUTE "holster_anim_time"
// A positive value still runs StartHolsterAnim, which disables the pack.
#define HOLSTER_SECONDS 0.01
#define NORMAL_DEPLOY_SECONDS 0.5

public Plugin myinfo =
{
    name = "Thermal Thruster Balance",
    author = "TF2 balance mod",
    description = "Remove the Thermal Thruster's extra deploy and holster delays",
    version = "1.0"
};

ArrayList g_Thrusters;
ConVar g_ToggleDuration;
float g_OriginalToggleDuration;

public void OnPluginStart()
{
    g_Thrusters = new ArrayList();
    // This replicated game cvar governs the rocket pack's activation transition.
    g_ToggleDuration = FindConVar("tf_rocketpack_toggle_duration");
    if (g_ToggleDuration == null)
        SetFailState("Could not find tf_rocketpack_toggle_duration");
    g_OriginalToggleDuration = g_ToggleDuration.FloatValue;
    g_ToggleDuration.FloatValue = NORMAL_DEPLOY_SECONDS;

    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Thrusters.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Thrusters.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Thrusters.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, HOLSTER_ATTRIBUTE, "holster");
    }
    BalanceAttributesShutdown();
    if (g_ToggleDuration != null && g_ToggleDuration.FloatValue == NORMAL_DEPLOY_SECONDS)
        g_ToggleDuration.FloatValue = g_OriginalToggleDuration;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsThruster(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_rocketpack")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == THRUSTER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsThruster(weapon))
        return;
    BalancePruneEntityRefs(g_Thrusters);

    int reference = EntIndexToEntRef(weapon);
    if (g_Thrusters.FindValue(reference) == -1)
        g_Thrusters.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, HOLSTER_ATTRIBUTE, "holster"))
        return;

    BalanceSetAttribute(weapon, HOLSTER_ATTRIBUTE, "holster", HOLSTER_SECONDS);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsThruster(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Thermal Thruster: extra deploy and holster delays removed.");
}
