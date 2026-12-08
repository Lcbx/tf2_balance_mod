#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_attributes.spinc"

#define HEALTH_BONUS 15.0
#define HEALTH_ATTRIBUTE "max health additive bonus"

public Plugin myinfo =
{
    name = "Class Health Balance",
    author = "TF2 balance mod",
    description = "bump light classes and pyro's base health",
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
                UpdateClassHealth(client);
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
            RemoveClassHealth(client);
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
    bool applied = UpdateClassHealth(client);
    if (applied && playerClass != g_LastClass[client] && HasHealthBonusClass(client))
        PrintClassBalance(client, playerClass);
    if (applied)
        g_LastClass[client] = playerClass;
}

void PrintClassBalance(int client, TFClassType playerClass)
{
    char name[16];
    switch (playerClass)
    {
        case TFClass_Scout: strcopy(name, sizeof(name), "Scout");
        case TFClass_Engineer: strcopy(name, sizeof(name), "Engineer");
        case TFClass_Sniper: strcopy(name, sizeof(name), "Sniper");
        case TFClass_Spy: strcopy(name, sizeof(name), "Spy");
        case TFClass_Pyro: strcopy(name, sizeof(name), "Pyro");
    }

    int bonus = RoundToNearest(HEALTH_BONUS);
    int magnitude = bonus < 0 ? -bonus : bonus;
    PrintToChat(client, "\x04[Balance]\x01 %s: %s%d base health (%d before equipment).",
        name, bonus < 0 ? "-" : "+", magnitude, (playerClass == TFClass_Pyro ? 175 : 125) + bonus);
}

bool HasHealthBonusClass(int client)
{
    TFClassType playerClass = TF2_GetPlayerClass(client);
    return playerClass == TFClass_Scout || playerClass == TFClass_Engineer
        || playerClass == TFClass_Sniper || playerClass == TFClass_Spy || playerClass == TFClass_Pyro;
}

bool UpdateClassHealth(int client)
{
    if (!HasHealthBonusClass(client))
    {
        RemoveClassHealth(client, true);
        return true;
    }

    // Player attributes use a different VScript API from weapon attributes.
    // Refuse to overwrite an existing player attribute owned by someone else.
    // On a fresh spawn, fill the added health only if the player was already full.
    char code[1024];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){p.ValidateScriptScope();local s=p.GetScriptScope();local k=\"balance_class_health\";local a=\"%s\";local v=p.GetCustomAttribute(a,-999.0);if((k in s && v==s[k]) || (!(k in s) && v == -999.0) || (k in s && v == -999.0)){local old=p.GetMaxHealth();local hp=p.GetHealth();p.AddCustomAttribute(a,%.1f,-1.0);if(p.GetCustomAttribute(a,-999.0)==%.1f){s[k]<-%.1f;local n=p.GetMaxHealth();if(hp==old && n>old) p.SetHealth(hp+n-old);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}",
        client, HEALTH_ATTRIBUTE, HEALTH_BONUS, HEALTH_BONUS, HEALTH_BONUS);
    if (!BalanceAttributesRun(code))
    {
        LogError("Could not apply class health bonus to client %d; the attribute may already be in use", client);
        return false;
    }
    return true;
}

void RemoveClassHealth(int client, bool classChanged = false)
{
    // Do not remove a value another system has changed while this was active.
    // Preserve existing overheal on unload; clamp a newly changed class to its max.
    char code[1024];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){local s=p.GetScriptScope();local k=\"balance_class_health\";local a=\"%s\";if(s==null || !(k in s)){self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}else{local v=p.GetCustomAttribute(a,-999.0);if(v==s[k] || v == -999.0){local old=p.GetMaxHealth();local hp=p.GetHealth();if(v==s[k]) p.RemoveCustomAttribute(a);if(p.GetCustomAttribute(a,-999.0)==-999.0){delete s[k];local n=p.GetMaxHealth();if(hp>n && (hp<=old || %d) && hp>0) p.SetHealth(n);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}",
        client, HEALTH_ATTRIBUTE, classChanged ? 1 : 0);
    if (!BalanceAttributesRun(code))
        LogError("Could not remove class health bonus from client %d; the attribute may have changed", client);
}
