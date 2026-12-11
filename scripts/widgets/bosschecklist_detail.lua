-- Boss Checklist - right page of the book: everything about one boss or event
-- (status, stats, how to find it, drops, tips), a silhouette while a boss is locked, or a holiday
-- (whether it runs in this world and what to do in it).
--
-- Usage:
--   local detail = parent:AddChild(BossDetail(width, height, function(boss_id, is_defeated) ... end))
--   detail:ShowEntry(entry, { status = STATUS.NEXT, defeated_day = nil, can_mark = false,
--                           upcoming_names = { "Deerclops", "Moose/Goose" } })
--   detail:ShowHoliday(holiday, is_active)
-- The origin is the middle of the page's left edge. The page is built top to bottom: each
-- _Add* method that takes a y starts there and returns the y below what it added.
-- The look follows the game's Cookbook: a centred title over a flourish, the portrait in a slot
-- frame, and centred section headings over a short line. Text never leaves the page: it is built
-- on a widgets/bosschecklist_scrollpage, which scrolls when the text is taller than the page.

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local Text = require "widgets/text"
local TEMPLATES = require "widgets/redux/templates"
local ScrollPage = require "widgets/bosschecklist_scrollpage"
local Drops = require "bosschecklist/drops"
local GameData = require "bosschecklist/gamedata"
local Kind = require "bosschecklist/kind"
local PearlTasks = require "bosschecklist/pearl_tasks"
local UI = require "bosschecklist/ui"
local STATUS = require("bosschecklist/progression").STATUS

local TITLE_SIZE = 38
local PORTRAIT_SIZE = 96         -- the slot frame; the picture inside is a bit smaller
local PORTRAIT_PADDING = 12
local LOCKED_PORTRAIT_SIZE = 220
local SECTION_SIZE = 25
local SECTION_GAP = 6
local TITLE_LINE_SCALE = 0.8     -- quagmire_recipe_line_break.tex, 352 wide
local SECTION_LINE_SCALE = 0.55  -- quagmire_recipe_line_veryshort.tex, 260 wide
local ICON_SIZE, ICON_GAP = 56, 6
local ICONS_PER_ROW = 8
local MAX_DROP_ROWS = 2
local MARK_BUTTON_SIZE = { 150, 40 }
local TASK_CHECK_SIZE = 28       -- the check mark right of a done task
local TASK_GAP = 6

local STATUS_TEXT =
{
    [STATUS.OPTIONAL] = "Optional mini-entry",
    [STATUS.NEXT] = "Next entry to defeat",
    [STATUS.UPCOMING] = "Coming up (can be fought now)",
    [STATUS.PENDING] = "Not defeated yet",
}

-- Words that depend on the kind of entry: bosses are defeated, events are done.
local BOSS_WORDS =
{
    done = "Defeated",
    status = STATUS_TEXT,
    how = "How to find / summon",
    drops = "Drops",
    mark = "Mark defeated",
}
local WORDS =
{
    [Kind.EVENT] =
    {
        done = "Done",
        status = { [STATUS.OPTIONAL] = "Not done yet" },
        how = "How to do it",
        drops = "Rewards",
        mark = "Mark done",
    },
}

local function get_words(entry)
    return WORDS[Kind.of(entry)] or BOSS_WORDS
end

local STATUS_COLOUR =
{
    [STATUS.DEFEATED] = UI.DEFEATED_COLOUR,
    [STATUS.OPTIONAL] = UI.OPTIONAL_COLOUR,
}

local function get_status_text(entry, view)
    local words = get_words(entry)
    if view.status == STATUS.DEFEATED then
        local day = view.defeated_day or 0
        return day > 0 and string.format("%s (first on day %d)", words.done, day) or words.done
    end
    return words.status[view.status] or STATUS_TEXT[view.status] or STATUS_TEXT[STATUS.PENDING]
end

