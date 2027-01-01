// ---------------------------------------------------------------
// Easter eggs: buildable parts, workbenches and hidden songs.
// Nothing here finishes a main quest: the game saves those to the
// player's account as achievements and lifetime stats.
// ---------------------------------------------------------------
// Every part still lying on the map.
parts_left()
{
    list = empty_array();
    if(!isdefined(level.a_uts_craftables))
        return list;

    // Two tables can share a part, so each one is marked when counted.
    if(!isdefined(level.zmenu_mark))
        level.zmenu_mark = 0;
    level.zmenu_mark++;

    for(i = 0; i < level.a_uts_craftables.size; i++)
    {
        table = level.a_uts_craftables[i];
        if(!isdefined(table) || !isdefined(table.craftablespawn) || !isdefined(table.craftablespawn.a_piecespawns))
            continue;
        pieces = table.craftablespawn.a_piecespawns;
        keys = getarraykeys(pieces);
        for(k = 0; k < keys.size; k++)
        {
            piece = pieces[keys[k]];
            if(!isdefined(piece) || !isdefined(piece.model) || !isdefined(piece.piecestub))
                continue;
            if(is_on(piece.crafted) || is_on(piece.in_shared_inventory))
                continue;
            if(isdefined(piece.zmenu_mark) && piece.zmenu_mark == level.zmenu_mark)
                continue;
            piece.zmenu_mark = level.zmenu_mark;
            list[list.size] = piece;
        }
    }
    return list;
}

do_collect_parts(target, arg)
{
    self endon("disconnect");
    parts = parts_left();
    if(parts.size == 0)
    {
        self iprintln("No parts left to pick up");
        return;
    }

    got = 0;
    single = 0;
    for(i = 0; i < parts.size; i++)
    {
        if(!isdefined(parts[i]) || !isdefined(parts[i].model))
            continue;
        if(!is_on(parts[i].piecestub.is_shared))
        {
            single++;
            continue;
        }
        self take_part(parts[i]);
        got++;
        wait 0.1;
    }
    self iprintln("Parts collected: ^5" + got);
    if(single > 0)
        self iprintln("Left: " + single + ". You carry those one at a time, so use Go to next part");
}

// The same steps as the game's own pickup, without its lifetime stats.
take_part(piece)
{
    stub = piece.piecestub;
    self notify("player_got_craftable_piece_for_" + piece.craftablename);
    if(isdefined(stub.onpickup))
        piece [[stub.onpickup]](self);
    if(isdefined(stub.client_field_id))
        level clientfield::set(stub.client_field_id, 1);
    piece zm_craftables::piece_unspawn();
    piece notify("pickup");
    piece.in_shared_inventory = true;
}

do_next_part(target, arg)
{
    parts = parts_left();
    if(parts.size == 0)
    {
        self iprintln("No parts left to pick up");
        return;
    }
    if(!isdefined(self.zm_part) || self.zm_part >= parts.size)
        self.zm_part = 0;
    self do_to_place(self, parts[self.zm_part].model.origin);
    self.zm_part++;
}

do_next_bench(target, arg)
{
    benches = empty_array();
    if(isdefined(level.a_uts_craftables))
    {
        for(i = 0; i < level.a_uts_craftables.size; i++)
        {
            if(isdefined(level.a_uts_craftables[i]) && isdefined(level.a_uts_craftables[i].origin))
                benches[benches.size] = level.a_uts_craftables[i].origin;
        }
    }
    if(benches.size == 0)
    {
        self iprintln("No workbenches on this map");
        return;
    }
    if(!isdefined(self.zm_bench) || self.zm_bench >= benches.size)
        self.zm_bench = 0;
    self do_to_place(self, benches[self.zm_bench]);
    self.zm_bench++;
}

