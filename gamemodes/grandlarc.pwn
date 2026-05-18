//----------------------------------------------------------
//
//  GRAND LARCENY  1.0
//  A freeroam gamemode for SA-MP 0.3
//
//----------------------------------------------------------

#include <a_samp>
#include <core>
#include <float>
#include "../include/gl_common.inc"
#include "../include/gl_spawns.inc"

#pragma tabsize 0

//----------------------------------------------------------

#define COLOR_WHITE 		0xFFFFFFFF
#define COLOR_NORMAL_PLAYER 0xFFBB7777


#define Team_RPG 	0
#define Team_BIKERS 	1
#define Team_RUSTLER 	2
#define Team_DEFENDER	 3

new total_vehicles_from_files=0;

// Class selection globals
new gPlayerTeamSelection[MAX_PLAYERS];
new gPlayerHasTeamSelected[MAX_PLAYERS];
new gPlayerLastTeamSelectionTick[MAX_PLAYERS];

new Text:txtClassSelHelper;
new Text:txtRPG;
new Text:txtBikers;
new Text:txtRustler;
new Text:txtDefender;

new gRpgPickup;
new gRpgPickup2;
new gSniperPickup;
new gSniperPickup2;
new gSniperPickup3;
new gM4Pickup;
new gArmorPickup;

new Float:gFallStartZ[MAX_PLAYERS];
new bool:gIsFalling[MAX_PLAYERS];
new Float:gPlayerLastZ[MAX_PLAYERS];

new gWeaponKills[47]; // Weapon IDs in GTA:SA are 0..46


//new thisanimid=0;
//new lastanimid=0;

//----------------------------------------------------------

main()
{
	print("\n---------------------------------------");
	print("Running RPG vs Bikes\n");
	print("---------------------------------------\n");
}

//----------------------------------------------------------


// Optional helper: returns a readable weapon name
stock GetWeaponNameEx(weaponid, dest[], size)
{
    switch (weaponid)
    {
        case 0:  format(dest, size, "Fist");
        case 1:  format(dest, size, "Brass Knuckles");
        case 2:  format(dest, size, "Golf Club");
        case 3:  format(dest, size, "Night Stick");
        case 4:  format(dest, size, "Knife");
        case 5:  format(dest, size, "Baseball Bat");
        case 6:  format(dest, size, "Shovel");
        case 7:  format(dest, size, "Pool Cue");
        case 8:  format(dest, size, "Katana");
        case 9:  format(dest, size, "Chainsaw");
        case 10: format(dest, size, "Purple Dildo");
        case 11: format(dest, size, "Small White Vibrator");
        case 12: format(dest, size, "Large White Vibrator");
        case 13: format(dest, size, "Silver Vibrator");
        case 14: format(dest, size, "Flowers");
        case 15: format(dest, size, "Cane");
        case 16: format(dest, size, "Grenade");
        case 17: format(dest, size, "Tear Gas");
        case 18: format(dest, size, "Molotov");
        case 22: format(dest, size, "Colt 45");
        case 23: format(dest, size, "Silenced Pistol");
        case 24: format(dest, size, "Desert Eagle");
        case 25: format(dest, size, "Shotgun");
        case 26: format(dest, size, "Sawed-Off");
        case 27: format(dest, size, "SPAS-12");
        case 28: format(dest, size, "UZI");
        case 29: format(dest, size, "MP5");
        case 30: format(dest, size, "AK-47");
        case 31: format(dest, size, "M4");
        case 32: format(dest, size, "TEC-9");
        case 33: format(dest, size, "Rifle");
        case 34: format(dest, size, "Sniper Rifle");
        case 35: format(dest, size, "Rocket Launcher");
        case 36: format(dest, size, "Heat-Seeking RPG");
        case 37: format(dest, size, "Flamethrower");
        case 38: format(dest, size, "Minigun");
        case 39: format(dest, size, "Satchel Charge");
        case 40: format(dest, size, "Detonator");
        case 41: format(dest, size, "Spray Can");
        case 42: format(dest, size, "Fire Extinguisher");
        case 43: format(dest, size, "Camera");
        case 44: format(dest, size, "Night Vision");
        case 45: format(dest, size, "Thermal Goggles");
        case 46: format(dest, size, "Parachute");
        default: format(dest, size, "Unknown (%d)", weaponid);
    }
    return 1;
}

