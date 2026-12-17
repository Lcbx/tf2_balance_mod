#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <commandline>
#include <tf2_stocks>

#define TEAM_MINIMUM 9
#define HUMAN_BOT_LIMIT 5
#define FILLER_NAME "BalanceFillBot"

public Plugin myinfo =
{
    name = "Public Team Bots",
    author = "TF2 balance mod",
    description = "Fill small public server teams with bots",
    version = "1.0"
};

bool g_Enabled;
bool g_MapReady;
bool g_CheckQueued;
int g_MapGeneration;
int g_PendingAdd;
int g_PendingTeam;
int g_PendingKick;
int g_MedicTeam;
bool g_AddCommandComplete;
bool g_AddBlocked[4];

void ResetAddBlocks()
{
    g_AddBlocked[view_as<int>(TFTeam_Red)] = false;
    g_AddBlocked[view_as<int>(TFTeam_Blue)] = false;
}

public void OnPluginStart()
{
    g_Enabled = FindCommandLineParam("-balance_public_bots");
    if (g_Enabled)
    {
        RegServerCmd("sm_public_bots_add_complete", OnBotAddComplete);
        HookEvent("player_team", OnTeamChanged, EventHookMode_Post);
        HookEvent("player_changeclass", OnPopulationChanged, EventHookMode_Post);
        HookEvent("player_spawn", OnPopulationChanged, EventHookMode_Post);
    }
}

public void OnConfigsExecuted()
{
    // The per-team manager owns its bots; the engine's quota is server-wide.
    if (g_Enabled)
    {
        FindConVar("tf_bot_quota").IntValue = 0;
        g_MapReady = true;
        QueueTeamCheck();
    }
}

public void OnMapEnd()
{
    g_MapReady = false;
    g_CheckQueued = false;
    g_PendingAdd = 0;
    g_PendingTeam = 0;
    g_PendingKick = 0;
    g_MedicTeam = 0;
    g_AddCommandComplete = false;
    ResetAddBlocks();
    g_MapGeneration++;
}

void QueueTeamCheck()
{
    if (!g_Enabled || !g_MapReady || g_CheckQueued)
        return;
    g_CheckQueued = true;
    RequestFrame(MaintainTeams, g_MapGeneration);
}

public void OnClientConnected(int client)
{
    QueueTeamCheck();
}

public void OnClientPutInServer(int client)
{
    if (!IsFakeClient(client))
        ResetAddBlocks();
    QueueTeamCheck();
}

public void OnClientDisconnect(int client)
{
    if (IsClientInGame(client) && FillerBotIndex(client) == -1)
        ResetAddBlocks();
}

public void OnClientDisconnect_Post(int client)
{
    if (client == g_PendingKick)
        g_PendingKick = 0;
    QueueTeamCheck();
}

public void OnPopulationChanged(Event event, const char[] name, bool dontBroadcast)
{
    QueueTeamCheck();
}

public void OnTeamChanged(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client && IsClientInGame(client) && FillerBotIndex(client) == -1)
        ResetAddBlocks();
    QueueTeamCheck();
}

// This command follows tf_bot_add in the server command buffer.
public Action OnBotAddComplete(int args)
{
    if (args != 2)
        return Plugin_Handled;
    char arg[16];
    GetCmdArg(1, arg, sizeof(arg));
    int generation = StringToInt(arg);
    GetCmdArg(2, arg, sizeof(arg));
    int number = StringToInt(arg);
    if (!g_MapReady || generation != g_MapGeneration || number != g_PendingAdd)
        return Plugin_Handled;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (FillerBotIndex(client) == number - 1)
        {
            g_AddCommandComplete = true;
            QueueTeamCheck();
            return Plugin_Handled;
        }
    }
    g_AddBlocked[g_PendingTeam] = true;
    g_PendingAdd = 0;
    g_PendingTeam = 0;
    LogError("Could not add filler bot %d; waiting for the next population change", number);
    QueueTeamCheck();
    return Plugin_Handled;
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

