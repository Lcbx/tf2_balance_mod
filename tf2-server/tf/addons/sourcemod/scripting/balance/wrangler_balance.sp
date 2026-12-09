#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define HEALTH_ATTRIBUTE "max health additive penalty"
#define HEALTH_SCALE 0.5

public Plugin myinfo =
{
    name = "Wrangler Balance",
    author = "TF2 balance mod",
    description = "The Wrangler halves maximum health",
    version = "1.0"
};

ArrayList g_Wranglers;
bool g_HealthUpdateFailed[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Wranglers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    BalanceHookConnectedClients();
    CreateTimer(0.2, UpdateHealth, _, TIMER_REPEAT);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Wranglers.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_HealthUpdateFailed[client] = false;
}

public void OnClientDisconnect(int client)
{
    g_HealthUpdateFailed[client] = false;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Wranglers.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Wranglers.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsWrangler(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_laser_pointer");
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 1);
    if (!IsWrangler(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Wranglers.FindValue(reference) == -1)
    {
        if (!BalanceSetAttribute(weapon, HEALTH_ATTRIBUTE, "health", 0.0))
            return;
        g_Wranglers.Push(reference);
    }
    RefreshHealth(client, weapon);
}

public Action UpdateHealth(Handle timer)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client))
            continue;
        int weapon = GetPlayerWeaponSlot(client, 1);
        if (IsWrangler(weapon))
            ApplyToClient(GetClientUserId(client));
    }
    return Plugin_Continue;
}

void RefreshHealth(int client, int weapon)
{
    char key[224];
    if (!BalanceAttributesKey("health", key, sizeof(key)))
        return;

    // TF2 provides an additive health attribute, so recompute its value when
    // another maximum-health modifier changes. Keep the helper's ownership
    // record in sync so unloading restores the original item attribute.
    char code[1536];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);local w=EntIndexToHScript(%d);if(p!=null && w!=null){local s=w.GetScriptScope();local k=\"%s\";if(s!=null && (k in s)){local r=s[k];local v=w.GetAttribute(\"%s\",-999.0);if(v==r.applied){local old=r.old == -999.0 ? 0.0 : r.old;local max=p.GetMaxHealth();local original=max-v+old;local desired=(original*%.3f).tointeger();local n=old+desired-original;if(n!=v){w.AddAttribute(\"%s\",n,-1.0);if(w.GetAttribute(\"%s\",-999.0)==n){r.applied=n;local hp=p.GetHealth();local next=p.GetMaxHealth();if(hp>next && hp<=max)p.SetHealth(next);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}else self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}",
        client, weapon, key, HEALTH_ATTRIBUTE, HEALTH_SCALE, HEALTH_ATTRIBUTE, HEALTH_ATTRIBUTE);
    if (BalanceAttributesRun(code))
        g_HealthUpdateFailed[client] = false;
    else if (!g_HealthUpdateFailed[client])
    {
        LogError("Could not update Wrangler health for client %d", client);
        g_HealthUpdateFailed[client] = true;
    }
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsWrangler(weapon))
    {
        char change[24];
        BalanceFormatPercentChange(change, sizeof(change), HEALTH_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Wrangler: %s maximum health while equipped.", change);
    }
}
