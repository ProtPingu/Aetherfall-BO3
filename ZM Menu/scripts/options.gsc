// ---------------------------------------------------------------
// Pages. "target" is the player the page acts on.
//
// To add an option: write a function taking (target, arg), then add a
// line to a page below. All of these end with an optional help line.
//   self add_option("Label", &my_function, arg, "Help");
//   self add_toggle("Label", target.my_flag, &my_function, arg, "Help");
//   self add_choice("Label", "Word", &my_function, arg, "Help");
//   self add_number("Label", 123, &my_function, arg, "Help");
//   self add_page("Label", "page_name", target, "Help");
// ---------------------------------------------------------------
build_page(name, target)
{
    // Pages about another player say whose page it is.
    who = "";
    if(target != self)
        who = target.name + ": ";

    switch(name)
    {
        case "main":
            self.zmenu.title = "Main menu";
            self add_page("Quick start", "quick", self, "Set up a whole game in one press");
            self add_page("My player", "player", self, "God mode, health, movement, perks");
            self add_page("Weapons", "weapons", self, "Guns, Pack-a-Punch, ammo, camos");
            self add_page("GobbleGums", "gums", self, "Any gum, free, for this match");
            self add_page("Zombies", "zombies", self, "Kill, freeze, speed, rounds");
            self add_page("Map", "map", self, "Power, doors, prices, power-ups");
            self add_page("Easter eggs", "eggs", self, "Parts, workbenches, hidden songs");
            self add_page("Toys", "toys", self, "Crate park, special bullets, airstrike");
            self add_page("Players", "players", self, "Help or annoy your friends");
            self add_page("Settings", "settings", self, "Colours, position, sounds");
            break;

        case "quick":
            self.zmenu.title = "Quick start";
            self add_option("Easy game", &do_quick, "easy", "God mode, ammo, perks and points");
            self add_option("Ready for round 20", &do_quick, "ready", "Perks, points, upgraded gun, round 20");
            self add_option("Chaos", &do_quick, "chaos", "Explosions, low gravity, power-up rain");
            self add_option("Nightmare", &do_quick, "nightmare", "Endless horde at full speed");
            self add_option("Superhero", &do_quick_more, "hero", "Punch, slam, speed and big health");
            self add_option("Photo mode", &do_quick_more, "photo", "No display, frozen zombies, free flying");
            self add_option("Turn everything off", &do_reset, undefined, "Back to a normal game");
            break;

        case "player":
            self.zmenu.title = target.name;
            self add_toggle("God mode", target.zm_god, &toggle_god, undefined, "Nothing can hurt you, even falling out");
            self add_toggle("Infinite ammo", target.zm_ammo, &toggle_ammo, undefined, "Never reload");
            self add_toggle("Zombies ignore", target.zm_ignore, &toggle_ignore, undefined, "Zombies walk straight past");
            self add_toggle("Liquid Divinium", target.zm_divinium, &LiquidDivinium, undefined, "200 every second");
            self add_page("Unlock all challenges", "sureunlock", target, "Permanent. Asks you first");
            self add_page("Health", "health", target, "Max health, healing, reviving");
            self add_page("Movement", "movement", target, "Speed, jumping, flying, teleport");
            self add_page("Extras", "extras", target, "Aim, special weapon, third person");
            self add_page("Bonus skills", "skills", target, "Quiet extras the perk machines lack");
            self add_page("Perks", "perks", target, "Give or remove any perk");
            self add_page("Points", "points", target, "Give, take or earn faster");
            if(target != self)
            {
                self add_page("Weapons", "weapons", target, "Guns, Pack-a-Punch, ammo, camos");
                self add_page("GobbleGums", "gums", target, "Any gum, free, for this match");
                self add_page("Pranks", "pranks", target, "Slap, spin, drop a crate on them");
            }
            break;

        case "health":
            self.zmenu.title = who + "Health";
            self add_option("Full health", &do_heal);
            self add_choice("Max health", health_name(target), &cycle_health, undefined, "Select to change");
            self add_toggle("Heal on kills", target.zm_vampire, &toggle_extra, "vampire", "Every kill gives back some health");
            self add_toggle("Fast healing", target.zm_regen, &toggle_more, "regen", "Health comes straight back");
            self add_option("Revive", &do_revive);
            self add_toggle("Auto-revive", target.zm_revive, &toggle_revive, undefined, "Co-op: get straight back up");
            if(target != self)
            {
                self add_option("Knock down", &do_knock_down, undefined, "Puts them in last stand");
            }
            break;

        case "movement":
            self.zmenu.title = who + "Movement";
            self add_choice("Run speed", speed_name(target.zm_speed), &cycle_speed, undefined, "Select to change");
            self add_toggle("Endless sprint", target.zm_sprint, &toggle_sprint, undefined, "Never run out of breath");
            self add_toggle("Super jump", target.zm_jump, &toggle_jump, undefined, "Jump much higher");
            self add_toggle("Air jump", target.zm_airjump, &toggle_more, "airjump", "Jump once more in the air");
            self add_toggle("Jetpack", target.zm_jet, &toggle_jet, undefined, "Hold jump to fly");
            self add_toggle("No clip", target.zm_noclip, &toggle_noclip, undefined, "Hold sprint to fly through walls");
            self add_option("Launch into the air", &do_launch_player, undefined, "Straight up");
            self add_page("Teleport", "teleport", target, "Save a spot, or jump to a place");
            if(target != self)
            {
                self add_toggle("Freeze", target.zm_frozen, &toggle_frozen, undefined, "Can't move or look around");
            }
            break;

        case "extras":
            self.zmenu.title = who + "Extras";
            self add_toggle("Full special weapon", target.zm_hero, &toggle_hero, undefined, "Specialist weapon is always charged");
            self add_toggle("Steady aim", target.zm_accurate, &toggle_extra, "accurate", "Tighter shots from the hip");
            self add_toggle("Third person", target.zm_third, &toggle_third, undefined, "See yourself from behind");
            self add_toggle("Invisible body", target.zm_hidden, &toggle_extra, "hidden", "Nobody can see you");
            self add_toggle("Hide game display", target.zm_nohud, &toggle_more, "nohud", "Comes back while the menu is open");
            break;

        case "skills":
            self.zmenu.title = who + "Bonus skills";
            self add_option("All on", &do_all_skills, true);
            self add_option("All off", &do_all_skills, false);
            skills = skill_list();
            for(i = 0; i < skills.size; i++)
                self add_toggle(skill_label(skills[i]), has_skill(target, skills[i]), &toggle_skill, skills[i]);
            break;

        case "pranks":
            self.zmenu.title = who + "Pranks";
            self add_option("Slap", &do_slap, undefined, "Knocks them sideways");
            self add_option("Spin them round", &do_spin, undefined, "Two seconds of dizziness");
            self add_option("Drop a crate on them", &do_drop_crate, undefined, "All shake, no damage");
            self add_option("Launch into the air", &do_launch_player, undefined, "Straight up");
            break;

        case "points":
            self.zmenu.title = who + "Points";
            self add_toggle("Extra points on kills", target.zm_bonus, &toggle_extra, "bonus", "100 more for every zombie");
            self add_toggle("Points every second", target.zm_income, &toggle_extra, "income", "100 points a second");
            self add_page("Auto spend", "spend", target, "Buys perks, ammo and more for you");
            self add_option("Give 1,000", &do_points, 1000);
            self add_option("Give 10,000", &do_points, 10000);
            self add_option("Give 100,000", &do_points, 100000);
            self add_option("Max points", &do_points, 1000000);
            self add_page("Take points", "takepoints", target);
            break;

        case "takepoints":
            self.zmenu.title = who + "Take points";
            self add_option("Take 1,000", &do_points, -1000);
            self add_option("Take 10,000", &do_points, -10000);
            self add_option("Take all", &do_points, -10000000);
            break;

        case "spend":
            self.zmenu.title = who + "Auto spend";
            self add_toggle("Spend on everything", spends_on_all(target), &toggle_spend, "all", "Turns all four on or off");
            self add_toggle("Perks", target.zm_spend_perks, &toggle_spend, "perks", "Juggernog first, up to your perk limit");
            self add_toggle("Pack-a-Punch", target.zm_spend_pack, &toggle_spend, "pack", "5,000 for the gun in your hands");
            self add_toggle("Ammo", target.zm_spend_ammo, &toggle_spend, "ammo", "When you are down to your last clip");
            self add_toggle("Doors", target.zm_spend_doors, &toggle_spend, "doors", "Cheapest first");
            self add_number("Always keep", spend_keep(target), &cycle_spend_keep, undefined, "Never goes below this. Select to change");
            break;

        case "perks":
            self.zmenu.title = who + "Perks";
            self add_option("Give all perks", &do_all_perks, undefined, "All nine, on any map");
            self add_option("Random perk", &do_random_perk, undefined, "One you do not have yet");
            self add_option("Remove all perks", &do_no_perks);
            self add_toggle("No perk limit", level.zmenu_perk_limit, &toggle_perk_limit, undefined, "Buy more than four from the machines");
            keys = all_perks();
            for(i = 0; i < keys.size; i++)
                self add_toggle(perk_label(keys[i]), target hasperk(keys[i]), &toggle_perk, keys[i]);
            break;

        case "teleport":
            self.zmenu.title = who + "Teleport";
            self add_option("Save position", &do_save_position);
            self add_option("Load position", &do_load_position);
            self add_option("To crosshair", &do_to_crosshair);
            self add_page("Places", "places", target, "Mystery box, perks, Pack-a-Punch");
            if(target != self)
            {
                self add_option("Bring to me", &do_bring);
                self add_option("Go to player", &do_go_to);
                self add_option("Swap places", &do_swap, undefined, "You go there, they come here");
            }
            break;

        case "places":
            self.zmenu.title = who + "Places";
            self add_places();
            break;

        case "weapons":
            self.zmenu.title = who + "Weapons";
            self add_page("Give a gun", "guns", target, "Pick any gun on this map");
            self add_page("Wonder weapons", "wonder", target, "Ray Gun and this map's special guns");
            self add_option("Pack-a-Punch", &do_pack, undefined, "Upgrades the gun in your hands");
            self add_page("Alternate ammo", "ammo", target, "Blast Furnace, Dead Wire and more");
            self add_page("Camos", "camos", target, "Paint the gun in your hands");
            self add_option("Fill all ammo", &do_fill_ammo);
            self add_choice("No recoil", recoil_name(target), &cycle_recoil, undefined, "If Hold aim still kicks, try Locked");
            self add_choice("Guns you can carry", gun_limit_name(), &cycle_gun_limit, undefined, "For everyone. Select to change");
            self add_option("Drop held gun", &do_drop_gun, undefined, "Throws it on the floor");
            self add_option("Remove held gun", &do_take_weapon);
            break;

        case "guns":
            self.zmenu.title = who + "Give a gun";
            self add_option("Random gun", &do_random_gun);
            self add_toggle("Gun roulette", target.zm_roulette, &toggle_extra, "roulette", "A new random gun every 20 seconds");
            self add_page("Rifles", "weap_rifle", target);
            self add_page("SMGs", "weap_smg", target);
            self add_page("LMGs", "weap_mg", target);
            self add_page("Shotguns", "weap_spread", target);
            self add_page("Pistols", "weap_pistol", target);
            self add_page("Special and equipment", "weap_other", target);
            break;

        case "wonder":
            self.zmenu.title = who + "Wonder weapons";
            self add_wonder_guns();
            break;

        case "weap_rifle":
        case "weap_smg":
        case "weap_mg":
        case "weap_spread":
        case "weap_pistol":
        case "weap_other":
            self.zmenu.title = who + "Give weapon";
            keys = getarraykeys(level.zombie_weapons);
            for(i = 0; i < keys.size; i++)
            {
                if(weapon_page(keys[i]) == name)
                    self add_option(weapon_label(keys[i]), &do_give_weapon, keys[i]);
            }
            break;

        case "ammo":
            self.zmenu.title = who + "Alternate ammo";
            if(!is_on(level.aat_in_use))
            {
                self add_option("Not available on this map", &do_nothing);
                break;
            }
            keys = getarraykeys(level.aat);
            for(i = 0; i < keys.size; i++)
            {
                if(keys[i] != "none")
                    self add_option(pretty(keys[i], "zm_aat_"), &do_ammo_type, keys[i], "Goes on the gun in your hands");
            }
            self add_option("Random", &do_random_ammo_type, undefined, "Goes on the gun in your hands");
            self add_option("Remove", &do_ammo_type, "");
            break;

        case "camos":
            self.zmenu.title = who + "Camos";
            self add_option("Random camo", &do_random_camo);
            self add_toggle("Disco camo", target.zm_disco, &toggle_more, "disco", "A new camo again and again");
            self add_option("No camo", &do_camo, 0);
            if(!is_on(level.zmenu_camos_ready))
            {
                self.zmenu.live = true;
                self add_option("Loading the list...", &do_nothing);
                break;
            }
            for(i = 0; i < level.zmenu_camos.size; i++)
                self add_option(level.zmenu_camos[i], &do_camo, i + 1);
            break;

        case "gums":
            self.zmenu.title = who + "GobbleGums";
            if(!is_on(level.bgb_in_use))
            {
                self add_option("Not available on this map", &do_nothing);
                break;
            }
            self add_page("Press to use", "gum_activated", target, "You choose when to set these off");
            self add_page("Timed", "gum_time", target, "Work straight away for a while");
            self add_page("Lasts for rounds", "gum_rounds", target, "Work straight away for some rounds");
            self add_page("Automatic", "gum_event", target, "Go off by themselves when needed");
            self add_option("Random gum", &do_random_gum);
            self add_toggle("Gum roulette", target.zm_gums, &toggle_more, "gums", "A new random gum every minute");
            self add_option("Remove gum", &do_gum, "none");
            break;

        case "gum_activated":
        case "gum_time":
        case "gum_rounds":
        case "gum_event":
            self.zmenu.title = who + "Give gum";
            kind = getsubstr(name, 4);
            keys = getarraykeys(level.bgb);
            for(i = 0; i < keys.size; i++)
            {
                if(level.bgb[keys[i]].limit_type == kind)
                    self add_option(gum_label(keys[i]), &do_gum, keys[i]);
            }
            break;

        case "zombies":
            self.zmenu.title = "Zombies";
            self.zmenu.live = true;
            self add_number("Left this round", zombies_left(), &do_nothing);
            self add_option("Kill all", &do_kill_zombies);
            self add_toggle("Freeze", level.zmenu_freeze, &toggle_freeze);
            self add_toggle("One-hit kills", level.zmenu_onehit, &toggle_world, "onehit", "Normal zombies only");
            self add_choice("Zombie speed", zombie_speed_name(), &cycle_zombie_speed, undefined, "Select to change");
            self add_toggle("Slow motion zombies", level.zmenu_slow, &toggle_level_extra, "slow");
            self add_page("Tricks", "tricks", self, "Launch, behead, move, chain reaction");
            self add_page("Looks", "looks", self, "Tiny, giant or invisible");
            self add_page("Spawning", "spawning", self, "Stop, speed up or never end");
            self add_page("Rounds", "rounds", self, "Skip forward or back");
            break;

        case "tricks":
            self.zmenu.title = "Zombie tricks";
            self add_option("Launch all", &do_launch_zombies, undefined, "Kills them and sends them flying");
            self add_option("Popcorn", &do_popcorn, undefined, "Pops them up one after another");
            self add_option("Behead all", &do_behead, undefined, "They keep walking for a moment");
            self add_option("Turn into crawlers", &do_crawlers);
            self add_option("Bring to crosshair", &do_zombies_to_crosshair);
            self add_option("Line them up", &do_line_up, undefined, "In a row in front of you");
            self add_option("Circle around me", &do_ring, undefined, "Freeze them first if you like");
            self add_toggle("Hold at crosshair", level.zmenu_magnet, &toggle_world, "magnet", "They follow where you look");
            self add_toggle("Chain reaction", level.zmenu_chain, &toggle_level_extra, "chain", "Zombies explode when they die");
            break;

        case "looks":
            self.zmenu.title = "Zombie looks";
            self add_choice("Size", zombie_size_name(), &cycle_zombie_size, undefined, "Normal, tiny or giant");
            self add_toggle("Invisible zombies", level.zmenu_unseen, &toggle_unseen, undefined, "You can still hear them coming");
            break;

        case "spawning":
            self.zmenu.title = "Spawning";
            self add_toggle("Spawning", level flag::get("spawn_zombies"), &toggle_spawning);
            self add_toggle("Fast spawns", level.zmenu_fast, &toggle_fast_spawns, undefined, "No gap between zombies");
            self add_toggle("No break between rounds", level.zmenu_no_break, &toggle_no_break, undefined, "The next round starts at once");
            self add_toggle("Endless horde", level.zmenu_horde, &toggle_level_extra, "horde", "The round never ends");
            break;

        case "rounds":
            self.zmenu.title = "Rounds";
            self.zmenu.live = true;
            self add_number("Current round", level.round_number, &do_nothing);
            self add_option("Finish this round", &do_finish_round, undefined, "Kills what is left and moves on");
            self add_option("Next round", &do_round, 1);
            self add_option("Skip 5 rounds", &do_round, 5);
            self add_option("Skip 10 rounds", &do_round, 10);
            self add_option("Back 1 round", &do_round, -1);
            self add_option("Back 5 rounds", &do_round, -5);
            self add_page("Go to a round", "goround", self, "1, 25, 50, 100 or 255");
            break;

        case "goround":
            self.zmenu.title = "Go to a round";
            self add_option("Go to round 1", &do_set_round, 1);
            self add_option("Go to round 25", &do_set_round, 25);
            self add_option("Go to round 50", &do_set_round, 50);
            self add_option("Go to round 100", &do_set_round, 100);
            self add_option("Go to round 255", &do_set_round, 255);
            break;

        case "map":
            self.zmenu.title = "Map";
            self add_option("Turn on power", &do_power);
            self add_option("Open all doors", &do_doors);
            self add_option("Open all barriers", &do_barriers, undefined, "Lets zombies straight in");
            self add_page("Prices and box", "prices", self, "Free shopping, mystery box, gums");
            self add_page("Power-ups", "powerups", self, "Drop anything, any time");
            self add_choice("Gravity", gravity_name(), &cycle_gravity, undefined, "Select to change");
            self add_choice("Game speed", time_name(), &cycle_time, undefined, "Select to change");
            self add_page("Match", "match", self, "Respawn players, restart, end");
            break;

        case "eggs":
            self.zmenu.title = "Easter eggs";
            self.zmenu.live = true;
            self add_number("Parts left", parts_left().size, &do_nothing, undefined, "Shield and quest parts to build with");
            self add_option("Collect all parts", &do_collect_parts, undefined, "Then build them at a workbench");
            self add_option("Go to next part", &do_next_part, undefined, "Select again for the one after");
            self add_option("Go to next workbench", &do_next_bench, undefined, "Select again for the one after");
            self add_page("Hidden songs", "songs", self, "Play this map's secret music");
            self add_option("Stop the song", &do_stop_song);
            break;

        case "songs":
            self.zmenu.title = "Hidden songs";
            self add_songs();
            break;

        case "prices":
            self.zmenu.title = "Prices and box";
            self add_toggle("Free shopping", level.zmenu_shop, &toggle_level_extra, "shop", "Wall guns, ammo, perks, Pack-a-Punch");
            self add_toggle("Free mystery box", level.zmenu_free_box, &toggle_free_box);
            self add_toggle("Box never moves", level.zmenu_still_box, &toggle_still_box, undefined, "No more teddy bears");
            self add_toggle("Cheap gum machines", level.zmenu_cheap_gum, &toggle_cheap_gum, undefined, "Same price as a fire sale");
            break;

        case "powerups":
            self.zmenu.title = "Power-ups";
            self add_page("Drop a power-up", "drops", self, "Lands right in front of you");
            self add_option("Drop one of each", &do_every_powerup, undefined, "In a circle around you");
            self add_toggle("Always Insta-Kill", level.zmenu_insta, &toggle_world, "insta");
            self add_toggle("Always Double Points", level.zmenu_double, &toggle_world, "double");
            self add_toggle("Power-up rain", level.zmenu_rain, &toggle_rain, undefined, "One near you every few seconds");
            self add_toggle("Lucky kills", level.zmenu_lucky, &toggle_level_extra, "lucky", "Kills often drop a power-up");
            self add_toggle("Drops never vanish", level.zmenu_forever, &toggle_forever, undefined, "Only drops from this menu");
            break;

        case "drops":
            self.zmenu.title = "Drop a power-up";
            keys = getarraykeys(level.zombie_powerups);
            for(i = 0; i < keys.size; i++)
                self add_option(powerup_label(keys[i]), &do_powerup, keys[i]);
            break;

        case "match":
            self.zmenu.title = "Match";
            self add_option("Respawn dead players", &do_respawn);
            self add_option("Restart match", &do_restart, undefined, "Starts this map again");
            self add_option("End game", &do_end_game, undefined, "Ends the match straight away");
            break;

        case "toys":
            self.zmenu.title = "Toys";
            self add_page("Special bullets", "bullets", self, "Explosive, Ray Gun, teleport");
            self add_toggle("Force field", self.zm_field, &toggle_field, undefined, "Kills anything that gets close");
            self add_page("Aimbot", "aimbot", self, "Aimbot, aim lock, death stare");
            self add_toggle("Super punch", self.zm_punch, &toggle_extra, "punch", "Melee sends zombies flying");
            self add_toggle("Ground slam", self.zm_slam, &toggle_extra, "slam", "Press crouch in the air");
            self add_page("Strikes", "strikes", self, "Airstrike, black hole, shockwave");
            self add_page("Clones and pets", "clones", self, "A copy, a bodyguard, a pet crate");
            self add_page("Portals", "portals", self, "Walk in here, come out there");
            self add_page("Challenges", "challenges", self, "Gun game, meteors, surprises");
            self add_page("Crate park", "park", self, "Swings, coaster, flying saucer");
            break;

        case "aimbot":
            self.zmenu.title = "Aimbot";
            self add_toggle("Aimbot", self.zm_aimbot, &toggle_aimbot, undefined, "Hold aim or fire. Any zombie, any side");
            self add_toggle("Aim lock", self.zm_aim, &toggle_aim, undefined, "Hold aim to snap to the nearest head");
            self add_toggle("Death stare", self.zm_stare, &toggle_more, "stare", "Zombies you look at drop dead");
            break;

        case "bullets":
            self.zmenu.title = "Special bullets";
            self add_toggle("Explosive bullets", self.zm_boom, &toggle_shot, "boom", "Every shot clears the area it hits");
            self add_toggle("Ray Gun bullets", self.zm_ray, &toggle_shot, "ray", "Maps with a Ray Gun. Can hurt you");
            self add_toggle("Teleport bullets", self.zm_warp, &toggle_shot, "warp", "Go wherever you shoot");
            self add_toggle("Grapple bullets", self.zm_grapple, &toggle_more, "grapple", "Pulls you towards your shot");
            break;

        case "strikes":
            self.zmenu.title = "Strikes";
            self add_option("Airstrike", &do_airstrike, undefined, "Hits where you are looking");
            self add_option("Black hole", &do_black_hole, undefined, "Pulls zombies in, then explodes");
            self add_option("Shockwave", &do_shockwave, undefined, "Spreads out from where you stand");
            self add_option("Earthquake", &do_earthquake);
            break;

        case "park":
            self.zmenu.title = "Crate park";
            self add_option("Get on or off", &do_board, undefined, "Or hold use next to the ride");
            self add_option("Swing ride", &do_ride, "swings", "Six swings flying round a tall pole");
            self add_option("Giant swing", &do_ride, "giant", "Swings higher every time");
            self add_option("Merry-go-round", &do_ride, "merry", "Slow and steady, six seats");
            self add_option("Ferris wheel", &do_ride, "ferris", "Six cabins and a good view");
            self add_option("Drop tower", &do_ride, "tower", "Slow up, very fast down");
            self add_option("Roller coaster", &do_ride, "coaster", "Four cars on a hilly loop");
            self add_page("More builds", "builds", self, "Flying saucer, sky base, trampoline");
            self add_option("Remove the ride", &do_remove_ride, undefined, "Everyone goes back where they got on");
            break;

        case "builds":
            self.zmenu.title = "More builds";
            self add_option("Flying saucer", &do_ride, "ufo", "Get on, hold sprint to fly");
            self add_toggle("Sky base", isdefined(level.zmenu_sky), &toggle_sky, undefined, "A crate floor in the sky. Use it outdoors");
            self add_toggle("Trampoline", isdefined(level.zmenu_tramp), &toggle_trampoline, undefined, "Appears in front of you");
            self add_toggle("Crate orbit", isdefined(self.zm_orbit), &toggle_orbit, undefined, "Spinning crates that wreck zombies");
            self add_option("Power-up fountain", &do_fountain, undefined, "Just for show");
            break;

        case "clones":
            self.zmenu.title = "Clones and pets";
            self add_option("Spawn a clone", &do_clone, undefined, "A copy of you. Lasts 30 seconds");
            self add_option("Clone bodyguard", &do_guard, undefined, "Stands there and kills for 30 seconds");
            self add_toggle("Pet crate", isdefined(self.zm_pet), &toggle_pet, undefined, "Follows you and takes out zombies");
            break;

        case "portals":
            self.zmenu.title = "Portals";
            self add_option("Place first portal", &do_portal, 0, "Where you are standing");
            self add_option("Place second portal", &do_portal, 1, "Walk under either crate to travel");
            self add_option("Remove portals", &do_close_portals);
            break;

        case "challenges":
            self.zmenu.title = "Challenges";
            self add_toggle("Gun game", self.zm_gungame, &toggle_challenge, "gungame", "A new random gun every five kills");
            self add_toggle("Keep moving", self.zm_still, &toggle_challenge, "still", "Standing still for two seconds hurts");
            self add_toggle("Surprise me", self.zm_surprise, &toggle_challenge, "surprise", "Something random every 30 seconds");
            self add_toggle("Meteor shower", self.zm_meteor, &toggle_challenge, "meteor", "Crates fall from the sky and explode");
            break;

        case "players":
            self.zmenu.title = "Players";
            self add_page("Everyone", "everyone", self, "Change the whole team at once");
            player_list = getplayers();
            for(i = 0; i < player_list.size; i++)
                self add_page(player_list[i].name, "player", player_list[i]);
            break;

        case "everyone":
            self.zmenu.title = "Everyone";
            self add_page("Give them something", "giveall", self, "Points, perks, guns, ammo");
            self add_option("Revive", &do_everyone, "revive");
            self add_option("Bring to me", &do_everyone, "bring");
            self add_option("Launch into the air", &do_everyone_more, "launch", "Straight up");
            self add_option("God mode on", &do_everyone, "god_on");
            self add_option("God mode off", &do_everyone, "god_off");
            self add_option("Infinite ammo on", &do_everyone, "ammo_on");
            self add_option("Infinite ammo off", &do_everyone, "ammo_off");
            break;

        case "giveall":
            self.zmenu.title = "Give everyone";
            self add_option("Give 10,000 points", &do_everyone, "points");
            self add_option("Give all perks", &do_everyone, "perks");
            self add_option("Give everyone my gun", &do_share_gun);
            self add_option("Pack-a-Punch held guns", &do_everyone, "pack");
            self add_option("Fill all ammo", &do_everyone, "fill");
            self add_option("Full health", &do_everyone_more, "health", "Heals the whole team");
            self add_option("Random gun", &do_everyone_more, "gun", "A different one each");
            break;

        // Asks first, because it can't be undone. "No" comes first, so it is the one selected.
        case "sureunlock":
            self.zmenu.title = "Are you sure?";
            self add_option("No, go back", &do_go_back, undefined, "Nothing is changed");
            if(target == self)
                self add_option("Yes, change my account", &AllChallenges, "Unlock", "Can't be undone. You could get banned");
            else
                self add_option("Yes, change " + target.name, &AllChallenges, "Unlock", "THEIR account, for good. Ask them first");
            break;

        case "settings":
            self.zmenu.title = "Settings";
            self add_choice("Colour", theme_name(getdvarint("zmenu_theme")), &cycle_theme, undefined, "Select to change");
            self add_choice("Position", side_name(), &cycle_side, undefined, "Left, centre or right");
            self add_choice("Background", glass_name(), &cycle_glass, undefined, "How see-through the panel is");
            self add_toggle("Moving effects", getdvarint("zmenu_still") == 0, &toggle_setting, "zmenu_still", "Drifting edges and a glowing bar");
            self add_toggle("On-screen counters", self.zm_counters, &toggle_extra, "counters", "Shown while the menu is closed");
            self add_toggle("Safe while open", getdvarint("zmenu_unsafe") == 0, &toggle_setting, "zmenu_unsafe", "No damage while the menu is up");
            self add_toggle("Menu sounds", getdvarint("zmenu_quiet") == 0, &toggle_setting, "zmenu_quiet");
            self add_option("Clear clan tag", &do_clear_clantag, undefined, "Removes the tag next to your name");
            self add_option("Turn everything off", &do_reset, undefined, "Back to a normal game");
            break;
    }
}