/* Increase Fall damage*/
public IncreaseFallDamage(playerid)
{
	/* Increase Fall damage */ 
	new Float:unusedX, Float:unusedY, Float:z;
	GetPlayerPos(playerid, unusedX, unusedY, z);

	// Start falling
	if(!gIsFalling[playerid] && z < gPlayerLastZ[playerid] - 1)
	{
		printf("Z %.2f ", z)
		printf("Last Z %.2f ", gPlayerLastZ[playerid])
		gIsFalling[playerid] = true;
		gFallStartZ[playerid] = gPlayerLastZ[playerid];
	}

	// Landing detected
	if(gIsFalling[playerid] && z >= gPlayerLastZ[playerid])
	{
		new Float:fallDistance = gFallStartZ[playerid] - z;
		printf("Fall Distance %.2f ", fallDistance)
		if(fallDistance > 5)
		{
			new Float:health;
			GetPlayerHealth(playerid, health);

			if(GetPlayerState(playerid) != PLAYER_STATE_DRIVER) 
			{
				health -= 100;
			}

			if(health < 0.0) health = 0.0;

			SetPlayerHealth(playerid, health);
		}

		gIsFalling[playerid] = false;
	}

	gPlayerLastZ[playerid] = z;
	return 1;
} 

/* Friendly Fire disabled */
public OnPlayerTakeDamage(playerid, issuerid, Float:amount, weaponid, bodypart)
{
    // Ignore world damage (falling, explosions without issuer, etc.)
    if(issuerid == INVALID_PLAYER_ID)
        return 1;

    // Safety check
    if(!IsPlayerConnected(issuerid))
        return 1;


    // If both players are on the same team, cancel the damage
    if(gPlayerTeamSelection[playerid] == gPlayerTeamSelection[issuerid])
    {
        // Restore the health that SA-MP just subtracted
        new Float:health;
        GetPlayerHealth(playerid, health);
        SetPlayerHealth(playerid, health + amount);

        // Restore armour first if the player had armour
        new Float:armour;
        GetPlayerArmour(playerid, armour);
        if(armour > 0.0)
        {
            SetPlayerArmour(playerid, armour + amount);
        }

        // Optional: notify attacker
        GameTextForPlayer(issuerid, "~r~Friendly Fire Disabled", 1000, 3);

        return 0; // block further processing
    }

    return 1;
}

public OnPlayerConnect(playerid)
{
	GameTextForPlayer(playerid,"~w~Bikes vs RPG",3000,4);
  	SendClientMessage(playerid,COLOR_WHITE,"Welcome to Bikes vs RPG");

  	// class selection init vars
  	gPlayerTeamSelection[playerid] = -1;
	gPlayerHasTeamSelected[playerid] = 0;
	gPlayerLastTeamSelectionTick[playerid] = GetTickCount();

	//SetPlayerColor(playerid,COLOR_NORMAL_PLAYER);

	/*
	Removes vending machines
	RemoveBuildingForPlayer(playerid, 1302, 0.0, 0.0, 0.0, 6000.0);
	RemoveBuildingForPlayer(playerid, 1209, 0.0, 0.0, 0.0, 6000.0);
	RemoveBuildingForPlayer(playerid, 955, 0.0, 0.0, 0.0, 6000.0);
	RemoveBuildingForPlayer(playerid, 1775, 0.0, 0.0, 0.0, 6000.0);
	RemoveBuildingForPlayer(playerid, 1776, 0.0, 0.0, 0.0, 6000.0);
	RemoveBuildingForPlayer(playerid, 3267, 354.4297, 2028.4922, 22.4141, 0.25);
    RemoveBuildingForPlayer(playerid, 3277, 354.4141, 2028.5000, 22.3750, 0.25);

	*/

	// Remove ALL map objects in this area
    RemoveBuildingForPlayer(playerid, 0, 227.0, 2506.0, 32.0, 50.0);

	/*
	new ClientVersion[32];
	GetPlayerVersion(playerid, ClientVersion, 32);
	printf("Player %d reports client version: %s", playerid, ClientVersion);*/

 	return 1;
}

