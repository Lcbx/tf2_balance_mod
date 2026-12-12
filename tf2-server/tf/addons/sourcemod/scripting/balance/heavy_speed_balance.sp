#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_common.spinc"

// Heavy normally moves at 230 units/s; Soldier moves at 240 units/s.
#define HEAVY_BASE_SPEED 230.0
#define HEAVY_TARGET_SPEED 240.0
#define HEAVY_SPEED_SCALE (HEAVY_TARGET_SPEED / HEAVY_BASE_SPEED)
#define SPEED_ATTRIBUTE "move speed bonus"

public Plugin myinfo =
{
    name = "Heavy Speed Balance",
    author = "TF2 balance mod",
    description = "Heavy moves at Soldier's base speed",
    version = "1.0"
};

TFClassType g_LastClass[MAXPLAYERS + 1];

public void OnPluginStart()
{
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
        {
            g_LastClass[client] = TF2_GetPlayerClass(client);
            if (IsPlayerAlive(client))
                UpdateHeavySpeed(client);
        }
    }
}

public void OnClientPutInServer(int client)
{
    g_LastClass[client] = TFClass_Unknown;
}

public void OnClientDisconnect(int client)
{
    g_LastClass[client] = TFClass_Unknown;
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            RemoveHeavySpeed(client);
    }
    BalanceAttributesShutdown();
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyAfterSpawn, event.GetInt("userid"));
}

public void ApplyAfterSpawn(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    TFClassType playerClass = TF2_GetPlayerClass(client);
    if (!UpdateHeavySpeed(client))
        return;

    if (playerClass == TFClass_Heavy && playerClass != g_LastClass[client])
        PrintHeavyBalance(client);
    g_LastClass[client] = playerClass;
}

public void BalanceOnLoadoutClass(int client)
{
    if (BalanceIsClass(client, TFClass_Heavy))
        PrintHeavyBalance(client);
}

void PrintHeavyBalance(int client)
{
    char speed[24];
    BalanceFormatPercentChange(speed, sizeof(speed), HEAVY_SPEED_SCALE);
    PrintToChat(client, "\x04[Balance]\x01 Heavy: %s movement speed (%d base speed).", speed, RoundToNearest(HEAVY_TARGET_SPEED));
}

bool UpdateHeavySpeed(int client)
{
    if (TF2_GetPlayerClass(client) != TFClass_Heavy)
        return RemoveHeavySpeed(client);

    // Keep ownership in the player script scope so respawns and reloads do not
    // stack the bonus or replace another plugin's custom attribute.
    char code[1024];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){p.ValidateScriptScope();local s=p.GetScriptScope();local k=\"balance_heavy_speed\";local a=\"%s\";local v=p.GetCustomAttribute(a,-999.0);if((k in s && v==s[k]) || (!(k in s) && v == -999.0) || (k in s && v == -999.0)){p.AddCustomAttribute(a,%.8f,-1.0);local x=p.GetCustomAttribute(a,-999.0);if(x>%.8f-0.0001 && x<%.8f+0.0001){s[k]<-x;self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}",
        client, SPEED_ATTRIBUTE, HEAVY_SPEED_SCALE, HEAVY_SPEED_SCALE, HEAVY_SPEED_SCALE);
    if (!BalanceAttributesRun(code))
    {
        LogError("Could not apply Heavy speed bonus to client %d; the attribute may already be in use", client);
        return false;
    }
    return true;
}

bool RemoveHeavySpeed(int client)
{
    char code[1024];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){local s=p.GetScriptScope();local k=\"balance_heavy_speed\";local a=\"%s\";if(s==null || !(k in s)){self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}else{local v=p.GetCustomAttribute(a,-999.0);if(v==s[k] || v == -999.0){if(v==s[k]) p.RemoveCustomAttribute(a);if(p.GetCustomAttribute(a,-999.0)==-999.0){delete s[k];self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}", client, SPEED_ATTRIBUTE);
    if (!BalanceAttributesRun(code))
    {
        LogError("Could not remove Heavy speed bonus from client %d; the attribute may have changed", client);
        return false;
    }
    return true;
}
