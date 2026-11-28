local BookList = require("bosschecklist/booklist")
local Kind = require("bosschecklist/kind")

local ENTRIES =
{
    { id = "mini1", kind = "miniboss" },
    { id = "a" },
    { id = "b" },
    { id = "mini2", kind = "miniboss" },
    { id = "ev", kind = "event" },
}

local function ids(rows)
    local result = {}
    for i, row in ipairs(rows) do
        result[i] = row.entry.id
    end
    return result
end

return function(T)
    T.suite("booklist")

    T.test("the All tab shows every entry in book order", function()
        local rows = BookList.build(ENTRIES, BookList.ALL)
        T.equal(ids(rows), { "mini1", "a", "b", "mini2", "ev" })
        T.equal(rows[3].index, 3)
    end)

    T.test("a kind's tab shows only that kind, and rows keep the index into the full list", function()
        local rows = BookList.build(ENTRIES, Kind.MINIBOSS)
        T.equal(ids(rows), { "mini1", "mini2" })
        T.equal(rows[2].index, 4)

        rows = BookList.build(ENTRIES, Kind.BOSS)
        T.equal(ids(rows), { "a", "b" })
        rows = BookList.build(ENTRIES, Kind.EVENT)
        T.equal(ids(rows), { "ev" })
    end)

    T.test("the counter only counts what the tab shows", function()
        local defeated = { a = 3, mini1 = 5 }
        T.equal({ BookList.count(ENTRIES, defeated, BookList.ALL) }, { 2, 5 })
        T.equal({ BookList.count(ENTRIES, defeated, Kind.BOSS) }, { 1, 2 })
        T.equal({ BookList.count(ENTRIES, defeated, Kind.HOLIDAY) }, { 0, 0 })
    end)

    T.test("running holidays come first, the others last, and only on their tabs", function()
        local holidays = { { id = "h1", kind = "holiday" }, { id = "h2", kind = "holiday" }, { id = "h3", kind = "holiday" } }
        local active = { h2 = true }
        local rows = BookList.build(ENTRIES, BookList.ALL, holidays, active)
        T.equal(ids(rows), { "h2", "mini1", "a", "b", "mini2", "ev", "h1", "h3" })
        T.equal(rows[1].active, true)
        T.equal(rows[1].index, nil, "a holiday row has no progression index")
        T.equal(rows[7].active, false)

        rows = BookList.build(ENTRIES, Kind.BOSS, holidays, active)
        T.equal(ids(rows), { "a", "b" })
        rows = BookList.build(ENTRIES, Kind.HOLIDAY, holidays, active)
        T.equal(ids(rows), { "h2", "h1", "h3" })
    end)

    T.test("find_row finds a shown entry and returns nil for a hidden one", function()
        local rows = BookList.build(ENTRIES, Kind.BOSS)
        T.equal(BookList.find_row(rows, "b"), 2)
        T.equal(BookList.find_row(rows, "mini1"), nil)
    end)
end
