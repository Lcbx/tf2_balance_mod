#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_common.spinc"

#define EATING_TIME_SCALE 0.5
#define BASE_WEAPON_TAUNT 0
#define BITE_INTERVAL 0.5

public Plugin myinfo =
{
    name = "Dalokohs Bar Balance",
    author = "TF2 balance mod",
    description = "Halve the Dalokohs Bar eating time",
    version = "1.0"
};

int g_Weapon[MAXPLAYERS + 1];
float g_EndTime[MAXPLAYERS + 1];
float g_NextBite[MAXPLAYERS + 1];

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
        g_EndTime[client] = 0.0;
}

public void OnPluginEnd()
{
    BalanceAttributesShutdown();
}

public void OnClientDisconnect(int client)
{
    g_EndTime[client] = 0.0;
}

bool IsChocolate(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_lunchbox"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 159 || item == 433;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsChocolate(weapon))
    {
        char duration[24];
        BalanceFormatPercentChange(duration, sizeof(duration), EATING_TIME_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Dalokohs Bar / Fishcake: %s eating time.", duration);
    }
}

public void TF2_OnConditionAdded(int client, TFCond condition)
{
    if (condition == TFCond_Taunting && BalanceIsClass(client, TFClass_Heavy)
        && IsChocolate(GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon")))
        RequestFrame(StartEating, GetClientUserId(client));
}

public void TF2_OnConditionRemoved(int client, TFCond condition)
{
    if (condition == TFCond_Taunting)
        g_EndTime[client] = 0.0;
}

public void StartEating(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client)
        || !TF2_IsPlayerInCondition(client, TFCond_Taunting)
        || GetEntProp(client, Prop_Send, "m_iTauntIndex") != BASE_WEAPON_TAUNT)
        return;
    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (!IsChocolate(weapon))
        return;

    // The engine exposes the end and next bite times through VScript, but not
    // as sendprops. Encode them in the temporary script entity's targetname.
    if (!BalanceAttributesRun("self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");"))
        return;
    int script = EntRefToEntIndex(g_BalanceAttributeScriptRef);
    char code[256];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null)self.__KeyValueFromString(\"targetname\",format(\"%%f,%%f\",p.GetTauntRemoveTime(),p.GetTauntAttackTime()));", client);
    DispatchKeyValue(script, "targetname", "pending");
    SetVariantString(code);
    if (!AcceptEntityInput(script, "RunScriptCode"))
        return;
    char result[64], parts[2][32];
    GetEntPropString(script, Prop_Data, "m_iName", result, sizeof(result));
    if (ExplodeString(result, ",", parts, sizeof(parts), sizeof(parts[])) != 2)
        return;
    float now = GetGameTime();
    float originalEnd = StringToFloat(parts[0]);
    float originalBite = StringToFloat(parts[1]);
    if (originalEnd <= now || originalBite <= now || originalBite > now + 1.1)
        return;

    g_Weapon[client] = EntIndexToEntRef(weapon);
    g_EndTime[client] = now + (originalEnd - now) * EATING_TIME_SCALE;
    g_NextBite[client] = now + (originalBite - now) * EATING_TIME_SCALE;
    // PrimaryAttack sets this separately from the taunt's end time.
    float nextAttack = GetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack");
    if (FloatAbs(nextAttack - (originalEnd + 0.1)) < 0.1)
        SetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack", g_EndTime[client] + 0.1);
}

public void OnGameFrame()
{
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_EndTime[client] <= 0.0)
            continue;
        int weapon = EntRefToEntIndex(g_Weapon[client]);
        if (!IsClientInGame(client) || !IsPlayerAlive(client)
            || !TF2_IsPlayerInCondition(client, TFCond_Taunting)
            || weapon == INVALID_ENT_REFERENCE || !IsChocolate(weapon)
            || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        {
            g_EndTime[client] = 0.0;
            continue;
        }
        if (now >= g_EndTime[client])
        {
            g_EndTime[client] = 0.0;
            TF2_RemoveCondition(client, TFCond_Taunting);
        }
        else if (now >= g_NextBite[client])
        {
            // Calling the engine's own bite preserves healing and health buff.
            char code[256];
            Format(code, sizeof(code),
                "local p=EntIndexToHScript(%d);if(p!=null){p.DoTauntAttack();self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}", client);
            if (!BalanceAttributesRun(code))
            {
                g_EndTime[client] = 0.0;
                LogError("Could not apply accelerated Dalokohs bite for client %d", client);
                continue;
            }
            g_NextBite[client] += BITE_INTERVAL;
        }
    }
}
