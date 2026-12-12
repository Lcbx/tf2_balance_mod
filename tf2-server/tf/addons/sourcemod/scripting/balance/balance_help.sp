#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <tf2_stocks>

#define MAX_LOADOUT_ITEMS 128

public Plugin myinfo =
{
    name = "Balance Help",
    author = "TF2 balance mod",
    description = "Show balance changes for the current loadout",
    version = "2.0"
};

GlobalForward g_ItemForward;
int g_UserId[MAXPLAYERS + 1];
int g_QueuedUserId[MAXPLAYERS + 1];
TFClassType g_Class[MAXPLAYERS + 1];
int g_ItemCount[MAXPLAYERS + 1];
int g_ItemDefinitions[MAXPLAYERS + 1][MAX_LOADOUT_ITEMS];

public void OnPluginStart()
{
    g_ItemForward = new GlobalForward("BalanceOnLoadoutItem", ET_Ignore, Param_Cell, Param_Cell);
    RegConsoleCmd("sm_balance", Command_Balance);
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client) && IsPlayerAlive(client))
            QueueLoadout(client);
}

public void OnMapStart()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        g_UserId[client] = 0;
        g_QueuedUserId[client] = 0;
    }
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client && IsClientInGame(client))
        QueueLoadout(client);
}

void QueueLoadout(int client)
{
    int userid = GetClientUserId(client);
    if (g_QueuedUserId[client] == userid)
        return;
    g_QueuedUserId[client] = userid;
    RequestFrame(WaitForInventory, userid);
}

// Let each balance plugin finish its inventory updates first.
public void WaitForInventory(any userid)
{
    if (GetClientOfUserId(userid))
        RequestFrame(ReportChangedLoadout, userid);
}

public void ReportChangedLoadout(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    g_QueuedUserId[client] = 0;
    if (!IsPlayerAlive(client))
        return;

    int items[MAX_LOADOUT_ITEMS];
    int definitions[MAX_LOADOUT_ITEMS];
    int count = CollectLoadout(client, items, definitions);
    SortIntegers(definitions, count, Sort_Ascending);
    TFClassType playerClass = TF2_GetPlayerClass(client);
    bool changed = g_UserId[client] != userid || g_Class[client] != playerClass
        || g_ItemCount[client] != count;
    for (int i = 0; i < count; i++)
    {
        if (g_ItemDefinitions[client][i] != definitions[i])
            changed = true;
        g_ItemDefinitions[client][i] = definitions[i];
    }
    g_UserId[client] = userid;
    g_Class[client] = playerClass;
    g_ItemCount[client] = count;
    if (changed)
        PrintLoadout(client, items, count);
}

public Action Command_Balance(int client, int args)
{
    if (client <= 0 || !IsClientInGame(client))
        return Plugin_Handled;
    if (!IsPlayerAlive(client))
    {
        PrintToChat(client, "\x04[Balance]\x01 Your loadout changes are shown when you spawn.");
        return Plugin_Handled;
    }
    int items[MAX_LOADOUT_ITEMS];
    int definitions[MAX_LOADOUT_ITEMS];
    int count = CollectLoadout(client, items, definitions);
    PrintLoadout(client, items, count);
    return Plugin_Handled;
}

void AddLoadoutItem(int entity, int items[MAX_LOADOUT_ITEMS], int definitions[MAX_LOADOUT_ITEMS], int &count)
{
    if (count >= MAX_LOADOUT_ITEMS || entity <= MaxClients || !IsValidEntity(entity)
        || !HasEntProp(entity, Prop_Send, "m_iItemDefinitionIndex"))
        return;
    for (int i = 0; i < count; i++)
        if (items[i] == entity)
            return;
    items[count] = entity;
    definitions[count++] = GetEntProp(entity, Prop_Send, "m_iItemDefinitionIndex");
}

int CollectLoadout(int client, int items[MAX_LOADOUT_ITEMS], int definitions[MAX_LOADOUT_ITEMS])
{
    int count = 0;
    int slots = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");
    for (int i = 0; i < slots; i++)
        AddLoadoutItem(GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i), items, definitions, count);

    // Watches and weapon wearables are not consistently present in m_hMyWeapons.
    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "tf_weapon_invis")) != -1)
        if (GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity") == client)
            AddLoadoutItem(entity, items, definitions, count);
    entity = -1;
    while ((entity = FindEntityByClassname(entity, "tf_wearable*")) != -1)
    {
        if (GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity") != client
            || !HasEntProp(entity, Prop_Send, "m_iItemDefinitionIndex"))
            continue;
        int definition = GetEntProp(entity, Prop_Send, "m_iItemDefinitionIndex");
        if (definition == 57 || definition == 231 || definition == 405 || definition == 608 || definition == 642)
            AddLoadoutItem(entity, items, definitions, count);
    }
    return count;
}

void PrintLoadout(int client, int items[MAX_LOADOUT_ITEMS], int count)
{
    PrintToChat(client, "\x04[Balance]\x01 Your current loadout:");
    TFClassType playerClass = TF2_GetPlayerClass(client);
    if (playerClass == TFClass_Scout || playerClass == TFClass_Engineer
        || playerClass == TFClass_Sniper || playerClass == TFClass_Spy || playerClass == TFClass_Pyro)
        PrintToChat(client, "\x04[Balance]\x01 Class: +15 base health.");
    else if (playerClass == TFClass_Heavy)
        PrintToChat(client, "\x04[Balance]\x01 Heavy: 240 base movement speed.");

    for (int i = 0; i < count; i++)
    {
        if (!IsValidEntity(items[i]))
            continue;
        Call_StartForward(g_ItemForward);
        Call_PushCell(client);
        Call_PushCell(items[i]);
        Call_Finish();
    }
    PrintToChat(client, "\x04[Balance]\x01 Type !balance to show these changes again.");
}