public void MaintainTeams(int generation)
{
    if (generation != g_MapGeneration || !g_MapReady)
        return;
    g_CheckQueued = false;
    if (g_PendingKick)
        return;
    if (g_PendingAdd)
    {
        if (!g_AddCommandComplete)
            return;
        bool assigned;
        bool found;
        int pendingClient;
        for (int client = 1; client <= MaxClients; client++)
        {
            if (FillerBotIndex(client) != g_PendingAdd - 1)
                continue;
            found = true;
            pendingClient = client;
            int team = GetClientTeam(client);
            assigned = team == view_as<int>(TFTeam_Red) || team == view_as<int>(TFTeam_Blue);
            break;
        }
        if (!found)
        {
            LogError("Filler bot %d disconnected before joining a team", g_PendingAdd);
            g_AddBlocked[g_PendingTeam] = true;
            g_PendingAdd = 0;
            g_PendingTeam = 0;
            g_AddCommandComplete = false;
        }
        else if (!assigned)
        {
            LogError("Filler bot %d could not join team %d", g_PendingAdd, g_PendingTeam);
            g_AddBlocked[g_PendingTeam] = true;
            g_PendingAdd = 0;
            g_PendingTeam = 0;
            g_AddCommandComplete = false;
            g_PendingKick = pendingClient;
            KickClient(pendingClient, "Could not join a team");
            return;
        }
        else
        {
            // A successful addition can make a previously rejected team viable.
            ResetAddBlocks();
            g_PendingAdd = 0;
            g_PendingTeam = 0;
            g_AddCommandComplete = false;
        }
    }
    int total[4];
    int humans[4];
    int botMedics[4];
    int fillerCandidate[4];
    int fillerMedic[4];
    bool used[TEAM_MINIMUM * 2];
    int connected;
    int fillerCount;
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client))
            continue;
        connected++;
        if (!IsClientInGame(client))
            continue;
        int filler = FillerBotIndex(client);
        if (filler != -1)
        {
            used[filler] = true;
            fillerCount++;
        }
        int team = GetClientTeam(client);
        if (team != view_as<int>(TFTeam_Red) && team != view_as<int>(TFTeam_Blue))
            continue;
        total[team]++;
        if (!IsFakeClient(client))
            humans[team]++;
        else
        {
            if (TF2_GetPlayerClass(client) == TFClass_Medic)
            {
                botMedics[team]++;
                if (filler != -1)
                    fillerMedic[team] = client;
            }
            else if (filler != -1)
                fillerCandidate[team] = client;
        }
    }

    int redTeam = view_as<int>(TFTeam_Red);
    int blueTeam = view_as<int>(TFTeam_Blue);
    if (total[redTeam] < total[blueTeam])
        g_MedicTeam = redTeam;
    else if (total[blueTeam] < total[redTeam])
        g_MedicTeam = blueTeam;
    else if (g_MedicTeam && botMedics[g_MedicTeam] == 0)
        g_MedicTeam = 0;
    int disadvantaged = g_MedicTeam;

    // Reuse a filler already on the team when it has no bot Medic.
    if (disadvantaged && botMedics[disadvantaged] == 0 && fillerCandidate[disadvantaged])
    {
        int client = fillerCandidate[disadvantaged];
        SetEntProp(client, Prop_Send, "m_iDesiredPlayerClass", view_as<int>(TFClass_Medic));
        TF2_RespawnPlayer(client);
        botMedics[disadvantaged]++;
        fillerMedic[disadvantaged] = client;
    }

    // Remove only our own bots when people join, or to leave a slot open.
    for (int client = 1; client <= MaxClients; client++)
    {
        if (FillerBotIndex(client) == -1)
            continue;
        int team = GetClientTeam(client);
        bool reservedMedic = team == disadvantaged && client == fillerMedic[team]
            && botMedics[team] == 1;
        if ((team != view_as<int>(TFTeam_Red) && team != view_as<int>(TFTeam_Blue))
            || ((!reservedMedic) && (humans[team] >= HUMAN_BOT_LIMIT
                || total[team] > TEAM_MINIMUM))
            || (connected >= MaxClients && (!reservedMedic || fillerCount == 1)))
        {
            KickClient(client, "Making room for players");
            g_PendingKick = client;
            return;
        }
    }

    if (connected >= MaxClients - 1)
        return;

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
        return;
    g_PendingAdd = number;
    g_AddCommandComplete = false;
    if (disadvantaged && botMedics[disadvantaged] == 0 && !g_AddBlocked[disadvantaged])
    {
        g_PendingTeam = disadvantaged;
        ServerCommand("tf_bot_add 1 medic %s %s%d noquota",
            disadvantaged == redTeam ? "red" : "blue", FILLER_NAME, number);
    }
    else
    {
        bool fillRed = !g_AddBlocked[redTeam] && humans[redTeam] < HUMAN_BOT_LIMIT && red < TEAM_MINIMUM;
        bool fillBlue = !g_AddBlocked[blueTeam] && humans[blueTeam] < HUMAN_BOT_LIMIT && blue < TEAM_MINIMUM;
        if (fillRed && (red <= blue || !fillBlue))
        {
            g_PendingTeam = redTeam;
            ServerCommand("tf_bot_add 1 red %s%d noquota", FILLER_NAME, number);
        }
        else if (fillBlue)
        {
            g_PendingTeam = blueTeam;
            ServerCommand("tf_bot_add 1 blue %s%d noquota", FILLER_NAME, number);
        }
        else
        {
            g_PendingAdd = 0;
            return;
        }
    }
    ServerCommand("sm_public_bots_add_complete %d %d", g_MapGeneration, number);
}