// For the "No" on a page that asks first.
do_go_back(target, arg)
{
    self menu_back();
}

// ---------------------------------------------------------------
// Settings. Kept until the game is closed.
// ---------------------------------------------------------------
cycle_theme(target, arg)
{
    theme = getdvarint("zmenu_theme") + 1;
    if(theme >= theme_count())
        theme = 0;
    setdvar("zmenu_theme", theme);
    self apply_color(theme_color(theme), 0.25);
}

cycle_side(target, arg)
{
    side = getdvarint("zmenu_side") + 1;
    if(side > 2)
        side = 0;
    setdvar("zmenu_side", side);
    self hud_create();
    self hud_update();
}

toggle_setting(target, name)
{
    if(getdvarint(name) == 0)
        setdvar(name, 1);
    else
        setdvar(name, 0);

    if(name == "zmenu_unsafe")
    {
        self menu_protect(false);
        self menu_protect(true);
    }
}

do_reset(target, arg)
{
    reset_everything();
    self menu_protect(true);
    self iprintln("Everything is back to normal");
}

// ---------------------------------------------------------------
// Labels
// ---------------------------------------------------------------
perk_label(perk)
{
    switch(perk)
    {
        case "specialty_armorvest": return "Juggernog";
        case "specialty_quickrevive": return "Quick Revive";
        case "specialty_fastreload": return "Speed Cola";
        case "specialty_doubletap2": return "Double Tap";
        case "specialty_staminup": return "Stamin-Up";
        case "specialty_additionalprimaryweapon": return "Mule Kick";
        case "specialty_deadshot": return "Deadshot";
        case "specialty_widowswine": return "Widow's Wine";
        case "specialty_electriccherry": return "Electric Cherry";
        case "specialty_phdflopper": return "PhD Flopper";
    }
    return pretty(perk, "specialty_");
}

powerup_label(powerup)
{
    switch(powerup)
    {
        case "insta_kill": return "Insta-Kill";
        case "full_ammo": return "Max Ammo";
        case "minigun": return "Death Machine";
    }
    return pretty(powerup);
}

gum_label(gum)
{
    if(!isdefined(level.zmenu_gum_names))
        level.zmenu_gum_names = empty_array();
    if(!isdefined(level.zmenu_gum_names[gum]))
        level.zmenu_gum_names[gum] = pretty(gum, "zm_bgb_");
    return level.zmenu_gum_names[gum];
}

weapon_label(weapon)
{
    if(isdefined(weapon.displayname) && weapon.displayname != "")
        return makelocalizedstring(weapon.displayname);
    return pretty(weapon.name);
}

weapon_page(weapon)
{
    switch(weapon.weapclass)
    {
        case "rifle": return "weap_rifle";
        case "smg": return "weap_smg";
        case "mg": return "weap_mg";
        case "spread": return "weap_spread";
        case "pistol": return "weap_pistol";
    }
    return "weap_other";
}
