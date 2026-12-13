#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"
#include "balance_jar_resupply.spinc"

public Plugin myinfo =
{
    name = "Mad Milk Resupply Balance",
    author = "TF2 balance mod",
    description = "Prevent Mad Milk from refilling at resupply cabinets",
    version = "1.0"
};

public void OnPluginStart()
{
    BalanceJarResupplyStart();
}

bool BalanceIsResupplyProtectedJar(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_jar_milk")
        || !HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 222 || item == 1121;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsResupplyProtectedJar(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Mad Milk does not refill at resupply cabinets.");
}
