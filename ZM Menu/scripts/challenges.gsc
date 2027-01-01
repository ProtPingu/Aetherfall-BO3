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
            target setdstat("PlayerStatsList", name, "StatValue", amount);
            target setdstat("PlayerStatsList", name, "ChallengeValue", amount);
        }
        else if(isdefined(split) && split != "")
        {
            items = strtok(split, " ");
            for(i = 0; i < items.size; i++)
            {
                if(kind == "attachment")
                {
                    target setdstat("attachments", items[i], "stats", name, "StatValue", amount);
                    target setdstat("attachments", items[i], "stats", name, "ChallengeValue", amount);
                    for(b = 1; b < 7; b++)
                    {
                        target setdstat("attachments", items[i], "stats", "challenge" + b, "StatValue", amount);
                        target setdstat("attachments", items[i], "stats", "challenge" + b, "ChallengeValue", amount);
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
