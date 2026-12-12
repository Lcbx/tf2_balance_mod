#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_attributes.spinc"

#define SWORD_DEPLOY_SCALE (1.0 / 1.75)
#define PLAYER_ATTRIBUTE "deploy time decreased"

public Plugin myinfo =
{
    name = "Melee Deploy Balance",
    author = "TF2 balance mod",
    description = "Remove melee weapon deploy penalties",
    version = "1.0"
};

ArrayList g_Weapons;
int g_Melee[MAXPLAYERS + 1];
bool g_SwordCompensated[MAXPLAYERS + 1];
// 0 = unknown, 1 = not a sword, 2 = sword.
int g_SwordStatus[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Weapons = new ArrayList(2);
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
        {
            OnClientPutInServer(client);
            RequestFrame(RefreshInventory, GetClientUserId(client));
        }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Weapons.Clear();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_Melee[client] = INVALID_ENT_REFERENCE;
        g_SwordStatus[client] = 0;
    }
}

public void OnClientPutInServer(int client)
{
    g_Melee[client] = INVALID_ENT_REFERENCE;
    g_SwordStatus[client] = 0;
    SDKHook(client, SDKHook_WeaponSwitch, OnWeaponSwitch);
}

public void OnClientDisconnect(int client)
{
    g_Melee[client] = INVALID_ENT_REFERENCE;
    g_SwordStatus[client] = 0;
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RemoveSwordCompensation(client);
    for (int i = 0; i < g_Weapons.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Weapons.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;
        BalanceRestoreAttribute(weapon, "deploy time increased", "deploy");
        BalanceRestoreAttribute(weapon, "single wep deploy time increased", "single");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client && IsClientInGame(client))
        RequestFrame(RefreshInventory, event.GetInt("userid"));
}

public void RefreshInventory(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    for (int i = g_Weapons.Length - 1; i >= 0; i--)
    {
        int weapon = EntRefToEntIndex(g_Weapons.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            g_Weapons.Erase(i);
    }
    g_Melee[client] = INVALID_ENT_REFERENCE;
    g_SwordStatus[client] = 0;
    UpdateMelee(client);
}

void UpdateMelee(int client)
{
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (weapon <= MaxClients || !IsValidEntity(weapon))
    {
        g_Melee[client] = INVALID_ENT_REFERENCE;
        return;
    }
    int reference = EntIndexToEntRef(weapon);
    if (g_Melee[client] == reference)
        return;
    g_Melee[client] = reference;
    g_SwordStatus[client] = 0;

    int index = g_Weapons.FindValue(reference);
    if (index != -1)
    {
        g_Weapons.Set(index, 0, 1);
        // Resupply can reuse the same entity and change its attributes.
        if (!BalanceRestoreAttribute(weapon, "deploy time increased", "deploy")
            || !BalanceRestoreAttribute(weapon, "single wep deploy time increased", "single"))
            return;
    }
    else
        index = g_Weapons.Push(reference);

    bool removed = RemovePenalty(weapon, "deploy time increased", "deploy");
    if (RemovePenalty(weapon, "single wep deploy time increased", "single"))
        removed = true;
    g_Weapons.Set(index, removed, 1);
}

bool RemovePenalty(int weapon, const char[] attribute, const char[] key)
{
    char code[512];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null && w.GetAttribute(\"%s\",1.0)>1.0)self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");",
        weapon, attribute);
    if (BalanceAttributesRun(code))
        return BalanceSetAttribute(weapon, attribute, key, 1.0);
    return false;
}

bool IsSword(int client, int weapon)
{
    if (g_SwordStatus[client] != 0)
        return g_SwordStatus[client] == 2;

    char code[300];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null)self.__KeyValueFromString(\"targetname\",w.GetAttribute(\"is_a_sword\",0.0)!=0.0 ? \"balance_attribute_ok\" : \"balance_not_sword\");",
        weapon);
    if (BalanceAttributesRun(code))
        g_SwordStatus[client] = 2;
    else
    {
        int script = EntRefToEntIndex(g_BalanceAttributeScriptRef);
        if (script != INVALID_ENT_REFERENCE && IsValidEntity(script))
        {
            char status[32];
            GetEntPropString(script, Prop_Data, "m_iName", status, sizeof(status));
            if (StrEqual(status, "balance_not_sword"))
                g_SwordStatus[client] = 1;
        }
    }
    return g_SwordStatus[client] == 2;
}

// The engine uses is_a_sword for both the 1.75x switch delay and melee reach.
// Compensate only during a switch involving a sword; leave the flag intact.
public Action OnWeaponSwitch(int client, int weapon)
{
    g_SwordCompensated[client] = false;
    if (!IsPlayerAlive(client))
        return Plugin_Continue;
    int oldWeapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    int melee = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (melee <= MaxClients || !IsValidEntity(melee)
        || (weapon != melee && oldWeapon != melee))
        return Plugin_Continue;

    UpdateMelee(client);
    if (!IsSword(client, melee))
        return Plugin_Continue;
    char code[1300];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);local p=EntIndexToHScript(%d);if(w!=null && p!=null){if(w.GetAttribute(\"is_a_sword\",0.0)==0.0){self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}else{p.ValidateScriptScope();local s=p.GetScriptScope();local k=\"balance_sword_deploy\";local a=\"%s\";local v=p.GetCustomAttribute(a,-999.0);if((k in s && (v==s[k] || v==-999.0)) || (!(k in s) && v==-999.0)){p.AddCustomAttribute(a,%.8f,-1.0);if(p.GetCustomAttribute(a,-999.0)==%.8f){s[k]<-%.8f;self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}",
        melee, client, PLAYER_ATTRIBUTE, SWORD_DEPLOY_SCALE, SWORD_DEPLOY_SCALE, SWORD_DEPLOY_SCALE);
    g_SwordCompensated[client] = BalanceAttributesRun(code);
    if (!g_SwordCompensated[client])
        LogError("Could not compensate sword deploy time for client %d; the custom attribute may be in use", client);
    // Also remove it if the game rejects the switch.
    RequestFrame(RemoveCompensationFrame, GetClientUserId(client));
    return Plugin_Continue;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (!IsPlayerAlive(client) || weapon != GetPlayerWeaponSlot(client, TFWeaponSlot_Melee))
        return;
    UpdateMelee(client);
    int index = g_Weapons.FindValue(EntIndexToEntRef(weapon));
    if ((index != -1 && g_Weapons.Get(index, 1)) || IsSword(client, weapon))
        PrintToChat(client, "\x04[Balance]\x01 Melee weapon: deploy penalty removed.");
}

public void RemoveCompensationFrame(any userid)
{
    int client = GetClientOfUserId(userid);
    if (client && IsClientInGame(client))
        RemoveSwordCompensation(client);
}

void RemoveSwordCompensation(int client)
{
    char code[850];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){local s=p.GetScriptScope();local k=\"balance_sword_deploy\";local a=\"%s\";if(s==null || !(k in s)){self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}else{local v=p.GetCustomAttribute(a,-999.0);if(v==s[k] || v==-999.0){if(v==s[k])p.RemoveCustomAttribute(a);if(p.GetCustomAttribute(a,-999.0)==-999.0){delete s[k];self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}",
        client, PLAYER_ATTRIBUTE);
    if (!BalanceAttributesRun(code))
        LogError("Could not remove sword deploy compensation for client %d", client);
}
