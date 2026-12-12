#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define HOSPITALITY_INDEX 155
#define HEALTH_PENALTY 10
#define FIRE_ATTRIBUTE "dmg taken from fire increased"
#define HEALTH_ATTRIBUTE "max health additive penalty"
#define PUSH_UPWARD 0.1
#define SCORCH_SLOW_DURATION 0.5

public Plugin myinfo =
{
    name = "Southern Hospitality Balance",
    author = "TF2 balance mod",
    description = "Replaces fire vulnerability with a health penalty and pushes enemies on hit",
    version = "1.0"
};

ArrayList g_Weapons;
int g_LastWeapon[MAXPLAYERS + 1];
Handle g_Pushback = null;

public void OnPluginStart()
{
    GameData config = new GameData("balance-ammo");
    if (config == null)
        SetFailState("Missing balance-ammo gamedata; run the balance build script");
    StartPrepSDKCall(SDKCall_Player);
    if (!PrepSDKCall_SetFromConf(config, SDKConf_Signature, "CTFPlayer::ApplyGenericPushbackImpulse"))
        SetFailState("Could not find TF2's pushback function; balance-ammo gamedata may need updating");
    PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef);
    PrepSDKCall_AddParameter(SDKType_CBasePlayer, SDKPass_Pointer);
    g_Pushback = EndPrepSDKCall();
    delete config;
    if (g_Pushback == null)
        SetFailState("Could not prepare TF2's pushback function");

    g_Weapons = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
        {
            OnClientPutInServer(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Weapons.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnClientPutInServer(int client)
{
    g_LastWeapon[client] = INVALID_ENT_REFERENCE;
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

public void OnClientDisconnect(int client)
{
    g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Weapons.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Weapons.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreWeapon(weapon);
    }
    BalanceAttributesShutdown();
}

bool RestoreWeapon(int weapon)
{
    bool fire = BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    bool health = BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health");
    return fire && health;
}

bool IsHospitality(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_wrench")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == HOSPITALITY_INDEX;
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    for (int i = g_Weapons.Length - 1; i >= 0; i--)
    {
        int tracked = EntRefToEntIndex(g_Weapons.Get(i));
        if (tracked == INVALID_ENT_REFERENCE || !IsValidEntity(tracked))
            g_Weapons.Erase(i);
    }

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!BalanceIsClass(client, TFClass_Engineer) || !IsHospitality(weapon))
    {
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int reference = EntIndexToEntRef(weapon);
    if (g_Weapons.FindValue(reference) == -1)
        g_Weapons.Push(reference);
    else if (!RestoreWeapon(weapon))
        return;

    // Keep tracking even if one of the two operations fails, so unloading can
    // restore any attribute that was successfully changed.
    bool fire = BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", 1.0);
    bool health = BalanceSetAttribute(weapon, HEALTH_ATTRIBUTE, "health", float(-HEALTH_PENALTY));
    if (health && g_LastWeapon[client] != reference)
    {
        char code[384];
        Format(code, sizeof(code),
            "local p=EntIndexToHScript(%d);if(p!=null){local max=p.GetMaxHealth();if(p.GetHealth()>max)p.SetHealth(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
            client);
        if (!BalanceAttributesRun(code))
            LogError("Could not clamp health after applying the Southern Hospitality penalty to client %d", client);
        g_LastWeapon[client] = reference;
    }
    if (!fire || !health)
        LogError("Could not apply all Southern Hospitality attributes to client %d", client);
}

bool IsDirectHospitalityHit(int victim, int attacker, int inflictor, float damage, int damageType, int weapon)
{
    if (victim <= 0 || victim > MaxClients || !IsClientInGame(victim) || !IsPlayerAlive(victim)
        || attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || !IsPlayerAlive(attacker) || victim == attacker || GetClientTeam(victim) == GetClientTeam(attacker)
        || inflictor != attacker || damage <= 0.0 || (damageType & DMG_CLUB) == 0
        || !BalanceIsClass(attacker, TFClass_Engineer) || !IsHospitality(weapon))
        return false;
    return true;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage,
    int damageType, int weapon, const float damageForce[3], const float damagePosition[3])
{
    if (!IsDirectHospitalityHit(victim, attacker, inflictor, damage, damageType, weapon)
        || TF2_IsPlayerInCondition(victim, TFCond_RuneKnockout))
        return;

    // The Scorch Shot checks TF2's full pushback immunity before slowing.
    char code[256];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null && !p.IsImmuneToPushback())self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");",
        victim);
    if (!BalanceAttributesRun(code))
        return;

    // Let wrench damage provide the horizontal push. TF2's Scorch Shot
    // pushback adds an upward impulse, with a built-in minimum on the ground.
    float impulse[3];
    impulse[2] = PUSH_UPWARD;
    if (!TF2_IsPlayerInCondition(victim, TFCond_KnockedIntoAir))
        TF2_StunPlayer(victim, SCORCH_SLOW_DURATION, 1.0, TF_STUNFLAG_SLOWDOWN, attacker);
    SDKCall(g_Pushback, victim, impulse, attacker);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsHospitality(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Southern Hospitality: -%d maximum health instead of fire vulnerability; melee hits knock enemies away and briefly slow them.", HEALTH_PENALTY);
}
