#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_common.spinc"

#define BASE_JUMPER_INDEX 1101
#define SPEED_SCALE 1.10
#define SPEED_ATTRIBUTE "move speed bonus"

public Plugin myinfo =
{
    name = "B.A.S.E. Jumper Balance",
    author = "TF2 balance mod",
    description = "The B.A.S.E. Jumper increases movement speed",
    version = "1.0"
};

ArrayList g_Jumpers;

public void OnPluginStart()
{
    g_Jumpers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client) && IsPlayerAlive(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Jumpers.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Jumpers.Length; i++)
    {
        int jumper = EntRefToEntIndex(g_Jumpers.Get(i));
        if (jumper == INVALID_ENT_REFERENCE || !IsValidEntity(jumper))
            continue;
        int owner = GetEntPropEnt(jumper, Prop_Send, "m_hOwnerEntity");
        bool equipped = owner > 0 && owner <= MaxClients && IsClientInGame(owner)
            && (GetPlayerWeaponSlot(owner, TFWeaponSlot_Primary) == jumper
                || GetPlayerWeaponSlot(owner, TFWeaponSlot_Secondary) == jumper);
        if (BalanceRestoreAttribute(jumper, SPEED_ATTRIBUTE, "speed"))
        {
            if (equipped)
                AdjustCachedSpeed(owner, 1.0 / SPEED_SCALE);
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsBaseJumper(int item)
{
    return item > MaxClients && IsValidEntity(item)
        && HasEntProp(item, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(item, Prop_Send, "m_iItemDefinitionIndex") == BASE_JUMPER_INDEX;
}

void AdjustCachedSpeed(int client, float scale)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * scale);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;
    TFClassType class = TF2_GetPlayerClass(client);
    if (class != TFClass_Soldier && class != TFClass_DemoMan)
        return;

    int jumper = GetPlayerWeaponSlot(client, class == TFClass_Soldier ? TFWeaponSlot_Secondary : TFWeaponSlot_Primary);
    if (!IsBaseJumper(jumper))
        return;
    BalancePruneEntityRefs(g_Jumpers);

    int reference = EntIndexToEntRef(jumper);
    if (g_Jumpers.FindValue(reference) != -1)
        return;
    if (BalanceApplyAttributeMultiplier(jumper, SPEED_ATTRIBUTE, "speed", SPEED_SCALE))
    {
        g_Jumpers.Push(reference);
        AdjustCachedSpeed(client, SPEED_SCALE);
    }
}

public void BalanceOnLoadoutItem(int client, int item)
{
    if (IsBaseJumper(item))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 B.A.S.E. Jumper: %s movement speed.", speed);
    }
}
