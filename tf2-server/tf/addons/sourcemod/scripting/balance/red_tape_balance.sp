#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include "balance_common.spinc"

#define RECORDER_INDEX 810
#define PROMO_RECORDER_INDEX 831
#define REVERSE_ATTRIBUTE "sapper degenerates buildings"
#define HEALTH_ATTRIBUTE "sapper health bonus"
#define HEALTH_MULTIPLIER 1.5
#define SAPPER_DURATION 20.0
#define DECAY_INTERVAL 1.0

public Plugin myinfo =
{
    name = "Red-Tape Recorder Balance",
    author = "TF2 balance mod",
    description = "Disable buildings without damaging them for up to 20 seconds",
    version = "1.0"
};

ArrayList g_Recorders;
ArrayList g_Sappers;
int g_DecayingSapper = INVALID_ENT_REFERENCE;

public void OnPluginStart()
{
    g_Recorders = new ArrayList();
    g_Sappers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_sapped_object", OnSappedObject, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));

    HookExistingBuildings("obj_sentrygun");
    HookExistingBuildings("obj_dispenser");
    HookExistingBuildings("obj_teleporter");
    RequestFrame(TrackExistingSappers);
    CreateTimer(0.5, ScanSappers, _, TIMER_REPEAT);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Recorders.Clear();
    g_Sappers.Clear();
    g_DecayingSapper = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    // Remove timed sappers before restoring their owner's reverse-construction attribute.
    for (int i = 0; i < g_Sappers.Length; i++)
    {
        int sapper = EntRefToEntIndex(g_Sappers.Get(i));
        if (sapper != INVALID_ENT_REFERENCE && IsValidEntity(sapper))
            RemoveEntity(sapper);
    }
    for (int i = 0; i < g_Recorders.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Recorders.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreAttribute(weapon, REVERSE_ATTRIBUTE, "reverse");
            BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health");
        }
    }
    BalanceAttributesShutdown();
}

bool IsRecorder(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || (!StrEqual(classname, "tf_weapon_sapper") && !StrEqual(classname, "tf_weapon_builder"))
        || !HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex"))
        return false;
    int definition = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return definition == RECORDER_INDEX || definition == PROMO_RECORDER_INDEX;
}

int FindRecorder(int client)
{
    int slots = GetEntPropArraySize(client, Prop_Send, "m_hMyWeapons");
    for (int i = 0; i < slots; i++)
    {
        int weapon = GetEntPropEnt(client, Prop_Send, "m_hMyWeapons", i);
        if (IsRecorder(weapon))
            return weapon;
    }
    return -1;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;
    int weapon = FindRecorder(client);
    if (!IsRecorder(weapon))
        return;

    BalancePruneEntityRefs(g_Recorders);
    int reference = EntIndexToEntRef(weapon);
    int index = g_Recorders.FindValue(reference);
    if (index != -1)
    {
        if (!BalanceRestoreAttribute(weapon, REVERSE_ATTRIBUTE, "reverse"))
            return;
        if (!BalanceRestoreAttribute(weapon, HEALTH_ATTRIBUTE, "health"))
            return;
        g_Recorders.Erase(index);
    }
    // Track even a partial application, so unload restores any owned attribute.
    g_Recorders.Push(reference);
    BalanceSetAttribute(weapon, REVERSE_ATTRIBUTE, "reverse", 0.0);
    BalanceApplyAttributeMultiplier(weapon, HEALTH_ATTRIBUTE, "health", HEALTH_MULTIPLIER);
}

void HookExistingBuildings(const char[] classname)
{
    int entity = -1;
    while ((entity = FindEntityByClassname(entity, classname)) != -1)
        SDKHook(entity, SDKHook_OnTakeDamage, OnBuildingDamage);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "obj_sentrygun") || StrEqual(classname, "obj_dispenser")
        || StrEqual(classname, "obj_teleporter"))
        SDKHook(entity, SDKHook_OnTakeDamage, OnBuildingDamage);
}

public Action OnBuildingDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype)
{
    if ((attacker > MaxClients && IsValidEntity(attacker) && g_Sappers.FindValue(EntIndexToEntRef(attacker)) != -1)
        || (inflictor > MaxClients && IsValidEntity(inflictor) && g_Sappers.FindValue(EntIndexToEntRef(inflictor)) != -1))
        return Plugin_Handled;
    return Plugin_Continue;
}

