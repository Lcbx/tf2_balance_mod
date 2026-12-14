#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define WEE_BOOTIES_INDEX 405
#define BOOTLEGGER_INDEX 608
#define STOCK_SHIELD_SPEED_SCALE 1.10
#define MELEE_DAMAGE_SCALE 1.10
#define SPEED_ATTRIBUTE "move speed bonus shield required"
#define DAMAGE_ATTRIBUTE "damage bonus"

public Plugin myinfo =
{
    name = "Demoman Boots Balance",
    author = "TF2 balance mod",
    description = "Remove the boots' shield speed bonus and increase melee damage",
    version = "1.0"
};

// Entries contain an entity reference and whether we applied its speed change.
ArrayList g_Boots;
int g_LastBoots[MAXPLAYERS + 1];
bool g_DamageActive[MAXPLAYERS + 1];
bool g_CacheDirty[MAXPLAYERS + 1];
float g_NextDamageRetry[MAXPLAYERS + 1];
int g_LastDamageWeapon[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Boots = new ArrayList(2);
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        g_LastBoots[client] = INVALID_ENT_REFERENCE;
        if (IsClientInGame(client))
        {
            OnClientPutInServer(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Boots.Clear();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client))
            SetPlayerDamageBonus(client, false);
        g_LastBoots[client] = INVALID_ENT_REFERENCE;
        g_DamageActive[client] = false;
        g_CacheDirty[client] = false;
        g_NextDamageRetry[client] = 0.0;
        g_LastDamageWeapon[client] = INVALID_ENT_REFERENCE;
    }
}

public void OnClientPutInServer(int client)
{
    g_LastBoots[client] = INVALID_ENT_REFERENCE;
    g_DamageActive[client] = false;
    g_CacheDirty[client] = false;
    g_NextDamageRetry[client] = 0.0;
    g_LastDamageWeapon[client] = INVALID_ENT_REFERENCE;
    SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitch);
}

public void OnClientDisconnect(int client)
{
    g_LastBoots[client] = INVALID_ENT_REFERENCE;
    g_DamageActive[client] = false;
    g_CacheDirty[client] = false;
    g_NextDamageRetry[client] = 0.0;
    g_LastDamageWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            SetPlayerDamageBonus(client, false);
    for (int i = 0; i < g_Boots.Length; i++)
    {
        int boots = EntRefToEntIndex(g_Boots.Get(i));
        if (boots == INVALID_ENT_REFERENCE || !IsValidEntity(boots))
            continue;
        int client = GetEntPropEnt(boots, Prop_Send, "m_hOwnerEntity");
        RestoreBoots(boots, i, client, true);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void OnWeaponSwitch(int client, int weapon)
{
    UpdateDamageBonus(client, weapon);
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if ((g_LastBoots[client] != INVALID_ENT_REFERENCE || g_DamageActive[client] || g_CacheDirty[client])
            && IsClientInGame(client))
            UpdateDamageBonus(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
    }
}

void UpdateDamageBonus(int client, int weapon)
{
    int boots = EntRefToEntIndex(g_LastBoots[client]);
    bool shouldApply = IsPlayerAlive(client) && TF2_GetPlayerClass(client) == TFClass_DemoMan
        && boots != INVALID_ENT_REFERENCE && IsValidEntity(boots)
        && GetEntPropEnt(boots, Prop_Send, "m_hOwnerEntity") == client
        && weapon > MaxClients && IsValidEntity(weapon)
        && weapon == GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);

    if (GetGameTime() < g_NextDamageRetry[client])
        return;
    if (g_CacheDirty[client])
    {
        if (!RefreshClientWeaponCaches(client))
        {
            g_NextDamageRetry[client] = GetGameTime() + 5.0;
            return;
        }
        g_CacheDirty[client] = false;
    }
    int weaponRef = shouldApply ? EntIndexToEntRef(weapon) : INVALID_ENT_REFERENCE;
    if (shouldApply == g_DamageActive[client])
    {
        if (shouldApply && weaponRef != g_LastDamageWeapon[client])
        {
            if (RefreshWeaponCache(weapon))
                g_LastDamageWeapon[client] = weaponRef;
            else
                g_NextDamageRetry[client] = GetGameTime() + 5.0;
        }
        return;
    }
    if (SetPlayerDamageBonus(client, shouldApply))
    {
        g_DamageActive[client] = shouldApply;
        g_NextDamageRetry[client] = g_CacheDirty[client] ? GetGameTime() + 5.0 : 0.0;
        g_LastDamageWeapon[client] = weaponRef;
    }
    else
        g_NextDamageRetry[client] = GetGameTime() + 5.0;
}

// Player attributes are not copied into dropped weapons. The script scope
// tracks ownership so another plugin's custom damage attribute is untouched.
bool SetPlayerDamageBonus(int client, bool enabled)
{
    char code[1024];
    if (enabled)
    {
        Format(code, sizeof(code),
            "local p=EntIndexToHScript(%d);if(p!=null){p.ValidateScriptScope();local s=p.GetScriptScope();local k=\"balance_demoboots_damage\";local a=\"%s\";local v=p.GetCustomAttribute(a,-999.0);if((k in s && (v==s[k] || v==-999.0)) || (!(k in s) && v==-999.0)){p.AddCustomAttribute(a,%.8f,-1.0);if(p.GetCustomAttribute(a,-999.0)==%.8f){s[k]<-%.8f;self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}",
            client, DAMAGE_ATTRIBUTE, MELEE_DAMAGE_SCALE, MELEE_DAMAGE_SCALE, MELEE_DAMAGE_SCALE);
    }
    else
    {
        Format(code, sizeof(code),
            "local p=EntIndexToHScript(%d);if(p!=null){local s=p.GetScriptScope();local k=\"balance_demoboots_damage\";local a=\"%s\";if(s==null || !(k in s)){self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}else{local v=p.GetCustomAttribute(a,-999.0);if(v==s[k] || v==-999.0){if(v==s[k])p.RemoveCustomAttribute(a);if(p.GetCustomAttribute(a,-999.0)==-999.0){delete s[k];self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}",
            client, DAMAGE_ATTRIBUTE);
    }
    if (BalanceAttributesRun(code))
    {
        g_CacheDirty[client] = !RefreshClientWeaponCaches(client);
        return true;
    }
    LogError("Could not %s Demoman boots damage bonus for client %d; the custom attribute may be in use", enabled ? "apply" : "remove", client);
    return false;
}

// TF2 caches attribute results on each weapon, and changing a player custom
// attribute does not invalidate those caches. Briefly adding and removing an
// absent neutral float attribute flushes the weapon cache without leaving an
// attribute to be copied into a drop. Both operations run in one script call.
bool RefreshWeaponCache(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return true;
    char code[1024];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null){local names=[\"damage bonus\",\"damage penalty\",\"faster reload rate\",\"max health additive bonus\"];foreach(a in names){if(w.GetAttribute(a,-999.0)==-999.0){w.AddAttribute(a,a==\"max health additive bonus\"?0.0:1.0,-1.0);w.RemoveAttribute(a);if(w.GetAttribute(a,-999.0)==-999.0)self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");break;}}}",
        weapon);
    if (BalanceAttributesRun(code))
        return true;
    LogError("Could not refresh attribute cache for weapon %d", weapon);
    return false;
}