-- "Health: 4000   Damage: 75 (+10 planar)", or nil when the game has no numbers for this boss.
local function get_stats_line(entry)
    local stats = GameData.get_stats(entry)
    if stats == nil then
        return nil
    end
    local parts = {}
    if stats.health ~= nil then
        parts[#parts + 1] = "Health: " .. stats.health
    end
    if stats.damage ~= nil then
        local planar = stats.planardamage ~= nil and (" (+" .. stats.planardamage .. " planar)") or ""
        parts[#parts + 1] = "Damage: " .. stats.damage .. planar
    end
    return #parts > 0 and table.concat(parts, "   ") or nil
end

-- The lines beside the portrait: what and where, when, the status, then (for bosses) the
-- Scrapbook numbers and the respawn time. Events skip those: the numbers of a place mean nothing.
local function get_header_lines(entry, view)
    local lines =
    {
        { string.format("%s  -  %s", entry.category or "Boss", entry.location or "?"), nil, 2 },
        { "When: " .. (entry.when or "?") },
        { get_status_text(entry, view), STATUS_COLOUR[view.status] or UI.HEADER_COLOUR },
    }
    if Kind.of(entry) ~= Kind.EVENT then
        local stats = get_stats_line(entry)
        if stats ~= nil then
            lines[#lines + 1] = { stats }
        end
        local respawn = GameData.get_respawn_text(entry)
        if respawn ~= nil then
            lines[#lines + 1] = { "Respawn: " .. respawn, nil, 2 }
        end
    end
    return lines
end

-------------------------------------------------------------------------------

local BossDetail = Class(Widget, function(self, width, height, on_mark)
    Widget._ctor(self, "BossChecklistDetail")
    self.page_w = width
    self.page_h = height
    self.on_mark = on_mark -- fn(entry_id, is_defeated), called by the mark button
    self.scroller = self:AddChild(ScrollPage(width, height))
    self.page = self.scroller.page -- everything below is built on the scrolled page
end)

-- view: { status = STATUS.*, defeated_day = number or nil, can_mark = bool,
--         upcoming_names = array of boss titles shown in the hint of a locked boss,
--         pearl_tasks = Pearl's progress (bosschecklist/pearl_tasks) for an entry with pearl_tasks,
--                       nil while it is not known }
function BossDetail:ShowEntry(entry, view)
    self.scroller:Clear()
    if view.status == STATUS.LOCKED then
        self:_BuildLocked(entry, view)
        self.scroller:SetContentBottom(nil)
    else
        self.scroller:SetContentBottom(self:_BuildRevealed(entry, view))
    end
end

-------------------------------------------------------------------------------
-- Holiday
-------------------------------------------------------------------------------

local HOLIDAY_STATUS =
{
    [true] = "Running in this world",
    [false] = "Not running: the host can turn it on in the world settings",
}

function BossDetail:ShowHoliday(holiday, is_active)
    self.scroller:Clear()
    local width = self.page_w
    local y = self:_AddTitle(holiday)
    y = self:_AddHeader(holiday, y, {
        { "Holiday" },
        { HOLIDAY_STATUS[is_active == true], is_active and UI.HOLIDAY_ACTIVE_COLOUR or UI.LOCKED_COLOUR, 3 },
    })
    y = UI.add_paragraph(self.page, 0, y, width, holiday.summary, CHATFONT, UI.BODY_SIZE, UI.TEXT_COLOUR, 2)
    y = self:_AddSection("What to do", "- " .. table.concat(holiday.todo, "\n- "), y, width, 10)
    if holiday.tips ~= nil then
        y = self:_AddSection("Tips", holiday.tips, y, width, 3)
    end
    self.scroller:SetContentBottom(y)
end

-------------------------------------------------------------------------------
-- Locked boss
-------------------------------------------------------------------------------

function BossDetail:_BuildLocked(entry, view)
    local center_x = self.page_w / 2

    local portrait = UI.add_portrait(self.page, entry, LOCKED_PORTRAIT_SIZE, true)
    portrait:SetPosition(center_x, 70)

    local title = self.page:AddChild(Text(HEADERFONT, 40, UI.LOCKED_NAME, UI.HEADER_COLOUR))
    title:SetClickable(false)
    title:SetPosition(center_x, -80)

    local names = view.upcoming_names or {}
    local hint = #names > 0
        and string.format("Defeat %s to reveal the next entry.", table.concat(names, " or "))
        or "Defeat earlier bosses to reveal this one."
    local text = self.page:AddChild(Text(CHATFONT, UI.BODY_SIZE + 2, "", UI.TEXT_COLOUR))
    text:SetClickable(false)
    text:SetMultilineTruncatedString(hint, 3, self.page_w - 40, nil, true)
    text:SetPosition(center_x, -130)

    self:_AddMarkButton(entry, view, center_x, -200)
end

-------------------------------------------------------------------------------
-- Revealed boss or event
-------------------------------------------------------------------------------

function BossDetail:_BuildRevealed(entry, view)
    local width = self.page_w
    local words = get_words(entry)
    local y = self:_AddTitle(entry)
    local lines_bottom
    y, lines_bottom = self:_AddHeader(entry, y, get_header_lines(entry, view))
    self:_AddMarkButton(entry, view, PORTRAIT_SIZE + 15 + MARK_BUTTON_SIZE[1] / 2, lines_bottom - MARK_BUTTON_SIZE[2] / 2 - 4)
    y = math.min(y, lines_bottom - (view.can_mark and MARK_BUTTON_SIZE[2] + 8 or 0) - 10)
    y = self:_AddSection(words.how, entry.summon or "?", y, width, 7)
    if entry.pearl_tasks then
        y = self:_AddPearlTasks(view.pearl_tasks, y, width)
    end
    y = self:_AddDrops(entry, words, y, width)
    if entry.tips ~= nil then
        y = self:_AddSection("Tips", entry.tips, y, width, 3)
    end
    return y -- the bottom of the content
end

-- Adds a centred image from the Cookbook atlas (its lines and flourishes) at y.
function BossDetail:_AddLine(tex, y, scale)
    local line = self.page:AddChild(Image(UI.RECIPEBOOK_ATLAS, tex))
    line:SetScale(scale, scale)
    line:SetPosition(self.page_w / 2, y)
    line:SetClickable(false)
end

-- A centred heading over a short line, then the body text (if any) below it.
function BossDetail:_AddSection(title, body, y, width, max_lines)
    local heading = self.page:AddChild(Text(HEADERFONT, SECTION_SIZE, title, UI.HEADER_COLOUR))
    heading:SetClickable(false)
    y = y - SECTION_GAP - SECTION_SIZE / 2
    heading:SetPosition(self.page_w / 2, y)
    y = y - SECTION_SIZE / 2 - 2
    self:_AddLine("quagmire_recipe_line_veryshort.tex", y - 4, SECTION_LINE_SCALE)
    y = y - 10
    if body ~= nil then
        y = UI.add_paragraph(self.page, 0, y - 2, width, body, CHATFONT, UI.BODY_SIZE, UI.TEXT_COLOUR, max_lines)
    end
    return y
end

-- The centred title over a flourish, at the top of the page. Returns the y below it.
function BossDetail:_AddTitle(entry)
    local y = self.page_h / 2 - TITLE_SIZE / 2
    local title = self.page:AddChild(Text(HEADERFONT, TITLE_SIZE, "", UI.HEADER_COLOUR))
    title:SetClickable(false)
    title:SetTruncatedString(GameData.get_title(entry), self.page_w, nil, true)
    title:SetPosition(self.page_w / 2, y)
    y = y - TITLE_SIZE / 2 - 12
    self:_AddLine("quagmire_recipe_line_break.tex", y, TITLE_LINE_SCALE)
    return y - 18
end

-- The portrait in a slot frame, with `lines` beside it: each line is { text, colour?, max_lines? }.
-- Returns the y below the whole block, and the y below the lines (for something to go under them).
function BossDetail:_AddHeader(entry, y, lines)
    local frame = self.page:AddChild(Image(UI.RECIPEBOOK_ATLAS, "cookbook_known.tex"))
    frame:ScaleToSize(PORTRAIT_SIZE, PORTRAIT_SIZE)
    frame:SetClickable(false)
    frame:SetPosition(PORTRAIT_SIZE / 2, y - PORTRAIT_SIZE / 2)
    local portrait = UI.add_portrait(self.page, entry, PORTRAIT_SIZE - PORTRAIT_PADDING, false)
    portrait:SetPosition(frame:GetPosition())

    local x = PORTRAIT_SIZE + 15
    local text_y = y - 2
    for i, line in ipairs(lines) do
        text_y = UI.add_paragraph(self.page, x, text_y - (i > 1 and 2 or 0), self.page_w - x, line[1],
            CHATFONT, UI.BODY_SIZE, line[2] or UI.TEXT_COLOUR, line[3] or 1)
    end
    return math.min(text_y, y - PORTRAIT_SIZE) - 10, text_y
end

function BossDetail:_AddMarkButton(entry, view, x, y)
    if not view.can_mark or self.on_mark == nil then
        return
    end
    local is_defeated = view.status == STATUS.DEFEATED
    local button = self.page:AddChild(TEMPLATES.StandardButton(function()
        self.on_mark(entry.id, not is_defeated)
    end, is_defeated and "Unmark" or get_words(entry).mark, MARK_BUTTON_SIZE))
    button:SetPosition(x, y)
    self.scroller:TrackInteractive(button, y)
end

-------------------------------------------------------------------------------
-- Pearl's tasks
-------------------------------------------------------------------------------

local NO_PEARL_DATA = "Pearl's progress is not known yet. It appears once she is loaded on the surface."

local function get_task_title(task, state)
    if task.id == PearlTasks.HEAVY_FISH_ID and not state.done[task.id] then
        return string.format("%s (%d / %d)", task.title, state.heavy_fish, PearlTasks.HEAVY_FISH_NEEDED)
    end
    return task.title
end

-- One task: its title and how to do it, with a check mark on the right when it is done (the same
-- place as in the list on the left page).
function BossDetail:_AddTask(task, state, y, width)
    local is_done = state.done[task.id] == true
    if is_done then
        local check = self.page:AddChild(Image(UI.CHECKMARK_ATLAS, UI.CHECKMARK_TEX))
        check:ScaleToSize(TASK_CHECK_SIZE, TASK_CHECK_SIZE)
        check:SetClickable(false)
        check:SetPosition(width - TASK_CHECK_SIZE / 2, y - TASK_CHECK_SIZE / 2)
    end

    local text_w = width - TASK_CHECK_SIZE - 8
    local text_y = UI.add_paragraph(self.page, 0, y, text_w, get_task_title(task, state),
        CHATFONT, UI.BODY_SIZE, is_done and UI.DEFEATED_COLOUR or UI.HEADER_COLOUR, 2)
    text_y = UI.add_paragraph(self.page, 0, text_y, text_w, task.how,
        CHATFONT, UI.BODY_SIZE - 4, UI.TEXT_COLOUR, 3)
    return math.min(text_y, y - (is_done and TASK_CHECK_SIZE or 0)) - TASK_GAP
end

-- "Her tasks": friendship level, how many tasks are done, then every task.
function BossDetail:_AddPearlTasks(state, y, width)
    if state == nil then
        return self:_AddSection("Her tasks", NO_PEARL_DATA, y, width, 3)
    end
    local summary = string.format("Friendship: %d / %d   Tasks done: %d / %d", state.level,
        PearlTasks.MAX_LEVEL, PearlTasks.count_done(state), #PearlTasks.list)
    y = self:_AddSection("Her tasks", summary, y, width, 2) - TASK_GAP
    for _, task in ipairs(PearlTasks.list) do
        y = self:_AddTask(task, state, y, width)
    end
    return y
end

-------------------------------------------------------------------------------
-- Drops
-------------------------------------------------------------------------------

function BossDetail:_AddDropSlot(drop, x, y)
    local slot = self.page:AddChild(Widget("drop"))
    slot:SetPosition(x, y)

    local bg = slot:AddChild(Image(UI.RECIPEBOOK_ATLAS, "ingredient_slot.tex"))
    bg:ScaleToSize(ICON_SIZE, ICON_SIZE)
    bg:SetHoverText(drop.name .. "\n" .. drop.details, { offset_y = 60 })
    self.scroller:TrackInteractive(bg, y) -- the image with the hover text is what reacts to the mouse

    local atlas, tex = GameData.get_item_icon(drop.prefab)
    if atlas ~= nil then
        local icon = slot:AddChild(Image(atlas, tex))
        icon:ScaleToSize(ICON_SIZE - 8, ICON_SIZE - 8)
        icon:SetClickable(false)
    else
        local label = slot:AddChild(Text(CHATFONT, 14, "", UI.TEXT_COLOUR))
        label:SetMultilineTruncatedString(drop.name, 3, ICON_SIZE - 4, nil, true)
        label:SetClickable(false)
    end

    local amount = slot:AddChild(Text(CHATFONT, 18, "", UI.TEXT_COLOUR))
    amount:SetTruncatedString(drop.amount, ICON_SIZE + ICON_GAP, nil, true)
    amount:SetPosition(0, -ICON_SIZE / 2 - 10)
    amount:SetClickable(false)
end

-- Events without a fixed reward have no drops section at all.
function BossDetail:_AddDrops(entry, words, y, width)
    local drops = Drops.for_boss(entry)
    if #drops == 0 and entry.drops_note == nil and Kind.of(entry) == Kind.EVENT then
        return y
    end
    y = self:_AddSection(words.drops, nil, y, width)

    if #drops == 0 and entry.drops_note == nil then
        y = UI.add_paragraph(self.page, 0, y - 6, width, "No drops.", CHATFONT, UI.BODY_SIZE, UI.TEXT_COLOUR, 1)
    else
        local top = y - 6
        local cell_w = ICON_SIZE + ICON_GAP
        local cell_h = ICON_SIZE + 22
        local shown = math.min(#drops, ICONS_PER_ROW * MAX_DROP_ROWS)
        for i = 1, shown do
            local column = (i - 1) % ICONS_PER_ROW
            local row = math.floor((i - 1) / ICONS_PER_ROW)
            self:_AddDropSlot(drops[i], column * cell_w + ICON_SIZE / 2, top - row * cell_h - ICON_SIZE / 2)
        end
        y = top - math.ceil(shown / ICONS_PER_ROW) * cell_h
        if #drops > shown then
            y = UI.add_paragraph(self.page, 0, y, width, string.format("...and %d more", #drops - shown),
                CHATFONT, UI.BODY_SIZE - 2, UI.TEXT_COLOUR, 1)
        end
    end

    if entry.drops_note ~= nil then
        y = UI.add_paragraph(self.page, 0, y - 2, width, entry.drops_note, CHATFONT, UI.BODY_SIZE - 2, UI.TEXT_COLOUR, 3)
    end
    return y
end

return BossDetail
