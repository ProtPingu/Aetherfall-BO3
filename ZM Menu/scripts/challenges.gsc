// Unlocks (or resets) every zombies challenge. Saved to the player's account.
AllChallenges(target, type)
{
    if(is_on(target.zm_challenges))
        return;
    target.zm_challenges = true;

    target endon("disconnect");

    table = "gamedata/stats/zm/statsmilestones3.csv";
    unlock = type == "Unlock";
    title = "RESETTING CHALLENGES";
    done = "CHALLENGES RESET";
    if(unlock)
    {
        title = "UNLOCKING CHALLENGES";
        done = "ALL CHALLENGES UNLOCKED";
    }

    // The bar only shows with the menu closed.
    job = progress_job(title, target, 643 - 512);
    self menu_close();
    self thread progress_loop(job);
    if(target != self)
        target thread progress_loop(job);

    for(a = 512; a < 643; a++)
    {
        job.done = a - 512;
        value = int(tablelookup(table, 0, a, 2));
        kind = tablelookup(table, 0, a, 3);
        name = tablelookup(table, 0, a, 4);
        split = tablelookup(table, 0, a, 13);

        if(!isdefined(name) || name == "" || name == "lifetime_plevel" || !isdefined(value) || !isdefined(kind))
            continue;

        amount = 0;
        if(unlock)
            amount = value;

        if(kind == "global")
        {
            target set_general(name, "StatValue", amount, unlock);
            target set_general(name, "ChallengeValue", amount, unlock);
        }
        else if(isdefined(split) && split != "")
        {
            items = strtok(split, " ");
            for(i = 0; i < items.size; i++)
            {
                if(kind == "attachment")
                {
                    target set_attachment(items[i], name, "StatValue", amount, unlock);
                    target set_attachment(items[i], name, "ChallengeValue", amount, unlock);
                    for(b = 1; b < 7; b++)
                    {
                        target set_attachment(items[i], "challenge" + b, "StatValue", amount, unlock);
                        target set_attachment(items[i], "challenge" + b, "ChallengeValue", amount, unlock);
                    }
                }
                else if(unlock)
                {
                    target addweaponstat(getweapon(items[i]), name, value);
                }
            }
        }

        wait 0.1;
    }

    target.zm_challenges = undefined;
    uploadstats(target);
    progress_finish(job, done);

    if(target != self)
        self iprintlnbold("^2" + target.name + ":^7 " + type + " All Challenges ^2Complete");
    target iprintlnbold(type + " All Challenges ^2Complete");
}

// Unlocking only ever raises a counter: one that is already higher, or that
// can't be read, is left alone. Resetting always writes.
should_write(now, amount, unlock)
{
    if(!unlock)
        return true;
    return isdefined(now) && now < amount;
}

set_general(name, field, amount, unlock)
{
    now = self getdstat("PlayerStatsList", name, field);
    if(should_write(now, amount, unlock))
        self setdstat("PlayerStatsList", name, field, amount);
}

set_attachment(item, name, field, amount, unlock)
{
    now = self getdstat("attachments", item, "stats", name, field);
    if(should_write(now, amount, unlock))
        self setdstat("attachments", item, "stats", name, field, amount);
}
