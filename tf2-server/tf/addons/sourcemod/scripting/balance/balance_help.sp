#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>

public Plugin myinfo =
{
    name = "Balance Help",
    author = "TF2 balance mod",
    description = "Show balance changes relevant to the player's class",
    version = "1.0"
};

public void OnPluginStart()
{
    RegConsoleCmd("sm_balance", Command_Balance);
}

public Action Command_Balance(int client, int args)
{
    if (client <= 0 || !IsClientInGame(client))
        return Plugin_Handled;

    switch (TF2_GetPlayerClass(client))
    {
        case TFClass_Scout: PrintToChat(client, "\x04[Balance]\x01 Scout has extra health; melee deploy penalties are removed.");
        case TFClass_Soldier: PrintToChat(client, "\x04[Balance]\x01 Melee deploy penalties are removed.");
        case TFClass_Pyro: PrintToChat(client, "\x04[Balance]\x01 Pyro has extra health; the Sharpened Volcano Fragment and melee deploy times are changed.");
        case TFClass_DemoMan: PrintToChat(client, "\x04[Balance]\x01 Demoman boots, Eyelander, Loch-n-Load, and melee deploy times are changed.");
        case TFClass_Heavy: PrintToChat(client, "\x04[Balance]\x01 Heavy has increased movement speed; melee deploy penalties are removed.");
        case TFClass_Engineer: PrintToChat(client, "\x04[Balance]\x01 Engineer has extra health; the Short Circuit, Wrangler, and melee deploy times are changed.");
        case TFClass_Medic: PrintToChat(client, "\x04[Balance]\x01 Melee deploy penalties are removed.");
        case TFClass_Sniper: PrintToChat(client, "\x04[Balance]\x01 Sniper has extra health; rifles, Huntsman, Razorback, and melee deploy times are changed.");
        case TFClass_Spy:
        {
            PrintToChat(client, "\x04[Balance]\x01 Spy has extra health; knives and sappers are changed.");
            PrintToChat(client, "\x04[Balance]\x01 Your Eternal Reward and Wanga Prick no longer increase cloak drain.");
            PrintToChat(client, "\x04[Balance]\x01 Invisibility Watch, Dead Ringer, Diamondback, and Enforcer are changed.");
        }
        default: PrintToChat(client, "\x04[Balance]\x01 Choose a class and use !balance again to see its changes.");
    }
    TFClassType playerClass = TF2_GetPlayerClass(client);
    if (playerClass != TFClass_Spy && playerClass != TFClass_Unknown)
    {
        PrintToChat(client, "\x04[Balance]\x01 Stock melee weapons and supported reskins increase primary reserve ammo.");
        if (playerClass == TFClass_Pyro)
            PrintToChat(client, "\x04[Balance]\x01 Pyro's stock melee weapons also increase jump height.");
    }
    PrintToChat(client, "\x04[Balance]\x01 Switch weapons for details. Dropped weapons are removed.");
    return Plugin_Handled;
}