//----------------------------------------------------------

public OnPlayerStateChange(playerid, newstate, oldstate)
{
    if(newstate == PLAYER_STATE_DRIVER)
    {
        new vehicleid = GetPlayerVehicleID(playerid);
		printf("Vehicle: %d", vehicleid);
		// Add nitro (component ID 1010 = 10x nitro)
		AddVehicleComponent(vehicleid, 1010);


    }
    return 1;
}
public OnPlayerSpawn(playerid)
{
	if(IsPlayerNPC(playerid)) return 1;


	SetPlayerInterior(playerid,0);
	TogglePlayerClock(playerid,0);
 	ResetPlayerMoney(playerid);
	GivePlayerMoney(playerid, 30000);

	if(Team_RPG == gPlayerTeamSelection[playerid]) {
 	    SetPlayerPos(playerid, 227.1851, 2506.8323, 34.0241);

	}
	else if(Team_BIKERS == gPlayerTeamSelection[playerid]) {
      SetPlayerPos(playerid, 436.3591, 2438.9744, 18.2);
	}
	else if(Team_RUSTLER == gPlayerTeamSelection[playerid]) {
		SetPlayerPos(playerid, 279.6114, 1947.7539, 18.2222)
	} else if(Team_DEFENDER == gPlayerTeamSelection[playerid]) {
		SetPlayerPos(playerid, -483.9678, 2119.5757, 133.8126)
	}

	//SetPlayerColor(playerid,COLOR_NORMAL_PLAYER);

	/*
	SetPlayerSkillLevel(playerid,WEAPONSKILL_PISTOL,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_PISTOL_SILENCED,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_DESERT_EAGLE,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_SHOTGUN,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_SAWNOFF_SHOTGUN,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_SPAS12_SHOTGUN,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_MICRO_UZI,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_MP5,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_AK47,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_M4,200);
    SetPlayerSkillLevel(playerid,WEAPONSKILL_SNIPERRIFLE,200);*/


	TogglePlayerClock(playerid, 0);

	ResetPlayerWeapons(playerid);

	if(gPlayerTeamSelection[playerid] == Team_RPG) {
		GivePlayerWeapon(playerid,WEAPON_COLT45, 120);
		GivePlayerWeapon(playerid,WEAPON_SHOTGUN, 50);
		GivePlayerWeapon(playerid,WEAPON_AK47,50);
	} else if(gPlayerTeamSelection[playerid] == Team_BIKERS) {
		GivePlayerWeapon(playerid,WEAPON_UZI,1000);
		GivePlayerWeapon(playerid,WEAPON_SHOTGUN, 50);
		GivePlayerWeapon(playerid,WEAPON_AK47,50);
	} else if(gPlayerTeamSelection[playerid] == Team_RUSTLER) {
		GivePlayerWeapon(playerid,WEAPON_UZI,1000);
		GivePlayerWeapon(playerid,WEAPON_SHOTGUN, 50);
		GivePlayerWeapon(playerid,WEAPON_AK47,50);
	} else if(gPlayerTeamSelection[playerid] == Team_DEFENDER) {
		GivePlayerWeapon(playerid,WEAPON_RIFLE,200);
		GivePlayerWeapon(playerid,WEAPON_SHOTGUN, 500);
		GivePlayerWeapon(playerid,WEAPON_M4,500);
	}
	return 1;
}

