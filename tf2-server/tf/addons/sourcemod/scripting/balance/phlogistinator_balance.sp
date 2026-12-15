#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define PHLOG_INDEX 594
#define AIRBLAST_ATTRIBUTE "airblast disabled"
#define AIRBLAST_COST_ATTRIBUTE "airblast cost increased"
#define AIRBLAST_COST_SCALE 2.0
#define AIRBLAST_SOUND "weapons/flame_thrower_airblast.wav"
#define SPEED_ATTRIBUTE "mult_player_movespeed_active"
#define SPEED_SCALE 0.93
#define AFTERBURN_ATTRIBUTE "weapon burn dmg reduced"
#define AFTERBURN_DAMAGE_SCALE 0.34
#define BUFF_ATTRIBUTE "mod soldier buff type"
#define METER_REMAINING 0.7
#define RETRY_DELAY 5.0
#define FAILED_ATTACK_RETRY_DELAY 0.25
#define FLAMETHROWER_STATE_SECONDARY 3
#define PARTICLE_CUSTOM_ORIGIN 2
#define INVALID_PARTICLE_ENTITY 2047

public Plugin myinfo =
{
    name = "Phlogistinator Balance",
    author = "TF2 balance mod",
    description = "Restore airblast at a cost of Mmmph and reduce active speed and afterburn",
    version = "1.1"
};

ArrayList g_Phlogs;
int g_Enabled[MAXPLAYERS + 1];
int g_TemporaryBuff[MAXPLAYERS + 1];
float g_PreviousAttack[MAXPLAYERS + 1];
float g_RetryAfter[MAXPLAYERS + 1];
bool g_PendingAttack[MAXPLAYERS + 1];
int g_SuppressedWeapon[MAXPLAYERS + 1];
float g_SuppressedPreviousAttack[MAXPLAYERS + 1];
float g_SuppressedUntil[MAXPLAYERS + 1];
int g_FailedWeapon[MAXPLAYERS + 1];
int g_FailedAmmo[MAXPLAYERS + 1];
float g_FailedRetryAfter[MAXPLAYERS + 1];
int g_BlastParticle = INVALID_STRING_INDEX;
bool g_ParticleErrorLogged;

public void OnPluginStart()
{
    g_Phlogs = new ArrayList(2);
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        ResetClient(client);
        if (IsClientInGame(client))
        {
            HookClient(client);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
    }
}

void ResetClient(int client)
{
    g_Enabled[client] = INVALID_ENT_REFERENCE;
    g_TemporaryBuff[client] = INVALID_ENT_REFERENCE;
    g_RetryAfter[client] = 0.0;
    g_PendingAttack[client] = false;
    g_SuppressedWeapon[client] = INVALID_ENT_REFERENCE;
    g_FailedWeapon[client] = INVALID_ENT_REFERENCE;
    g_FailedRetryAfter[client] = 0.0;
}

void HookClient(int client)
{
    SDKHook(client, SDKHook_PostThink, OnPostThink);
    SDKHook(client, SDKHook_PostThinkPost, OnPostThinkPost);
}

public void OnClientPutInServer(int client)
{
    ResetClient(client);
    HookClient(client);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    PrecacheSound(AIRBLAST_SOUND);
    g_BlastParticle = INVALID_STRING_INDEX;
    g_ParticleErrorLogged = false;
    g_Phlogs.Clear();
    for (int client = 1; client <= MaxClients; client++)
        ResetClient(client);
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Phlogs.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Phlogs.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreDisabledAttribute(weapon, BUFF_ATTRIBUTE, "buff");
            BalanceRestoreDisabledAttribute(weapon, AIRBLAST_ATTRIBUTE, "airblast");
            BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "cost");
            if (g_Phlogs.Get(i, 1))
            {
                int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
                if (BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
                    AdjustActiveSpeed(client, weapon, 1.0 / SPEED_SCALE);
            }
            BalanceRestoreAttribute(weapon, AFTERBURN_ATTRIBUTE, "afterburn");
        }
    }
    delete g_Phlogs;
    BalanceAttributesShutdown();
}

bool IsPhlog(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_flamethrower")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == PHLOG_INDEX;
}