// ---------------------------------------------------------------
// Songs. The game files hidden songs under play type 4.
// ---------------------------------------------------------------
add_songs()
{
    if(isdefined(level.musicsystem) && isdefined(level.musicsystem.states))
    {
        keys = getarraykeys(level.musicsystem.states);
        for(i = 0; i < keys.size; i++)
        {
            song = level.musicsystem.states[keys[i]];
            if(isdefined(song) && isdefined(song.playtype) && song.playtype == 4 && is_song(keys[i]))
                self add_option(song_label(keys[i]), &do_song, keys[i]);
        }
    }
    if(self.zmenu.options.size == 0)
        self add_option("No hidden songs on this map", &do_nothing);
}

// Leaves out the short pieces of story music.
is_song(name)
{
    if(name == "none" || name == "apothifight" || name == "dead_ended")
        return false;
    return !issubstr(name, "location") && !issubstr(name, "mus_event") && !issubstr(name, "ee_main");
}

song_label(name)
{
    switch(name)
    {
        case "musicEasterEgg": return "Hidden song";
        case "cominghome": return "Coming Home";
        case "coldhardcash": return "Cold Hard Cash";
        case "snakeskinboots": return "Snakeskin Boots";
        case "snakeskinboots_instr": return "Snakeskin Boots (no vocals)";
        case "8bit_cominghome": return "Coming Home (8-bit)";
        case "8bit_pareidolia": return "Pareidolia (8-bit)";
        case "8bit_redamned": return "Re-Damned (8-bit)";
    }
    return pretty(name);
}

do_song(target, name)
{
    level zm_audio::sndmusicsystem_stopandflush();
    wait 0.1;
    level thread zm_audio::sndmusicsystem_playstate(name);
    self iprintln("Now playing: ^5" + song_label(name));
}

do_stop_song(target, arg)
{
    if(!isdefined(level.musicsystem))
        return;
    level zm_audio::sndmusicsystem_stopandflush();
    music::setmusicstate("none");
}

// ---------------------------------------------------------------
// Wonder weapons. The game marks most of them itself.
// ---------------------------------------------------------------
is_wonder(gun)
{
    data = level.zombie_weapons[gun];
    if(isdefined(data) && is_on(data.is_wonder_weapon))
        return true;
    names = array("ray_gun", "raygun", "thundergun", "tesla_gun", "shrink_ray", "microwavegun", "staff_", "idgun", "elemental_bow", "hero_", "skull_gun", "dragon_", "glaive");
    for(i = 0; i < names.size; i++)
    {
        if(issubstr(gun.name, names[i]))
            return true;
    }
    return false;
}

add_wonder_guns()
{
    self add_toggle("Give them upgraded", self.zm_wonder_up, &toggle_wonder_up, undefined, "Pack-a-Punched, if it can be");
    shown = empty_array();
    guns = getarraykeys(level.zombie_weapons);
    for(i = 0; i < guns.size; i++)
    {
        if(!is_wonder(guns[i]))
            continue;
        // Some guns have several hidden versions with one name.
        label = weapon_label(guns[i]);
        if(isdefined(shown[label]))
            continue;
        shown[label] = true;
        self add_option(label, &do_give_wonder, guns[i]);
    }
    if(shown.size == 0)
        self add_option("None on this map", &do_nothing);
}

toggle_wonder_up(target, arg)
{
    self.zm_wonder_up = !is_on(self.zm_wonder_up);
}

do_give_wonder(target, gun)
{
    data = level.zombie_weapons[gun];
    if(is_on(self.zm_wonder_up) && isdefined(data) && isdefined(data.upgrade) && data.upgrade != level.weaponnone)
    {
        if(!self can_use(target))
            return;
        gun_up(target);
        target zm_weapons::weapon_give(data.upgrade, 1, 0, 0, 1);
    }
    else
        self do_give_weapon(target, gun);

    // Specialist ones need a full charge before they can be used.
    wait 0.5;
    if(isdefined(target))
        target refill_hero();
}
