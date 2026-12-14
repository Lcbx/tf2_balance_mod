#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define SCORCH_SHOT_INDEX 740
#define BLAST_RADIUS_SCALE 0.70
#define BLAST_RADIUS_ATTRIBUTE "Blast radius decreased"
#define SELF_FORCE_ATTRIBUTE "self dmg push force decreased"
#define BURN_TIME_ATTRIBUTE "weapon burn time reduced"
#define BURN_TIME_SCALE 0.50

public Plugin myinfo =
{
    name = "Scorch Shot Balance",
    author = "TF2 balance mod",
    description = "Reduce explosion radius and afterburn duration; remove knockback and self-force penalty",
    version = "1.0"
};

ArrayList g_ScorchShots;
float g_PreImpactVelocity[MAXPLAYERS + 1][3];
int g_ImpactFlare[MAXPLAYERS + 1];
bool g_WasDazed[MAXPLAYERS + 1];
bool g_WasKnockedIntoAir[MAXPLAYERS + 1];
bool g_WasGrounded[MAXPLAYERS + 1];
int g_GroundEntity[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_ScorchShots = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    int flare = -1;
    while ((flare = FindEntityByClassname(flare, "tf_projectile_flare")) != -1)
        HookFlare(flare);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_projectile_flare"))
        HookFlare(entity);
}

void HookFlare(int flare)
{
    SDKHook(flare, SDKHook_Touch, OnFlareTouch);
    SDKHook(flare, SDKHook_TouchPost, OnFlareTouchPost);
}

public Action OnFlareTouch(int flare, int other)
{
    if (other < 1 || other > MaxClients || !IsClientInGame(other) || !IsPlayerAlive(other)
        || !HasEntProp(flare, Prop_Send, "m_hLauncher"))
        return Plugin_Continue;
    int weapon = GetEntPropEnt(flare, Prop_Send, "m_hLauncher");
    int owner = GetEntPropEnt(flare, Prop_Send, "m_hOwnerEntity");
    if (!IsScorchShot(weapon) || owner < 1 || owner > MaxClients || !IsClientInGame(owner)
        || GetClientTeam(owner) == GetClientTeam(other))
        return Plugin_Continue;

    g_ImpactFlare[other] = EntIndexToEntRef(flare);
    GetEntPropVector(other, Prop_Data, "m_vecAbsVelocity", g_PreImpactVelocity[other]);
    g_WasDazed[other] = TF2_IsPlayerInCondition(other, TFCond_Dazed);
    g_WasKnockedIntoAir[other] = TF2_IsPlayerInCondition(other, TFCond_KnockedIntoAir);
    g_WasGrounded[other] = (GetEntityFlags(other) & FL_ONGROUND) != 0;
    int ground = GetEntPropEnt(other, Prop_Send, "m_hGroundEntity");
    g_GroundEntity[other] = ground > 0 ? EntIndexToEntRef(ground) : ground;
    return Plugin_Continue;
}

public void OnFlareTouchPost(int flare, int other)
{
    if (other < 1 || other > MaxClients || !IsClientInGame(other)
        || g_ImpactFlare[other] != EntIndexToEntRef(flare))
        return;
    g_ImpactFlare[other] = INVALID_ENT_REFERENCE;
    if (!IsPlayerAlive(other))
        return;

    TeleportEntity(other, NULL_VECTOR, NULL_VECTOR, g_PreImpactVelocity[other]);
    if (!g_WasDazed[other] && TF2_IsPlayerInCondition(other, TFCond_Dazed))
        TF2_RemoveCondition(other, TFCond_Dazed);
    if (!g_WasKnockedIntoAir[other] && TF2_IsPlayerInCondition(other, TFCond_KnockedIntoAir))
        TF2_RemoveCondition(other, TFCond_KnockedIntoAir);
    if (g_WasGrounded[other])
    {
        int ground = g_GroundEntity[other] == 0 ? 0
            : EntRefToEntIndex(g_GroundEntity[other]);
        // A moving platform may have been removed during the hit.
        if (ground != INVALID_ENT_REFERENCE && ground >= 0)
        {
            SetEntPropEnt(other, Prop_Send, "m_hGroundEntity", ground);
            SetEntityFlags(other, GetEntityFlags(other) | FL_ONGROUND);
        }
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_ScorchShots.Clear();
}

bool RestoreScorchShot(int weapon)
{
    bool radius = BalanceRestoreAttribute(weapon, BLAST_RADIUS_ATTRIBUTE, "radius");
    bool selfForce = BalanceRestoreAttribute(weapon, SELF_FORCE_ATTRIBUTE, "self_force");
    bool burnTime = BalanceRestoreAttribute(weapon, BURN_TIME_ATTRIBUTE, "burn_time");
    return radius && selfForce && burnTime;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_ScorchShots.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_ScorchShots.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreScorchShot(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsScorchShot(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_flaregun")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SCORCH_SHOT_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsScorchShot(weapon))
        return;
    BalancePruneEntityRefs(g_ScorchShots);

    int reference = EntIndexToEntRef(weapon);
    int index = g_ScorchShots.FindValue(reference);
    if (index == -1)
        g_ScorchShots.Push(reference);
    else if (!RestoreScorchShot(weapon))
        return;

    BalanceApplyAttributeMultiplier(weapon, BLAST_RADIUS_ATTRIBUTE, "radius", BLAST_RADIUS_SCALE);
    BalanceSetAttribute(weapon, SELF_FORCE_ATTRIBUTE, "self_force", 1.0);
    BalanceApplyAttributeMultiplier(weapon, BURN_TIME_ATTRIBUTE, "burn_time", BURN_TIME_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsScorchShot(weapon))
    {
        char radius[24], burnTime[24];
        BalanceFormatPercentChange(radius, sizeof(radius), BLAST_RADIUS_SCALE);
        BalanceFormatPercentChange(burnTime, sizeof(burnTime), BURN_TIME_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Scorch Shot: %s explosion radius; %s afterburn duration; no direct-hit knockback or self-force penalty.", radius, burnTime);
    }
}