// Attribute changes do not recalculate the active player's cached speed.
void AdjustActiveSpeed(int client, int weapon, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client)
        || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    g_Enabled[client] = INVALID_ENT_REFERENCE;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsPhlog(weapon))
        return;

    for (int i = g_Phlogs.Length - 1; i >= 0; i--)
        if (EntRefToEntIndex(g_Phlogs.Get(i)) == INVALID_ENT_REFERENCE)
            g_Phlogs.Erase(i);

    int reference = EntIndexToEntRef(weapon);
    int index = g_Phlogs.FindValue(reference);
    if (index == -1)
    {
        index = g_Phlogs.Push(reference);
        g_Phlogs.Set(index, 0, 1);
    }
    else
    {
        bool cost = BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "cost");
        bool afterburn = BalanceRestoreAttribute(weapon, AFTERBURN_ATTRIBUTE, "afterburn");
        bool speed = true;
        if (g_Phlogs.Get(index, 1))
        {
            speed = BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed");
            if (speed)
            {
                g_Phlogs.Set(index, 0, 1);
                AdjustActiveSpeed(client, weapon, 1.0 / SPEED_SCALE);
            }
        }
        if (!cost || !afterburn || !speed)
            return;
    }

    if (BalanceApplyAttributeMultiplier(weapon, SPEED_ATTRIBUTE, "speed", SPEED_SCALE))
    {
        g_Phlogs.Set(index, 1, 1);
        AdjustActiveSpeed(client, weapon, SPEED_SCALE);
    }
    BalanceSetAttribute(weapon, AFTERBURN_ATTRIBUTE, "afterburn", AFTERBURN_DAMAGE_SCALE);
    if (!BalanceApplyAttributeMultiplier(weapon, AIRBLAST_COST_ATTRIBUTE, "cost", AIRBLAST_COST_SCALE))
        return;
    if (BalanceDisableAttribute(weapon, AIRBLAST_ATTRIBUTE, "airblast"))
        g_Enabled[client] = reference;
    else
        BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "cost");
}

void ParticleError(const char[] reason)
{
    if (!g_ParticleErrorLogged)
    {
        LogError("Could not display Phlog airblast effect: %s", reason);
        g_ParticleErrorLogged = true;
    }
}

void ShowAirblast(int client)
{
    if (IsFakeClient(client))
        return;
    if (g_BlastParticle == INVALID_STRING_INDEX)
    {
        int table = FindStringTable("ParticleEffectNames");
        if (table == INVALID_STRING_TABLE)
        {
            ParticleError("particle string table is unavailable");
            return;
        }
        g_BlastParticle = FindStringIndex(table, "pyro_blast");
        if (g_BlastParticle == INVALID_STRING_INDEX)
        {
            ParticleError("pyro_blast is not precached");
            return;
        }
    }

    // The first-person weapon model is client-only. Spawn the existing effect
    // in front of the camera for the owner; other clients get the engine effect.
    float origin[3], angles[3], direction[3], right[3], up[3];
    GetClientEyePosition(client, origin);
    GetClientEyeAngles(client, angles);
    GetAngleVectors(angles, direction, right, up);
    for (int i = 0; i < 3; i++)
        origin[i] += direction[i] * 40.0 + right[i] * 8.0 - up[i] * 8.0;

    TE_Start("TFParticleEffect");
    if (!TE_IsValidProp("m_iParticleSystemIndex") || !TE_IsValidProp("entindex")
        || !TE_IsValidProp("m_iAttachType") || !TE_IsValidProp("m_iAttachmentPointIndex")
        || !TE_IsValidProp("m_bResetParticles") || !TE_IsValidProp("m_bCustomColors")
        || !TE_IsValidProp("m_bControlPoint1") || !TE_IsValidProp("m_vecStart[0]")
        || !TE_IsValidProp("m_vecStart[1]") || !TE_IsValidProp("m_vecStart[2]")
        || !TE_IsValidProp("m_vecOrigin[0]") || !TE_IsValidProp("m_vecOrigin[1]")
        || !TE_IsValidProp("m_vecOrigin[2]") || !TE_IsValidProp("m_vecAngles"))
    {
        ParticleError("TFParticleEffect properties are unavailable");
        return;
    }
    TE_WriteNum("m_iParticleSystemIndex", g_BlastParticle);
    TE_WriteNum("entindex", INVALID_PARTICLE_ENTITY);
    TE_WriteNum("m_iAttachType", PARTICLE_CUSTOM_ORIGIN);
    TE_WriteNum("m_iAttachmentPointIndex", 0);
    TE_WriteNum("m_bResetParticles", 0);
    TE_WriteNum("m_bCustomColors", 0);
    TE_WriteNum("m_bControlPoint1", 0);
    TE_WriteFloat("m_vecStart[0]", origin[0]);
    TE_WriteFloat("m_vecStart[1]", origin[1]);
    TE_WriteFloat("m_vecStart[2]", origin[2]);
    TE_WriteFloat("m_vecOrigin[0]", origin[0]);
    TE_WriteFloat("m_vecOrigin[1]", origin[1]);
    TE_WriteFloat("m_vecOrigin[2]", origin[2]);
    TE_WriteVector("m_vecAngles", angles);
    TE_SendToClient(client);
}

int GetPhlogAmmo(int client, int weapon)
{
    int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
    if (ammoType < 0 || ammoType >= GetEntPropArraySize(client, Prop_Send, "m_iAmmo"))
        return -1;
    return GetEntProp(client, Prop_Send, "m_iAmmo", _, ammoType);
}