//----------------------------------------------------------

public OnPlayerDeath(playerid, killerid, reason)
{
    new playercash;

    // Show kill feed in the top-right corner
    SendDeathMessage(killerid, playerid, reason);

    // Reward killer
    if(killerid != INVALID_PLAYER_ID)
    {
        SetPlayerScore(killerid, GetPlayerScore(killerid) + 1);
        GivePlayerMoney(killerid, 1000);
    }

    // Transfer victim money to killer
    if(killerid == INVALID_PLAYER_ID)
    {
        ResetPlayerMoney(playerid);
    }
    else
    {
        playercash = GetPlayerMoney(playerid);
        if(playercash > 0)
        {
            GivePlayerMoney(killerid, playercash);
            ResetPlayerMoney(playerid);
        }
    }

    return 1;
}

//----------------------------------------------------------

ClassSel_SetupCharSelection(playerid)
{
	if(!gPlayerHasTeamSelected[playerid]) return 1;
    SetPlayerFacingAngle(playerid, 0.0);

    if(gPlayerTeamSelection[playerid] == Team_RPG)
    {
        SetPlayerInterior(playerid, 0);

        // Place player at RPG preview location
        SetPlayerPos(playerid, 227.0155, 2505.9980, 34.0920);
		SetPlayerFacingAngle(playerid, 90);

        // Camera (same as before)
		SetPlayerCameraPos(playerid, 220.8132, 2501.0625, 35.0920);
		SetPlayerCameraLookAt(playerid, 227.0155, 2505.9980, 34.0920);
    }
    else if(gPlayerTeamSelection[playerid] == Team_BIKERS)
    {
        SetPlayerInterior(playerid, 0);

        // Place player at Bikers preview location
        SetPlayerPos(playerid, 41.8409, 2504.7122, 15.9360);
		SetPlayerFacingAngle(playerid, 90);

        // Camera (same as before)
        SetPlayerCameraPos(playerid, 35.1046, 2500.2378, 16.9360);
        SetPlayerCameraLookAt(playerid, 41.8409, 2504.7122, 15.9360);
    }
	else if(gPlayerTeamSelection[playerid] == Team_RUSTLER)
    {
        SetPlayerInterior(playerid, 0);

        // Place player at Rustler preview location
		SetPlayerPos(playerid, 279.6114, 1947.7539, 18.2222)
		SetPlayerFacingAngle(playerid, 270);

        // Camera (same as before)
        SetPlayerCameraPos(playerid, 285.1046, 1952.2378, 18.9360);
        SetPlayerCameraLookAt(playerid, 279.6114, 1947.7539, 18.2222);
    }
	else if(gPlayerTeamSelection[playerid] == Team_DEFENDER)
    {
        SetPlayerInterior(playerid, 0);

        // Place player at Defender preview location
		SetPlayerPos(playerid, -483.9678, 2119.5757, 133.8126)
		SetPlayerFacingAngle(playerid, 270);

        // Camera (same as before)
        SetPlayerCameraPos(playerid, -458.1046, 2124.2378, 134.9360);
        SetPlayerCameraLookAt(playerid, -483.9678, 2119.5757, 133.8126);
    }
}

//----------------------------------------------------------
// Used to init textdraws of team names

ClassSel_InitTeamNameText(Text:txtInit)
{
  	TextDrawUseBox(txtInit, 0);
	TextDrawLetterSize(txtInit,1.25,3.0);
	TextDrawFont(txtInit, 0);
	TextDrawSetShadow(txtInit,0);
    TextDrawSetOutline(txtInit,1);
    TextDrawColor(txtInit,0xEEEEEEFF);
    TextDrawBackgroundColor(txtClassSelHelper,0x000000FF);
}

//----------------------------------------------------------

