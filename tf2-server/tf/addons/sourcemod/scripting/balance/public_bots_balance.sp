#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <commandline>
#include <tf2_stocks>

#define TEAM_MINIMUM 5
#define HUMAN_BOT_LIMIT 4
#define FILLER_NAME "BalanceFillBot"

public Plugin myinfo =
{
    name = "Public Team Bots",
    author = "TF2 balance mod",
    description = "Fill small public server teams with bots",
    version = "1.0"
};

bool g_Enabled;

public void OnPluginStart()
{
    g_Enabled = FindCommandLineParam("-balance_public_bots");
    if (g_Enabled)
        CreateTimer(1.0, MaintainTeams, _, TIMER_REPEAT);
}

public void OnConfigsExecuted()
{
    // The per-team manager owns its bots; the engine's quota is server-wide.
    if (g_Enabled)
        FindConVar("tf_bot_quota").IntValue = 0;
}

int FillerBotIndex(int client)
{
    if (!IsClientInGame(client) || !IsFakeClient(client))
        return -1;
    char name[MAX_NAME_LENGTH], expected[MAX_NAME_LENGTH];
    GetClientName(client, name, sizeof(name));
    for (int i = 0; i < TEAM_MINIMUM * 2; i++)
    {
        Format(expected, sizeof(expected), "%s%d", FILLER_NAME, i + 1);
        if (StrEqual(name, expected))
            return i;
    }
    return -1;
}

public void OnPluginEnd()
{
    if (!g_Enabled)
        return;
    for (int client = 1; client <= MaxClients; client++)
        if (FillerBotIndex(client) != -1)
            KickClient(client, "Team filler disabled");
}

public Action MaintainTeams(Handle timer)
{
    int total[4];
    int humans[4];
    bool used[TEAM_MINIMUM * 2];
    int connected;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client))
            continue;
        connected++;
        if (!IsClientInGame(client))
            continue;
        int filler = FillerBotIndex(client);
        if (filler != -1)
            used[filler] = true;
        int team = GetClientTeam(client);
        if (team != view_as<int>(TFTeam_Red) && team != view_as<int>(TFTeam_Blue))
            continue;
        total[team]++;
        if (!IsFakeClient(client))
            humans[team]++;
    }

    // Remove only our own bots when people join, or to leave a slot open.
    for (int client = 1; client <= MaxClients; client++)
    {
        if (FillerBotIndex(client) == -1)
            continue;
        int team = GetClientTeam(client);
        if ((team != view_as<int>(TFTeam_Red) && team != view_as<int>(TFTeam_Blue))
            || humans[team] >= HUMAN_BOT_LIMIT
            || total[team] > TEAM_MINIMUM || connected >= MaxClients)
        {
            KickClient(client, "Making room for players");
            return Plugin_Continue;
        }
    }

    if (connected >= MaxClients - 1)
        return Plugin_Continue;

    // Add one bot at a time so the engine has time to assign its team.
    int red = total[view_as<int>(TFTeam_Red)];
    int blue = total[view_as<int>(TFTeam_Blue)];
    int number = -1;
    for (int i = 0; i < sizeof(used); i++)
        if (!used[i])
        {
            number = i + 1;
            break;
        }
    if (number == -1)
        return Plugin_Continue;
    bool fillRed = humans[view_as<int>(TFTeam_Red)] < HUMAN_BOT_LIMIT && red < TEAM_MINIMUM;
    bool fillBlue = humans[view_as<int>(TFTeam_Blue)] < HUMAN_BOT_LIMIT && blue < TEAM_MINIMUM;
    if (fillRed && (red <= blue || !fillBlue))
        ServerCommand("tf_bot_add 1 red %s%d noquota", FILLER_NAME, number);
    else if (fillBlue)
        ServerCommand("tf_bot_add 1 blue %s%d noquota", FILLER_NAME, number);
    return Plugin_Continue;
}