// Player PostThink contains ItemPostFrame, where the engine processes the
// attack. SharedThink (including rage maintenance) has already run in PreThink.
public void OnPostThink(int client)
{
    g_PendingAttack[client] = false;
    g_SuppressedWeapon[client] = INVALID_ENT_REFERENCE;
    if (GetGameTime() < g_RetryAfter[client])
        return;

    if (g_TemporaryBuff[client] != INVALID_ENT_REFERENCE)
    {
        int previous = EntRefToEntIndex(g_TemporaryBuff[client]);
        if (previous != INVALID_ENT_REFERENCE && IsValidEntity(previous)
            && !BalanceRestoreDisabledAttribute(previous, BUFF_ATTRIBUTE, "buff"))
        {
            g_RetryAfter[client] = GetGameTime() + RETRY_DELAY;
            return;
        }
        g_TemporaryBuff[client] = INVALID_ENT_REFERENCE;
    }
    if (!IsPlayerAlive(client) || (GetClientButtons(client) & IN_ATTACK2) == 0)
    {
        g_FailedWeapon[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (!IsPhlog(weapon) || g_Enabled[client] != EntIndexToEntRef(weapon))
    {
        g_FailedWeapon[client] = INVALID_ENT_REFERENCE;
        return;
    }
    float nextAttack = GetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack");
    if (nextAttack > GetGameTime())
        return;

    // SecondaryAttack already rejects a fully submerged player before checking
    // the buff type, so no attribute change is needed until they resurface.
    if (GetEntProp(client, Prop_Data, "m_nWaterLevel") == 3)
    {
        g_FailedWeapon[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int reference = EntIndexToEntRef(weapon);
    if (g_FailedWeapon[client] == reference && GetGameTime() < g_FailedRetryAfter[client]
        && GetPhlogAmmo(client, weapon) <= g_FailedAmmo[client])
    {
        // A temporary cooldown prevents SecondaryAttack from activating Mmmph
        // while leaving the player's button state intact for ItemPostFrame.
        g_SuppressedWeapon[client] = reference;
        g_SuppressedPreviousAttack[client] = nextAttack;
        g_SuppressedUntil[client] = GetGameTime() + 0.1;
        SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", g_SuppressedUntil[client]);
        return;
    }

    // This lets the engine choose airblast over Mmmph for this attack only.
    if (!BalanceDisableAttribute(weapon, BUFF_ATTRIBUTE, "buff"))
    {
        g_RetryAfter[client] = GetGameTime() + RETRY_DELAY;
        return;
    }
    g_TemporaryBuff[client] = reference;
    g_PreviousAttack[client] = nextAttack;
    g_PendingAttack[client] = true;
}

public void OnPostThinkPost(int client)
{
    if (g_SuppressedWeapon[client] != INVALID_ENT_REFERENCE)
    {
        int suppressed = EntRefToEntIndex(g_SuppressedWeapon[client]);
        if (suppressed != INVALID_ENT_REFERENCE && IsValidEntity(suppressed)
            && GetEntPropFloat(suppressed, Prop_Send, "m_flNextSecondaryAttack") == g_SuppressedUntil[client])
            SetEntPropFloat(suppressed, Prop_Send, "m_flNextSecondaryAttack", g_SuppressedPreviousAttack[client]);
        g_SuppressedWeapon[client] = INVALID_ENT_REFERENCE;
    }
    if (!g_PendingAttack[client])
        return;
    g_PendingAttack[client] = false;

    int weapon = EntRefToEntIndex(g_TemporaryBuff[client]);
    if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
    {
        g_TemporaryBuff[client] = INVALID_ENT_REFERENCE;
        return;
    }

    // A successful normal airblast sets both the secondary state and a new
    // cooldown. Failed attacks, including insufficient ammo, do neither.
    bool fired = GetEntProp(weapon, Prop_Send, "m_iWeaponState") == FLAMETHROWER_STATE_SECONDARY
        && GetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack") > g_PreviousAttack[client];
    if (fired)
        g_FailedWeapon[client] = INVALID_ENT_REFERENCE;
    else
    {
        g_FailedWeapon[client] = EntIndexToEntRef(weapon);
        g_FailedAmmo[client] = GetPhlogAmmo(client, weapon);
        g_FailedRetryAfter[client] = GetGameTime() + FAILED_ATTACK_RETRY_DELAY;
    }
    if (BalanceRestoreDisabledAttribute(weapon, BUFF_ATTRIBUTE, "buff"))
        g_TemporaryBuff[client] = INVALID_ENT_REFERENCE;
    else
        g_RetryAfter[client] = GetGameTime() + RETRY_DELAY;

    if (fired && IsClientInGame(client))
    {
        float meter = GetEntPropFloat(client, Prop_Send, "m_flRageMeter");
        SetEntPropFloat(client, Prop_Send, "m_flRageMeter", meter * METER_REMAINING);
        ShowAirblast(client);
        // The Phlog's client-side weapon does not play the predicted airblast sound.
        if (!IsFakeClient(client))
            EmitSoundToClient(client, AIRBLAST_SOUND);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsPhlog(weapon))
    {
        char ammoCost[24], speed[24];
        BalanceFormatPercentChange(ammoCost, sizeof(ammoCost), AIRBLAST_COST_SCALE);
        BalanceFormatPercentChange(speed, sizeof(speed), SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Phlogistinator: %s movement speed while active; -66%% afterburn damage; airblast costs 30%% of current Mmmph and has %s ammo cost. Use the weapon taunt to activate Mmmph.", speed, ammoCost);
    }
}
