#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define POCKET_PISTOL_INDEX 773
#define FIRE_RATE_ATTRIBUTE "fire rate bonus"
#define CLIP_ATTRIBUTE "clip size penalty"
// GetMaxClip1 truncates 12 * 0.60 to seven rounds.
#define CLIP_SCALE 0.60

public Plugin myinfo =
{
    name = "Pretty Boy's Pocket Pistol Balance",
    author = "TF2 balance mod",
    description = "Remove the Pocket Pistol's fire rate bonus and reduce its clip",
    version = "1.0"
};

ArrayList g_Pistols;

public void OnPluginStart()
{
    g_Pistols = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Pistols.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Pistols.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Pistols.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreAttribute(weapon, FIRE_RATE_ATTRIBUTE, "fire_rate");
            BalanceRestoreAttribute(weapon, CLIP_ATTRIBUTE, "clip");
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsPocketPistol(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_handgun_scout_secondary")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == POCKET_PISTOL_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsPocketPistol(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    int index = g_Pistols.FindValue(reference);
    if (index != -1)
    {
        bool fire = BalanceRestoreAttribute(weapon, FIRE_RATE_ATTRIBUTE, "fire_rate");
        bool clip = BalanceRestoreAttribute(weapon, CLIP_ATTRIBUTE, "clip");
        if (!fire || !clip)
            return;
    }
    else
        g_Pistols.Push(reference);

    BalanceSetAttribute(weapon, FIRE_RATE_ATTRIBUTE, "fire_rate", 1.0);
    if (BalanceSetAttribute(weapon, CLIP_ATTRIBUTE, "clip", CLIP_SCALE))
    {
        // Applying the smaller clip to a loaded weapon must not leave extra rounds.
        char code[384];
        Format(code, sizeof(code),
            "local w=EntIndexToHScript(%d);if(w!=null){local max=w.GetMaxClip1();if(max>=0){if(w.Clip1()>max)w.SetClip1(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}",
            weapon);
        if (!BalanceAttributesRun(code))
            LogError("Could not clamp Pocket Pistol clip on entity %d", weapon);
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsPocketPistol(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Pretty Boy's Pocket Pistol: no fire rate bonus; 7-round clip.");
}