bool RefreshClientWeaponCaches(int client)
{
    bool success = true;
    int count = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");
    for (int i = 0; i < count; i++)
    {
        int weapon = GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i);
        if (weapon > MaxClients && IsValidEntity(weapon) && !RefreshWeaponCache(weapon))
            success = false;
    }
    return success;
}

void AdjustCachedSpeed(int client, float multiplier)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client)
        || TF2_GetPlayerClass(client) != TFClass_DemoMan
        || !GetEntProp(client, Prop_Send, "m_bShieldEquipped")
        || TF2_IsPlayerInCondition(client, TFCond_Charging))
        return;

    // TF2 caches max speed. A speed of 1 means the player cannot move; leave it alone.
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

bool RestoreBoots(int boots, int index, int client, bool adjustSpeed)
{
    if (!BalanceRestoreAttribute(boots, SPEED_ATTRIBUTE, "speed"))
        return false;
    if (adjustSpeed && g_Boots.Get(index, 1))
        AdjustCachedSpeed(client, STOCK_SHIELD_SPEED_SCALE);
    g_Boots.Set(index, 0, 1);
    return true;
}

void RestoreClientItems(int client, int currentBoots)
{
    int reference = g_LastBoots[client];
    int index = g_Boots.FindValue(reference);
    if (index != -1)
    {
        int boots = EntRefToEntIndex(reference);
        if (boots == INVALID_ENT_REFERENCE || !IsValidEntity(boots)
            || RestoreBoots(boots, index, client, reference == currentBoots))
            g_Boots.Erase(index);
    }
    g_LastBoots[client] = INVALID_ENT_REFERENCE;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    // TF2 can clear player custom attributes during respawn or inventory setup.
    // Resynchronize our state before deciding whether melee should receive it.
    if (SetPlayerDamageBonus(client, false))
    {
        g_DamageActive[client] = false;
        g_NextDamageRetry[client] = 0.0;
    }

    int boots = -1;
    int item = -1;
    if (TF2_GetPlayerClass(client) == TFClass_DemoMan)
    {
        while ((boots = FindEntityByClassname(boots, "tf_wearable")) != -1)
        {
            if (GetEntPropEnt(boots, Prop_Send, "m_hOwnerEntity") != client)
                continue;
            item = GetEntProp(boots, Prop_Send, "m_iItemDefinitionIndex");
            if (item == WEE_BOOTIES_INDEX || item == BOOTLEGGER_INDEX)
                break;
        }
    }

    int reference = boots == -1 ? INVALID_ENT_REFERENCE : EntIndexToEntRef(boots);
    RestoreClientItems(client, reference);
    if (boots != -1)
    {
        int index = g_Boots.FindValue(reference);
        if (index == -1)
        {
            index = g_Boots.Push(reference);
            g_Boots.Set(index, 0, 1);
        }
        g_LastBoots[client] = reference;
        if (!BalanceSetAttribute(boots, SPEED_ATTRIBUTE, "speed", 1.0))
            return;
        AdjustCachedSpeed(client, 1.0 / STOCK_SHIELD_SPEED_SCALE);
        g_Boots.Set(index, 1, 1);

        UpdateDamageBonus(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));

        return;
    }
    UpdateDamageBonus(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
}

public void BalanceOnLoadoutItem(int client, int itemEntity)
{
    if (TF2_GetPlayerClass(client) != TFClass_DemoMan || !IsValidEntity(itemEntity)
        || !HasEntProp(itemEntity, Prop_Send, "m_iItemDefinitionIndex"))
        return;
    int item = GetEntProp(itemEntity, Prop_Send, "m_iItemDefinitionIndex");
    if (item == WEE_BOOTIES_INDEX || item == BOOTLEGGER_INDEX)
    {
        char damage[24];
        BalanceFormatPercentChange(damage, sizeof(damage), MELEE_DAMAGE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 %s: %s melee damage; no shield movement speed bonus.",
            item == WEE_BOOTIES_INDEX ? "Ali Baba's Wee Booties" : "The Bootlegger", damage);
    }
}
