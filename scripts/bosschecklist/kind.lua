-- Boss Checklist - what kind of entry a definition is (boss, mini-boss, event, holiday). Pure logic,
-- no game calls. The book filters by kind, and the progression treats some kinds as always visible.

local Kind =
{
    BOSS = "boss",
    MINIBOSS = "miniboss",
    EVENT = "event",       -- something to do once in the world (see bosschecklist/events)
    HOLIDAY = "holiday",   -- a seasonal special event: shown, never tracked (see bosschecklist/holidays)
}

-- Every kind, in the order of the book's tabs (after "All").
Kind.ORDER = { Kind.BOSS, Kind.MINIBOSS, Kind.EVENT, Kind.HOLIDAY }

-- Kind of a definition; a definition without `kind` is a boss.
function Kind.of(entry)
    return entry.kind or Kind.BOSS
end

return Kind