ClassSel_InitTextDraws()
{
    // Init our observer helper text display
	txtRPG = TextDrawCreate(10.0, 380.0, "RPG - Team");
	ClassSel_InitTeamNameText(txtRPG);
	txtBikers = TextDrawCreate(10.0, 380.0, "Bikers - Team");
	ClassSel_InitTeamNameText(txtBikers);
	txtRustler = TextDrawCreate(10.0, 380.0, "Rustler - Team");
	ClassSel_InitTeamNameText(txtRustler);
	txtDefender = TextDrawCreate(10.0, 380.0, "Defender - Team");
	ClassSel_InitTeamNameText(txtDefender);

    // Init our observer helper text display
	txtClassSelHelper = TextDrawCreate(10.0, 415.0,
	   " Press ~b~~k~~GO_LEFT~ ~w~or ~b~~k~~GO_RIGHT~ ~w~to switch teams.~n~ Press ~r~~k~~PED_FIREWEAPON~ ~w~to select.");
	TextDrawUseBox(txtClassSelHelper, 1);
	TextDrawBoxColor(txtClassSelHelper,0x222222BB);
	TextDrawLetterSize(txtClassSelHelper,0.3,1.0);
	TextDrawTextSize(txtClassSelHelper,400.0,40.0);
	TextDrawFont(txtClassSelHelper, 2);
	TextDrawSetShadow(txtClassSelHelper,0);
    TextDrawSetOutline(txtClassSelHelper,1);
    TextDrawBackgroundColor(txtClassSelHelper,0x000000FF);
    TextDrawColor(txtClassSelHelper,0xFFFFFFFF);
}

//----------------------------------------------------------

ClassSel_SetupSelectedTeam(playerid)
{
	if(gPlayerTeamSelection[playerid] == Team_RPG) {
		SetPlayerInterior(playerid,0);
    	SetPlayerCameraPos(playerid,183.7854, 2502.3411, 46.2151);
		SetPlayerCameraLookAt(playerid,225.7980, 2506.5908, 32.3801);

		TextDrawShowForPlayer(playerid,txtRPG);
		TextDrawHideForPlayer(playerid,txtRustler);
		TextDrawHideForPlayer(playerid,txtDefender);
		TextDrawHideForPlayer(playerid,txtBikers);
	}
	else if(gPlayerTeamSelection[playerid] == Team_BIKERS) {
		SetPlayerInterior(playerid,0);
   		SetPlayerCameraPos(playerid,489.5598, 2421.1694, 37.7430);
		SetPlayerCameraLookAt(playerid, 441.7258, 2458.7043, 24.6919);

		TextDrawHideForPlayer(playerid,txtRPG);
		TextDrawHideForPlayer(playerid,txtRustler);
		TextDrawHideForPlayer(playerid,txtDefender);
		TextDrawShowForPlayer(playerid,txtBikers);
	} 	
	else if(gPlayerTeamSelection[playerid] == Team_RUSTLER) {
        SetPlayerInterior(playerid, 0);
        SetPlayerCameraPos(playerid, 308.5739, 2111.8198, 31.2890);
        SetPlayerCameraLookAt(playerid, 310.2268, 1813.2728, 18.5946);
		
		TextDrawHideForPlayer(playerid,txtRPG);
		TextDrawHideForPlayer(playerid,txtBikers);
		TextDrawHideForPlayer(playerid,txtDefender);
		TextDrawShowForPlayer(playerid,txtRustler);
	}
		else if(gPlayerTeamSelection[playerid] == Team_DEFENDER) {
        SetPlayerInterior(playerid, 0);
        SetPlayerCameraPos(playerid, -460.5739, 2131.8198, 143.2890);
        SetPlayerCameraLookAt(playerid,  -483.9678, 2119.5757, 133.8126);
		
		TextDrawHideForPlayer(playerid,txtRPG);
		TextDrawHideForPlayer(playerid,txtBikers);
		TextDrawHideForPlayer(playerid,txtRustler);
		TextDrawShowForPlayer(playerid,txtDefender);
	}
}

