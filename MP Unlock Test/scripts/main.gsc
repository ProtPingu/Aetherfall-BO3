// ---------------------------------------------------------------
// TEST: multiplayer challenges, in a private match with only bots.
// The game may not save any of this. To find out, compare the count shown
// at the start of the next private match with the one shown after the unlock.
// ---------------------------------------------------------------
on_player_spawned()
{
    if(isdefined(self.mp_test) || !self ishost() || !sessionmodeismultiplayergame())
        return;
    self.mp_test = true;
    self thread test_start();
}

// Never in public matches (0) or Arena (6), and never with another real player.
test_allowed()
{
    if(gamemodeismode(0) || gamemodeismode(6))
        return false;

    humans = 0;
    player_list = getplayers();
    for(i = 0; i < player_list.size; i++)
    {
        if(!player_list[i] istestclient())
            humans++;
    }
    return humans == 1;
}

test_start()
{
    self endon("disconnect");

    wait 4;
    if(!test_allowed())
    {
        self iprintlnbold("^1MP test is off: ^7private matches with only bots");
        return;
    }

    self show_count();
    self show_clantag();
    self iprintlnbold("Hold [{+melee}] + [{+activate}] to unlock MP challenges");
    self iprintlnbold("Hold [{+speed_throw}] + [{+activate}] to clear your clan tag. Again for an x");

    // Each works on its own. Challenges only once: weapon ones add up.
    unlocked = false;
    melee = 0;
    aim = 0;
    while(true)
    {
        wait 0.05;
        use = self usebuttonpressed();

        if(use && !unlocked && self meleebuttonpressed())
            melee++;
        else
            melee = 0;
        if(use && self adsbuttonpressed())
            aim++;
        else
            aim = 0;
        if(melee < 20 && aim < 20)
            continue;

        if(!test_allowed())
            self iprintlnbold("^1Not now: ^7private matches with only bots");
        else if(melee >= 20)
        {
            unlocked = true;
            self unlock_challenges();
        }
        else
            self do_clear_clantag(self);

        melee = 0;
        aim = 0;
        while(self usebuttonpressed())
            wait 0.05;
    }
}

// Shown at the start of each match, so you can see if clearing it saved.
show_clantag()
{
    tag = self getdstat("clantagstats", "clanname");
    if(!isdefined(tag))
        self iprintlnbold("MP clan tag: ^1could not read it");
    else if(tag == "")
        self iprintlnbold("MP clan tag: ^2empty");
    else
        self iprintlnbold("MP clan tag: ^3still set");
}

// ---------------------------------------------------------------
// The challenge tables. Ids 0-255 are in table 1, 256-511 in table 2 and so
// on; table 5 has the rest. Table 6 is Black Market contracts: left alone.
// ---------------------------------------------------------------
last_id()
{
    return 1500;
}

table_for(id)
{
    number = int(id / 256) + 1;
    if(number > 5)
        number = 5;
    return "gamedata/stats/mp/statsmilestones" + number + ".csv";
}

// Career stats, rank and prestige are not only challenges, so they stay real.
is_career_stat(name)
{
    if(issubstr(name, "lifetime_"))
        return true;
    switch(name)
    {
        case "kills":
        case "deaths":
        case "wins":
        case "losses":
        case "score":
        case "melee":
        case "headshots":
        case "rank":
        case "rankxp":
        case "minxp":
        case "maxxp":
        case "plevel":
        case "paragon_rank":
        case "paragon_rankxp":
            return true;
    }
    return false;
}

unlock_challenges()
{
    self endon("disconnect");

    job = progress_job("UNLOCKING MP CHALLENGES", self, last_id());
    self thread progress_loop(job);

    misses = 0;
    for(a = 0; a < last_id(); a++)
    {
        job.done = a;
        table = table_for(a);
        name = tablelookup(table, 0, a, 4);

        // Ids have gaps. Rest now and then so the game does not stop the script.
        if(!isdefined(name) || name == "" || is_career_stat(name))
        {
            misses++;
            if(misses % 30 == 0)
                wait 0.05;
            continue;
        }

        // Somebody joined.
        if(!test_allowed())
        {
            self notify("zmenu_progress");
            self progress_remove();
            self iprintlnbold("^1Stopped: ^7another player joined");
            return;
        }

        value = int(tablelookup(table, 0, a, 2));
        kind = tablelookup(table, 0, a, 3);
        if(kind == "global")
            self raise_global(name, value);
        else if(kind == "attachment" || getsubstr(kind, 0, 7) == "weapon_")
            self raise_items(kind, name, value, tablelookup(table, 0, a, 13));

        wait 0.05;
    }

    uploadstats(self);
    progress_finish(job, "DONE - NOW CHECK IF IT SAVED");
    wait 4;
    self show_count();
}

// Stats only ever go up. One the game does not know is skipped.
raise_global(name, value)
{
    now = self getdstat("PlayerStatsList", name, "StatValue");
    if(isdefined(now) && now < value)
        self setdstat("PlayerStatsList", name, "StatValue", value);

    now = self getdstat("PlayerStatsList", name, "ChallengeValue");
    if(isdefined(now) && now < value)
        self setdstat("PlayerStatsList", name, "ChallengeValue", value);
}

raise_items(kind, name, value, list)
{
    if(!isdefined(list) || list == "")
        return;

    items = strtok(list, " ");
    for(i = 0; i < items.size; i++)
    {
        if(kind != "attachment")
        {
            gun = getweapon(items[i]);
            if(isdefined(gun) && gun.name != "none")
                self addweaponstat(gun, name, value);
            continue;
        }

        now = self getdstat("attachments", items[i], "stats", name, "StatValue");
        if(isdefined(now) && now < value)
            self setdstat("attachments", items[i], "stats", name, "StatValue", value);

        now = self getdstat("attachments", items[i], "stats", name, "ChallengeValue");
        if(isdefined(now) && now < value)
            self setdstat("attachments", items[i], "stats", name, "ChallengeValue", value);
    }
}

// How many general challenges are complete, read back from the game.
show_count()
{
    self endon("disconnect");

    done = 0;
    total = 0;
    for(a = 0; a < last_id(); a++)
    {
        if(a % 30 == 29)
            wait 0.05;

        table = table_for(a);
        name = tablelookup(table, 0, a, 4);
        if(!isdefined(name) || name == "" || is_career_stat(name))
            continue;
        if(tablelookup(table, 0, a, 3) != "global")
            continue;

        now = self getdstat("PlayerStatsList", name, "StatValue");
        if(!isdefined(now))
            continue;
        total++;
        if(now >= int(tablelookup(table, 0, a, 2)))
            done++;
    }

    saves = "no";
    if(gamemodeisusingstats())
        saves = "yes";
    self iprintlnbold("MP challenges done: ^2" + done + " ^7of " + total);
    self iprintlnbold("Game says this match saves stats: ^3" + saves);
}
