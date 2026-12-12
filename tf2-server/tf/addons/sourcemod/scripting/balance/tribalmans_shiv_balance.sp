#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define SHIV_INDEX 171
#define PUSH_UPWARD 0.1
#define SCORCH_SLOW_DURATION 0.5

public Plugin myinfo =
{
    name = "Tribalman's Shiv Balance",
    author = "TF2 balance mod",
    description = "Give the Tribalman's Shiv knockback on hit",
    version = "1.0"
};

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

    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
}

public void OnPluginEnd()
{
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

bool IsShiv(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_club")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHIV_INDEX;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage,
    int damageType, int weapon, const float damageForce[3], const float damagePosition[3])
{
    if (victim <= 0 || victim > MaxClients || !IsClientInGame(victim) || !IsPlayerAlive(victim)
        || attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || !IsPlayerAlive(attacker) || victim == attacker || GetClientTeam(victim) == GetClientTeam(attacker)
        || inflictor != attacker || damage <= 0.0 || (damageType & DMG_CLUB) == 0
        || !BalanceIsClass(attacker, TFClass_Sniper) || !IsShiv(weapon)
        || TF2_IsPlayerInCondition(victim, TFCond_RuneKnockout))
        return;

    // Match the Southern Hospitality's Scorch Shot pushback and immunity check.
    char code[256];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null && !p.IsImmuneToPushback())self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");",
        victim);
    if (!BalanceAttributesRun(code))
        return;

    float impulse[3];
    impulse[2] = PUSH_UPWARD;
    if (!TF2_IsPlayerInCondition(victim, TFCond_KnockedIntoAir))
        TF2_StunPlayer(victim, SCORCH_SLOW_DURATION, 1.0, TF_STUNFLAG_SLOWDOWN, attacker);
    SDKCall(g_Pushback, victim, impulse, attacker);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsShiv(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Tribalman's Shiv: melee hits knock enemies away and briefly slow them.");
}