//----------------------------------------------------------

ClassSel_SwitchToNextTeam(playerid)
{
    gPlayerTeamSelection[playerid]++;
	if(gPlayerTeamSelection[playerid] > Team_DEFENDER) {
	    gPlayerTeamSelection[playerid] = Team_RPG;
	}
	PlayerPlaySound(playerid,1052,0.0,0.0,0.0);
	gPlayerLastTeamSelectionTick[playerid] = GetTickCount();
	ClassSel_SetupSelectedTeam(playerid);
}


//----------------------------------------------------------

ClassSel_SwitchToPreviousTeam(playerid)
{
    gPlayerTeamSelection[playerid]--;
	if(gPlayerTeamSelection[playerid] < Team_RPG) {
	    gPlayerTeamSelection[playerid] = Team_DEFENDER;
	}
	PlayerPlaySound(playerid,1053,0.0,0.0,0.0);
	gPlayerLastTeamSelectionTick[playerid] = GetTickCount();
	ClassSel_SetupSelectedTeam(playerid);
}


//----------------------------------------------------------

ClassSel_HandleTeamSelection(playerid)
{
	new Keys,ud,lr;
    GetPlayerKeys(playerid,Keys,ud,lr);

    if(gPlayerTeamSelection[playerid] == -1) {
		ClassSel_SwitchToNextTeam(playerid);
		return;
	}

	// only allow new selection every ~500 ms
	if( (GetTickCount() - gPlayerLastTeamSelectionTick[playerid]) < 500 ) return;

	if(Keys & KEY_FIRE) {
	    gPlayerHasTeamSelected[playerid] = 1;
	    TextDrawHideForPlayer(playerid,txtClassSelHelper);
		TextDrawHideForPlayer(playerid,txtRPG);
		TextDrawHideForPlayer(playerid,txtBikers);
	    TogglePlayerSpectating(playerid,0);
	    return;
	}

	if(lr > 0) {
	   ClassSel_SwitchToNextTeam(playerid);
	}
	else if(lr < 0) {
	   ClassSel_SwitchToPreviousTeam(playerid);
	}
}

//----------------------------------------------------------

public OnPlayerRequestClass(playerid, classid)
{
	if(IsPlayerNPC(playerid)) return 1;

	if(gPlayerHasTeamSelected[playerid]) {
		ClassSel_SetupCharSelection(playerid);
		return 1;
	} else {
		if(GetPlayerState(playerid) != PLAYER_STATE_SPECTATING) {
			TogglePlayerSpectating(playerid,1);
    		TextDrawShowForPlayer(playerid, txtClassSelHelper);
    		gPlayerTeamSelection[playerid] = -1;
		}
  	}

	return 0;
} 

//----------------------------------------------------------

public OnPlayerCommandText(playerid, cmdtext[])
{
    if (strcmp(cmdtext, "/changeteam", true) == 0)
    {
        // Reset team selection
        gPlayerHasTeamSelected[playerid] = 0;
        gPlayerTeamSelection[playerid] = -1;


        // Put player back into class selection
        TogglePlayerSpectating(playerid, 1);
        TextDrawShowForPlayer(playerid, txtClassSelHelper);

        SendClientMessage(playerid, COLOR_WHITE, "You can now select a new team.");

        return 1;
    }
    return 0;
}


//----------------------------------------------------------

