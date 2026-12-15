#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define PANIC_ATTACK_INDEX 1153
#define CONSECUTIVE_ATTRIBUTE "mult_spread_scales_consecutive"
#define SPREAD_ATTRIBUTE "spread penalty"
#define SPREAD_PER_MISSING_SHELL 0.15

public Plugin myinfo =
{
    name = "Panic Attack Balance",
    author = "TF2 balance mod",
    description = "Scale spread with missing shells",
    version = "1.0"
};

ArrayList g_PanicAttacks;
int g_LastWeapon[MAXPLAYERS + 1];
int g_LastClip[MAXPLAYERS + 1];
float g_NextRetry[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_PanicAttacks = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_PanicAttacks.Clear();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        g_NextRetry[client] = 0.0;
    }
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_PanicAttacks.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_PanicAttacks.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive");
            BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread");
            ChangeEdictState(weapon);
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
    {
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        g_NextRetry[client] = 0.0;
    }
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void OnClientDisconnect(int client)
{
    g_LastWeapon[client] = INVALID_ENT_REFERENCE;
    g_NextRetry[client] = 0.0;
}

bool IsPanicAttack(int weapon)
{
    return weapon > MaxClients && IsValidEntity(weapon)
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == PANIC_ATTACK_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    TFClassType class = TF2_GetPlayerClass(client);
    if (class != TFClass_Soldier && class != TFClass_Pyro
        && class != TFClass_Heavy && class != TFClass_Engineer)
        return;

    int slot = class == TFClass_Engineer ? TFWeaponSlot_Primary : TFWeaponSlot_Secondary;
    int weapon = GetPlayerWeaponSlot(client, slot);
    if (!IsPanicAttack(weapon))
        return;
    BalancePruneEntityRefs(g_PanicAttacks);

    int reference = EntIndexToEntRef(weapon);
    if (g_PanicAttacks.FindValue(reference) == -1)
        g_PanicAttacks.Push(reference);
    else
    {
        bool restoredConsecutive = BalanceRestoreAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive");
        bool restoredSpread = BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread");
        if (!restoredConsecutive || !restoredSpread)
            return;
    }

    // The consecutive-shot attribute is additive; zero disables its spread scaling.
    if (!BalanceSetAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive", 0.0))
        return;
    if (BalanceSetAttribute(weapon, SPREAD_ATTRIBUTE, "spread", 1.0))
    {
        g_LastWeapon[client] = INVALID_ENT_REFERENCE;
        UpdateSpread(weapon);
    }
}

// Recheck the maximum before firing in case an upgrade changed the clip size.
public Action OnPlayerRunCmd(int client, int &buttons)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client))
        return Plugin_Continue;
    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (!IsPanicAttack(weapon))
        return Plugin_Continue;

    int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
    bool canFire = (buttons & IN_ATTACK) != 0 && clip > 0
        && GetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack") <= GetGameTime();
    SyncSpread(client, weapon, canFire);
    return Plugin_Continue;
}

// PlayerRunCmdPost runs after the shot has consumed its shell. Prepare the
// attribute for the next shot using the new clip count.
public void OnPlayerRunCmdPost(int client, int buttons)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client))
        return;
    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (IsPanicAttack(weapon))
        SyncSpread(client, weapon, false);
}

// Also observe shell insertions and changes that happen outside a user command.
public void OnGameFrame()
{
    for (int i = 0; i < g_PanicAttacks.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_PanicAttacks.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;
        int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
        if (client > 0 && client <= MaxClients && IsClientInGame(client) && IsPlayerAlive(client))
            SyncSpread(client, weapon, false);
    }
}

void SyncSpread(int client, int weapon, bool force)
{
    int reference = EntIndexToEntRef(weapon);
    if (g_PanicAttacks.FindValue(reference) == -1 || GetGameTime() < g_NextRetry[client])
        return;
    int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
    if (reference != g_LastWeapon[client] || clip != g_LastClip[client] || force)
    {
        if (UpdateSpread(weapon))
        {
            g_LastWeapon[client] = reference;
            g_LastClip[client] = clip;
        }
        else
            g_NextRetry[client] = GetGameTime() + 1.0;
    }
}

// Spread is 1.0 at full clip, plus the penalty for each missing shell.
// Keep the helper's original value and update its recorded applied value so
// BalanceRestoreAttribute can still safely restore it on reload or unload.
bool UpdateSpread(int weapon)
{
    char scopeKey[224];
    if (!BalanceAttributesKey("spread", scopeKey, sizeof(scopeKey)))
        return false;
    char code[1536];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null){local s=w.GetScriptScope();local k=\"%s\";local a=\"%s\";if(s!=null && (k in s)){local r=s[k];local v=w.GetAttribute(a,-999.0);local max=w.GetMaxClip1();local clip=w.Clip1();if(r.attribute==a && v>r.applied-0.0001 && v<r.applied+0.0001 && max>=0 && clip>=0){local missing=max-clip;if(missing<0)missing=0;local n=1.0+missing*%.8f;if(v<n-0.0001 || v>n+0.0001)w.AddAttribute(a,n,-1.0);local x=w.GetAttribute(a,-999.0);if(x>n-0.0001 && x<n+0.0001){r.applied=n;self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}}",
        weapon, scopeKey, SPREAD_ATTRIBUTE, SPREAD_PER_MISSING_SHELL);
    if (BalanceAttributesRun(code))
    {
        // The runtime attribute lives in a dynamically allocated vector; mark
        // the weapon dirty so client-side predicted pellet effects see updates.
        ChangeEdictState(weapon);
        return true;
    }
    LogError("Could not update Panic Attack spread on entity %d", weapon);
    return false;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (IsPanicAttack(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Panic Attack: %.0f%% more spread per missing shell; no consecutive-shot spread increase.", SPREAD_PER_MISSING_SHELL * 100.0);
}
