#using scripts/codescripts/struct;
#using scripts/shared/callbacks_shared;
#using scripts/shared/system_shared;
#using scripts/shared/util_shared;
#using scripts/shared/array_shared;
#using scripts/shared/hud_util_shared;

#namespace mpunlock;

autoexec __init__sytem__()
{
    system::register("mpunlock", &__init__, undefined, undefined);
}

__init__()
{
    callback::on_spawned(&on_player_spawned);
}
