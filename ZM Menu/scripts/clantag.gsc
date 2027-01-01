// Empties your own clan tag without using the game's tag editor.
// Saved to the player's account.
// The old tag is never printed: special characters in it could crash the game.
do_clear_clantag(target, arg)
{
    self endon("disconnect");

    tag = self getdstat("clantagstats", "clanname");
    if(isdefined(tag) && tag == "")
    {
        self iprintlnbold("Your clan tag is already empty");
        return;
    }

    // The game may refuse an empty tag, so fall back to a space, then a letter.
    if(self try_clantag(""))
        self iprintlnbold("Clan tag ^2cleared");
    else if(self try_clantag(" "))
        self iprintlnbold("Clan tag ^2replaced with a space");
    else if(self try_clantag("x"))
        self iprintlnbold("Clan tag ^2replaced with the letter x");
    else
    {
        saves = "no";
        if(gamemodeisusingstats())
            saves = "yes";
        self iprintlnbold("^1The game refused every change to your clan tag");
        self iprintlnbold("Game says this match saves stats: ^3" + saves);
        return;
    }
    uploadstats(self);
}

// True once the game reads back the new tag. Gives it up to a second.
try_clantag(tag)
{
    self setdstat("clantagstats", "clanname", tag);
    for(i = 0; i < 10; i++)
    {
        wait 0.1;
        now = self getdstat("clantagstats", "clanname");
        if(isdefined(now) && now == tag)
            return true;
    }
    return false;
}
