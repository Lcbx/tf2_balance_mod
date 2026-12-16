#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define RECHARGE_SECONDS 15.0
#define BASE_RECHARGE_SECONDS 5.1
#define DAMAGE_FOR_RECHARGE 300.0
#define RECHARGE_ATTRIBUTE "effect bar recharge rate increased"

public Plugin myinfo =
{
    name = "Flying Guillotine Balance",
    author = "TF2 balance mod",
    description = "Recharge the Flying Guillotine over time and by dealing damage",
    version = "1.0"
};

ArrayList g_Guillotines;
int g_TouchProjectile[MAXPLAYERS + 1];
int g_TouchWeapon[MAXPLAYERS + 1];
float g_TouchDeadline[MAXPLAYERS + 1];
float g_TouchDamage[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Guillotines = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_hurt", OnPlayerHurt, EventHookMode_Post);
    HookEvent("npc_hurt", OnNpcHurt, EventHookMode_Post);
    int projectile = -1;
    while ((projectile = FindEntityByClassname(projectile, "tf_projectile_cleaver")) != -1)
        HookCleaver(projectile);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Guillotines.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_TouchProjectile[client] = INVALID_ENT_REFERENCE;
}

public void OnClientDisconnect(int client)
{
    g_TouchProjectile[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Guillotines.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Guillotines.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, RECHARGE_ATTRIBUTE, "recharge");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsGuillotine(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_cleaver")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && (GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == 812
            || GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == 833);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsGuillotine(weapon))
        return;
    BalancePruneEntityRefs(g_Guillotines);
    int reference = EntIndexToEntRef(weapon);
    if (g_Guillotines.FindValue(reference) == -1)
        g_Guillotines.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, RECHARGE_ATTRIBUTE, "recharge"))
        return;
    BalanceApplyAttributeMultiplier(weapon, RECHARGE_ATTRIBUTE, "recharge",
        RECHARGE_SECONDS / BASE_RECHARGE_SECONDS);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_projectile_cleaver"))
        HookCleaver(entity);
}

void HookCleaver(int projectile)
{
    SDKHook(projectile, SDKHook_Touch, OnCleaverTouch);
    SDKHook(projectile, SDKHook_TouchPost, OnCleaverTouchPost);
}

public Action OnCleaverTouch(int projectile, int victim)
{
    if (victim < 1 || victim > MaxClients || !IsClientInGame(victim)
        || !HasEntProp(projectile, Prop_Send, "m_hLauncher")
        || !HasEntProp(projectile, Prop_Send, "m_hThrower"))
        return Plugin_Continue;
    int weapon = GetEntPropEnt(projectile, Prop_Send, "m_hLauncher");
    int owner = GetEntPropEnt(projectile, Prop_Send, "m_hThrower");
    if (!IsGuillotine(weapon) || owner < 1 || owner > MaxClients || !IsClientInGame(owner)
        || GetClientTeam(owner) == GetClientTeam(victim)
        || !HasEntProp(weapon, Prop_Send, "m_flEffectBarRegenTime"))
        return Plugin_Continue;

    // TF2 subtracts a flat 1.5 seconds on distant hits before dealing damage.
    // Preserve the deadline through the touch and apply damage earned during it afterwards.
    g_TouchProjectile[owner] = EntIndexToEntRef(projectile);
    g_TouchWeapon[owner] = EntIndexToEntRef(weapon);
    g_TouchDeadline[owner] = GetEntPropFloat(weapon, Prop_Send, "m_flEffectBarRegenTime");
    g_TouchDamage[owner] = 0.0;
    return Plugin_Continue;
}

public void OnCleaverTouchPost(int projectile, int victim)
{
    if (!HasEntProp(projectile, Prop_Send, "m_hThrower"))
        return;
    int owner = GetEntPropEnt(projectile, Prop_Send, "m_hThrower");
    if (owner < 1 || owner > MaxClients || g_TouchProjectile[owner] != EntIndexToEntRef(projectile))
        return;
    g_TouchProjectile[owner] = INVALID_ENT_REFERENCE;
    int weapon = EntRefToEntIndex(g_TouchWeapon[owner]);
    if (!IsGuillotine(weapon))
        return;
    float deadline = g_TouchDeadline[owner];
    if (deadline > GetGameTime())
    {
        SetEntPropFloat(weapon, Prop_Send, "m_flEffectBarRegenTime", deadline);
        ReduceRecharge(weapon, g_TouchDamage[owner]);
    }
}

void ReduceRecharge(int weapon, float damage)
{
    if (damage <= 0.0 || !HasEntProp(weapon, Prop_Send, "m_flEffectBarRegenTime"))
        return;
    float now = GetGameTime();
    float deadline = GetEntPropFloat(weapon, Prop_Send, "m_flEffectBarRegenTime");
    if (deadline <= now)
        return;
    deadline -= damage * RECHARGE_SECONDS / DAMAGE_FOR_RECHARGE;
    // Zero disables regeneration; a deadline in the past completes it next tick.
    if (deadline <= now)
        deadline = now > 0.001 ? now - 0.001 : 0.001;
    SetEntPropFloat(weapon, Prop_Send, "m_flEffectBarRegenTime", deadline);
}

void CreditDamage(int attacker, int victim, float damage)
{
    if (attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker)
        || victim <= 0 || !IsValidEntity(victim) || attacker == victim || damage <= 0.0
        || !HasEntProp(victim, Prop_Send, "m_iTeamNum")
        || GetClientTeam(attacker) == GetEntProp(victim, Prop_Send, "m_iTeamNum"))
        return;
    int weapon = GetPlayerWeaponSlot(attacker, TFWeaponSlot_Secondary);
    if (!IsGuillotine(weapon))
        return;
    if (g_TouchProjectile[attacker] != INVALID_ENT_REFERENCE
        && g_TouchWeapon[attacker] == EntIndexToEntRef(weapon))
        g_TouchDamage[attacker] += damage;
    else
        ReduceRecharge(weapon, damage);
}

public void OnPlayerHurt(Event event, const char[] name, bool dontBroadcast)
{
    CreditDamage(GetClientOfUserId(event.GetInt("attacker")),
        GetClientOfUserId(event.GetInt("userid")), float(event.GetInt("damageamount")));
}

public void OnNpcHurt(Event event, const char[] name, bool dontBroadcast)
{
    CreditDamage(GetClientOfUserId(event.GetInt("attacker_player")),
        event.GetInt("entindex"), float(event.GetInt("damageamount")));
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsGuillotine(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Flying Guillotine: 15-second recharge; damage reduces it (300 damage for a full charge). No long-distance recharge bonus.");
}