public void OnSappedObject(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client && IsClientInGame(client) && FindRecorder(client) != -1)
        TrackSapper(event.GetInt("sapperid"));
}

public void TrackExistingSappers(any unused)
{
    int sapper = -1;
    while ((sapper = FindEntityByClassname(sapper, "obj_attachment_sapper")) != -1)
    {
        if (g_Sappers.FindValue(EntIndexToEntRef(sapper)) != -1
            || GetEntProp(sapper, Prop_Send, "m_bPlacing"))
            continue;
        int client = GetEntPropEnt(sapper, Prop_Send, "m_hBuilder");
        if (client > 0 && client <= MaxClients && IsClientInGame(client)
            && FindRecorder(client) != -1)
            TrackSapper(sapper);
    }
}

public Action ScanSappers(Handle timer)
{
    TrackExistingSappers(0);
    return Plugin_Continue;
}

void TrackSapper(int sapper)
{
    if (sapper <= MaxClients || !IsValidEntity(sapper))
        return;
    int reference = EntIndexToEntRef(sapper);
    if (g_Sappers.FindValue(reference) != -1)
        return;
    g_Sappers.Push(reference);
    SDKHook(sapper, SDKHook_OnTakeDamage, OnSapperDamage);
    DataPack data = new DataPack();
    data.WriteCell(reference);
    data.WriteFloat(GetGameTime());
    data.WriteFloat(float(GetEntProp(sapper, Prop_Data, "m_iHealth")) / SAPPER_DURATION);
    CreateTimer(DECAY_INTERVAL, DecaySapper, data, TIMER_REPEAT | TIMER_DATA_HNDL_CLOSE | TIMER_FLAG_NO_MAPCHANGE);
}

public Action OnSapperDamage(int victim, int &attacker, int &inflictor, float &damage,
    int &damageType, int &weapon, float damageForce[3], float damagePosition[3])
{
    // TF2 mirrors sapper damage between linked teleporters; each tracked
    // sapper already has its own decay timer.
    if (g_DecayingSapper != INVALID_ENT_REFERENCE)
        return EntIndexToEntRef(victim) == g_DecayingSapper ? Plugin_Continue : Plugin_Handled;
    return Plugin_Continue;
}

public Action DecaySapper(Handle timer, DataPack data)
{
    data.Reset();
    int reference = data.ReadCell();
    float start = data.ReadFloat();
    float rate = data.ReadFloat();
    int sapper = EntRefToEntIndex(reference);
    if (sapper == INVALID_ENT_REFERENCE || !IsValidEntity(sapper))
    {
        int index = g_Sappers.FindValue(reference);
        if (index != -1) g_Sappers.Erase(index);
        return Plugin_Stop;
    }

    bool expired = GetGameTime() - start >= SAPPER_DURATION;
    float damage = expired ? 10000.0 : rate * DECAY_INTERVAL;
    int parent = GetEntPropEnt(sapper, Prop_Send, "m_hBuiltOnEntity");
    if (parent <= MaxClients || !IsValidEntity(parent))
        parent = 0;
    int health = GetEntProp(sapper, Prop_Data, "m_iHealth");
    char code[512];
    Format(code, sizeof(code),
        "local s=EntIndexToHScript(%d);local a=EntIndexToHScript(%d);if(s!=null && a!=null){s.TakeDamageCustom(a,a,null,Vector(0,0,0),s.GetOrigin(),%.4f,128,4);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
        sapper, parent, damage);
    g_DecayingSapper = reference;
    if (!BalanceAttributesRun(code))
        LogError("Could not apply Red-Tape Recorder decay to entity %d", sapper);
    g_DecayingSapper = INVALID_ENT_REFERENCE;
    if (expired && EntRefToEntIndex(reference) != INVALID_ENT_REFERENCE && IsValidEntity(sapper))
    {
        // Guarantee expiry even if the server rejects the custom damage.
        if (GetEntProp(sapper, Prop_Data, "m_iHealth") >= health)
            LogError("Red-Tape Recorder decay did not destroy sapper %d; removing it", sapper);
        int index = g_Sappers.FindValue(reference);
        if (index != -1) g_Sappers.Erase(index);
        RemoveEntity(sapper);
        return Plugin_Stop;
    }
    return Plugin_Continue;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsRecorder(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Red-Tape Recorder: does no damage, takes an extra swing to remove, lasts up to %.0f seconds.", SAPPER_DURATION);
}
