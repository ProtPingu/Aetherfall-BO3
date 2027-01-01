#using scripts/codescripts/struct;
#using scripts/shared/callbacks_shared;
#using scripts/shared/system_shared;
#using scripts/shared/util_shared;
#using scripts/shared/array_shared;
#using scripts/shared/flag_shared;
#using scripts/shared/hud_util_shared;
#using scripts/shared/laststand_shared;
#using scripts/shared/ai/zombie_utility;
#using scripts/zm/_zm;
#using scripts/zm/_zm_laststand;
#using scripts/zm/_zm_perks;
#using scripts/zm/_zm_power;
#using scripts/zm/_zm_powerups;
#using scripts/zm/_zm_spawner;
#using scripts/zm/_zm_utility;
#using scripts/zm/_zm_weapons;
#using scripts/shared/aat_shared;
#using scripts/zm/_zm_bgb;
#using scripts/zm/_zm_blockers;
#using scripts/zm/_zm_audio;
#using scripts/zm/craftables/_zm_craftables;
#using scripts/shared/clientfield_shared;
#using scripts/shared/music_shared;

#namespace zmenu;

autoexec __init__sytem__()
{
    system::register("zmenu", &__init__, undefined, undefined);
}

__init__()
{
    callback::on_spawned(&on_player_spawned);
}