public OnGameModeInit()
{
	SetGameModeText("Bikes vs RPG");
	ShowPlayerMarkers(PLAYER_MARKERS_MODE_GLOBAL);
	ShowNameTags(1);
	SetNameTagDrawDistance(40.0);
	EnableStuntBonusForAll(0);
	DisableInteriorEnterExits();
	SetWeather(2);
	SetWorldTime(11);

	//SetObjectsDefaultCameraCol(true);
	//UsePlayerPedAnims();
	//ManualVehicleEngineAndLights();
	//LimitGlobalChatRadius(300.0);

	ClassSel_InitTextDraws();

	// Weapons
	gRpgPickup = CreatePickup(359, 2, 225.89490, 2502.86230, 34.09200);
	gRpgPickup2 = CreatePickup(359, 2, -494.6282, 2104.6719, 133.52);
	gSniperPickup = CreatePickup(358, 2, 228.89490, 2509.86230, 34.09200);
	gSniperPickup2 = CreatePickup(358, 2, 227.29490, 2509.86230, 34.09200);
	gSniperPickup3 = CreatePickup(358, 2, 225.89490, 2509.86230, 34.09200);
	gM4Pickup = CreatePickup(356, 2,  233.0643, 2412.1111, 17.0);
	gArmorPickup = CreatePickup(1242, 2,  209.7079, 2610.5095, 17.5153);


	// Player Class
	AddPlayerClass(298,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(299,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(300,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(301,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(302,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(303,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(304,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(305,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(280,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(281,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(282,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(283,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(284,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(285,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(286,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(287,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(288,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(289,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(265,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(266,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(267,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(268,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(269,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(270,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(1,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(2,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(3,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(4,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(5,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(6,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(8,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(42,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(65,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	//AddPlayerClass(74,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(86,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(119,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
 	AddPlayerClass(149,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(208,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(273,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(289,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);

	AddPlayerClass(47,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(48,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(49,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(50,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(51,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(52,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(53,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(54,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(55,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(56,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(57,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(58,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
   	AddPlayerClass(68,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(69,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(70,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(71,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(72,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(73,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(75,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(76,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(78,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(79,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(80,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(81,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(82,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(83,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(84,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(85,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(87,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(88,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(89,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(91,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(92,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(93,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(95,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(96,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(97,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(98,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);
	AddPlayerClass(99,1759.0189,-1898.1260,13.5622,266.4503,-1,-1,-1,-1,-1,-1);

	// SPECIAL
	total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/trains.txt");
	total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/pilots.txt");

   	// LAS VENTURAS
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/lv_law.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/lv_airport.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/lv_gen.txt");

    // SAN FIERRO
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/sf_law.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/sf_airport.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/sf_gen.txt");

    // LOS SANTOS
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/ls_law.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/ls_airport.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/ls_gen_inner.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/ls_gen_outer.txt");

    // OTHER AREAS
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/whetstone.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/bone.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/flint.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/tierra.txt");
    total_vehicles_from_files += LoadStaticVehiclesFromFile("vehicles/red_county.txt");

    printf("Total vehicles from files: %d",total_vehicles_from_files);

	return 1;
}

//----------------------------------------------------------

public OnPlayerUpdate(playerid)
{
	if(!IsPlayerConnected(playerid)) return 0;
	if(IsPlayerNPC(playerid)) return 1;

	// changing teams by inputs
	if( !gPlayerHasTeamSelected[playerid] &&
	    GetPlayerState(playerid) == PLAYER_STATE_SPECTATING ) {
	    ClassSel_HandleTeamSelection(playerid);
	    return 1;
	}

	/* For testing animations
    new msg[128+1];
	new animlib[32+1];
	new animname[32+1];

	thisanimid = GetPlayerAnimationIndex(playerid);
	if(lastanimid != thisanimid)
	{
		GetAnimationName(thisanimid,animlib,32,animname,32);
		format(msg, 128, "anim(%d,%d): %s %s", lastanimid, thisanimid, animlib, animname);
		lastanimid = thisanimid;
		SendClientMessage(playerid, 0xFFFFFFFF, msg);
	}*/
	
	if(gPlayerTeamSelection[playerid] == Team_RPG)
	{
		IncreaseFallDamage(playerid);
	}


	return 1;
}

//----------------------------------------------------------

