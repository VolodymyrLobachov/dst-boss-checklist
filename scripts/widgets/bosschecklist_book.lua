-- Boss Checklist - the book: HUD button, book frame, tabs and the left page (the list), in the
-- style of the game's Cookbook. The right page is widgets/bosschecklist_detail. What is revealed
-- is decided by bosschecklist/progression and which rows are listed by bosschecklist/booklist;
-- this widget only draws the result.

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local TEMPLATES = require "widgets/redux/templates"
local BossDetail = require "widgets/bosschecklist_detail"
local BookTabs = require "widgets/bosschecklist_tabs"
local BookList = require "bosschecklist/booklist"
local Codec = require "bosschecklist/codec"
local Config = require "bosschecklist/config"
local GameData = require "bosschecklist/gamedata"
local Progression = require "bosschecklist/progression"
local Registry = require "bosschecklist/registry"
local UI = require "bosschecklist/ui"

local STATUS = Progression.STATUS

-- The HUD is laid out for 1280 x 720 and scaled to the screen, so the book and the tabs above it
-- (about 680 high) fit on any screen.
local BOOK_W, BOOK_H = 960, 640
local PAGE_MARGIN = 30
local LIST_W = 320
local SPINE_X = -BOOK_W / 2 + LIST_W + PAGE_MARGIN

-- The right page sits on the Cookbook's darker block, with the text inset from its edges.
-- The book's right edge is torn and curled, so the block keeps a wider margin there.
local BLOCK_RIGHT_MARGIN = 58
local BLOCK_W, BLOCK_H = BOOK_W / 2 - BLOCK_RIGHT_MARGIN - SPINE_X, BOOK_H - 70
local BLOCK_X = SPINE_X + BLOCK_W / 2
local BLOCK_PADDING = 22
-- The page is inset on every side, so text that scrolls out is cut on the block's flat inside,
-- never on its rough edge.
local DETAIL_W, DETAIL_H = BLOCK_W - 2 * BLOCK_PADDING, BLOCK_H - 2 * BLOCK_PADDING

local ROW_W, ROW_H = 290, 44
local ROW_ICON = 38
local ROW_CHECK = 36
local ROW_TEXT_SIZE = 24
-- Left page, top to bottom: the title, the counter under it, then the list hanging from just under
-- the counter. The list must end above the book's torn bottom edge.
local TITLE_Y = BOOK_H / 2 - 50
local PROGRESS_Y = TITLE_Y - 36
local LIST_TOP_Y = PROGRESS_Y - 26
local VISIBLE_ROWS = 10

-- The tabs stand on the flat part of the book's top edge (its corners are torn and curled);
-- only their tops show above the page.
local TABS_W, TABS_Y = 720, BOOK_H / 2 + 14
local LIST_LINE_SCALE = 0.55 -- quagmire_recipe_line.tex, 588 wide

-- The button sits in the bottom-right corner, left of the map button and right of the
-- inventory bar, so it never overlaps the backpack. The book opens in the screen centre.
local BUTTON_TEX = "book_brimstone.tex"
local BUTTON_X, BUTTON_Y = -185, 55
local BUTTON_SIZE = 64

-- "Large" book size: as big as the game's Cookbook, whose 900 x 550 backdrop sits on a root that
-- scales with the screen without the HUD's limit (screens/cookbookpopupscreen.lua). The book is
-- scaled to the same height.
local COOKBOOK_H = 550
local LARGE_SCALE = COOKBOOK_H / BOOK_H

-- How often (seconds) the open book checks whether the player is still alone in the world.
local AUTOPAUSE_CHECK_PERIOD = 1

local BossChecklistBook = Class(Widget, function(self, owner, request_set_defeated)
    Widget._ctor(self, "BossChecklistBook")
    self.owner = owner
    self.request_set_defeated = request_set_defeated -- fn(entry_id, is_defeated): asks the server
    self.entries = Registry.list
    self.defeated = {}  -- [entry_id] = day, as replicated by the server
    self.state = Progression.compute(self.entries, self.defeated, Config)
    self.holidays = Registry.holidays
    -- Holidays are set in the world settings, so they do not change while the world runs.
    self.active_holidays = GameData.get_active_holidays(self.holidays)
    self.tab = BookList.ALL -- per player, for this session only
    self.rows = self:_BuildRows()
    self.selected_id = nil -- id of the selected entry or holiday

    self.is_large = Config.book_size == "large"
    self.button_root = self:_AddRoot("button_root", ANCHOR_RIGHT, ANCHOR_BOTTOM, MAX_HUD_SCALE)
    self.book_root = self:_AddRoot("book_root", ANCHOR_MIDDLE, ANCHOR_MIDDLE,
        not self.is_large and MAX_HUD_SCALE or nil)

    -- In a game alone the book pauses the world while it is open, like the Cookbook does.
    self.autopaused = false
    self.autopause_check_timer = 0
    -- If the HUD goes away with the book open (death, leaving), let the world run again.
    self.inst:ListenForEvent("onremove", function() self:_SetAutopaused(false) end)

    self:_BuildButton()
    self:_BuildBook()
    self:_BuildTabs()
    self:_BuildListPage()

    self.detail = self.book:AddChild(BossDetail(DETAIL_W, DETAIL_H, function(id, is_defeated)
        if self.request_set_defeated ~= nil then
            self.request_set_defeated(id, is_defeated)
        end
    end))
    self.detail:SetPosition(SPINE_X + BLOCK_PADDING, 0)

    -- The server replicates the defeated list through a netvar on the world network entity.
    if TheWorld ~= nil and TheWorld.net ~= nil then
        self.inst:ListenForEvent("bosschecklist_dirty", function() self:OnDefeatedChanged() end, TheWorld.net)
    end
    self:OnDefeatedChanged()
end)

-------------------------------------------------------------------------------
-- Construction
-------------------------------------------------------------------------------

-- A root that keeps its place and scales with the screen. max_upscale caps the scale on big
-- screens like the rest of the HUD; nil lets it grow like the game's popup screens.
function BossChecklistBook:_AddRoot(name, h_anchor, v_anchor, max_upscale)
    local root = self:AddChild(Widget(name))
    root:SetHAnchor(h_anchor)
    root:SetVAnchor(v_anchor)
    root:SetScaleMode(SCALEMODE_PROPORTIONAL)
    if max_upscale ~= nil then
        root:SetMaxPropUpscale(max_upscale)
    end
    return root
end

function BossChecklistBook:_BuildButton()
    self.button = self.button_root:AddChild(ImageButton(GetInventoryItemAtlas(BUTTON_TEX), BUTTON_TEX))
    self.button:ForceImageSize(BUTTON_SIZE, BUTTON_SIZE)
    self.button:SetNormalScale(1)
    self.button:SetFocusScale(1.12)
    self.button:SetPosition(BUTTON_X, BUTTON_Y)
    self.button:SetOnClick(function() self:Toggle() end)
    self.button:SetHoverText(string.format("Boss Checklist (%s)", tostring(Config.toggle_key)), { offset_y = 60 })
    if not Config.show_tab then
        self.button:Hide()
    end
end

function BossChecklistBook:_BuildBook()
    self.book = self.book_root:AddChild(Widget("book"))
    self.book:Hide()
    if self.is_large then
        self.book:SetScale(LARGE_SCALE)
    end

    self.bg = self.book:AddChild(Image(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_menu_bg.tex"))
    self.bg:SetSize(BOOK_W, BOOK_H)

    local block = self.book:AddChild(Image(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_menu_block.tex"))
    block:ScaleToSize(BLOCK_W, BLOCK_H)
    block:SetPosition(BLOCK_X, 0)

    self.close_btn = self.book:AddChild(ImageButton(UI.GLOBAL_ATLAS, "close.tex"))
    self.close_btn:SetPosition(BOOK_W / 2 - 30, BOOK_H / 2 - 30)
    self.close_btn:SetScale(0.6)
    self.close_btn:SetOnClick(function() self:Close() end)
    self.close_btn:SetHoverText("Close")
end

function BossChecklistBook:_BuildTabs()
    self.tabs = self.book:AddChild(BookTabs(TABS_W, function(tab) self:SelectTab(tab) end))
    self.tabs:SetPosition(0, TABS_Y)
    self.tabs:MoveToBack() -- behind the book, so only the tops of the tabs show
    self.tabs:Select(self.tab)
end

-- A Cookbook line across the list at y; flipped (upside down) for the bottom edge.
local function add_list_line(page, y, flipped)
    local line = page:AddChild(Image(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_line.tex"))
    line:SetScale(LIST_LINE_SCALE, flipped and -LIST_LINE_SCALE or LIST_LINE_SCALE)
    line:SetPosition(0, y)
    line:SetClickable(false)
end

-- The Cookbook's scroll bar textures.
local function style_scrollbar(list)
    list.up_button:SetTextures(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_arrow_hover.tex")
    list.up_button:SetScale(0.5)
    list.down_button:SetTextures(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_arrow_hover.tex")
    list.down_button:SetScale(-0.5)
    list.scroll_bar_line:SetTexture(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_bar.tex")
    list.scroll_bar_line:SetScale(0.8)
    list.position_marker:SetTextures(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_handle.tex")
    list.position_marker.image:SetTexture(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_handle.tex")
    list.position_marker:SetScale(0.6)
end

function BossChecklistBook:_BuildListPage()
    local page = self.book:AddChild(Widget("listpage"))
    page:SetPosition(-BOOK_W / 2 + PAGE_MARGIN + LIST_W / 2, 0)

    local title = page:AddChild(Text(HEADERFONT, 38, "Boss Checklist", UI.HEADER_COLOUR))
    title:SetPosition(0, TITLE_Y)

    self.progress = page:AddChild(Text(CHATFONT, 24, "", UI.TEXT_COLOUR))
    self.progress:SetPosition(0, PROGRESS_Y)

    self.list = page:AddChild(TEMPLATES.ScrollingGrid(self.rows, {
        scroll_context = {},
        widget_width = ROW_W,
        widget_height = ROW_H + 2,
        num_visible_rows = VISIBLE_ROWS,
        num_columns = 1,
        item_ctor_fn = function() return self:_MakeRow() end,
        apply_fn = function(_, row, data, row_index) self:_UpdateRow(row, data, row_index) end,
        scrollbar_offset = 18,
        scrollbar_height_offset = -40,
        peek_percent = 0,
        end_offset = 1,
    }))
    local list_half_h = VISIBLE_ROWS * (ROW_H + 2) / 2
    local list_y = LIST_TOP_Y - list_half_h
    self.list:SetPosition(-8, list_y)
    style_scrollbar(self.list)

    add_list_line(page, list_y + list_half_h + 6, false)
    add_list_line(page, list_y - list_half_h - 4, true)
end

-------------------------------------------------------------------------------
-- List rows (reused by the scrolling grid as the list scrolls)
-------------------------------------------------------------------------------

function BossChecklistBook:_MakeRow()
    local row = Widget("bossrow")
    row.bg = row:AddChild(TEMPLATES.ListItemBackground(ROW_W, ROW_H, function()
        if row.data_index ~= nil then
            self:Select(row.data_index)
        end
    end))
    row.focus_forward = row.bg

    row.portrait_root = row:AddChild(Widget("portrait_root"))
    row.portrait_root:SetPosition(-ROW_W / 2 + 4 + ROW_ICON / 2, 0)

    row.name = row:AddChild(Text(CHATFONT, ROW_TEXT_SIZE, "", UI.TEXT_COLOUR))
    row.name:SetClickable(false)

    row.check = row:AddChild(Image(UI.CHECKMARK_ATLAS, UI.CHECKMARK_TEX))
    row.check:ScaleToSize(ROW_CHECK, ROW_CHECK)
    row.check:SetPosition(ROW_W / 2 - ROW_CHECK / 2 - 4, 2)
    row.check:SetClickable(false)

    -- Marks a holiday that is running in this world.
    row.now = row:AddChild(Text(HEADERFONT, 22, "Now", UI.HOLIDAY_ACTIVE_COLOUR))
    row.now:SetPosition(ROW_W / 2 - 26, 0)
    row.now:SetClickable(false)
    return row
end

local function set_shown(widget, is_shown)
    if is_shown then
        widget:Show()
    else
        widget:Hide()
    end
end

-- data is a BookList row ({ entry, index } or, for a holiday, { entry, active }), or nil for the
-- empty rows the grid keeps past the end of the list. row_index is the row's place in self.rows.
function BossChecklistBook:_UpdateRow(row, data, row_index)
    if data == nil then
        row.data_index = nil
        row:Hide()
        return
    end
    row.data_index = row_index
    row:Show()

    local entry = data.entry
    local is_holiday = data.index == nil
    local status = not is_holiday and self.state.status[data.index] or nil
    local locked = status == STATUS.LOCKED

    row.portrait_root:KillAllChildren()
    UI.add_portrait(row.portrait_root, entry, ROW_ICON, locked)

    local name = locked and UI.LOCKED_NAME or GameData.get_title(entry)
    row.name:SetTruncatedString(name, ROW_W - ROW_ICON - 50, nil, true)
    local name_w = row.name:GetRegionSize()
    row.name:SetPosition(-ROW_W / 2 + ROW_ICON + 12 + name_w / 2, 0)
    if is_holiday then
        row.name:SetColour(data.active and UI.HOLIDAY_ACTIVE_COLOUR or UI.LOCKED_COLOUR)
    else
        row.name:SetColour(UI.get_name_colour(status))
    end

    set_shown(row.check, status == STATUS.DEFEATED)
    set_shown(row.now, is_holiday and data.active)

    if entry.id == self.selected_id then
        row.bg:Select()
    else
        row.bg:Unselect()
    end
end

-------------------------------------------------------------------------------
-- Open / close
-------------------------------------------------------------------------------

function BossChecklistBook:IsOpen()
    return self.book:IsVisible()
end

-- True while the mouse is over the open book (used to stop the camera from zooming).
function BossChecklistBook:IsMouseOver()
    return self:IsOpen() and self.book.focus == true
end

-- The game counts these requests (mainfunctions.lua, SetAutopaused / DoAutopause), so every
-- request is undone exactly once. It also needs Autopause on in the game's options.
function BossChecklistBook:_SetAutopaused(paused)
    if paused ~= self.autopaused then
        self.autopaused = paused
        SetAutopaused(paused)
    end
end

-- Alone in the world: the same test the game's pause menu uses to say it will auto-pause
-- (screens/redux/pausescreen.lua). With other players the world must keep running for them.
local function is_alone()
    return #GetPlayerClientTable() == 1
end

-- The book pauses the world only while it is open and nobody else is playing. Players can join
-- or leave while it is open, so this is checked again every second (see OnUpdate).
function BossChecklistBook:_RefreshAutopause()
    self:_SetAutopaused(self:IsOpen() and is_alone())
end

-- Runs every frame while the book is open, also while the world is paused (it is a UI update,
-- not a sim task, which would stop with the world).
function BossChecklistBook:OnUpdate(dt)
    self.autopause_check_timer = self.autopause_check_timer - dt
    if self.autopause_check_timer <= 0 then
        self.autopause_check_timer = AUTOPAUSE_CHECK_PERIOD
        self:_RefreshAutopause()
    end
end

-- Opens the book on the next boss to defeat (the last boss once every boss is defeated), or on
-- the first row when the tab does not show bosses.
function BossChecklistBook:Open()
    self.book:Show()
    self:_RefreshAutopause()
    self.autopause_check_timer = AUTOPAUSE_CHECK_PERIOD
    self:StartUpdating()
    local entry = self.entries[self.state.current_index or #Registry.bosses]
    self:SelectEntry(entry ~= nil and entry.id or nil)
end

function BossChecklistBook:Close()
    self.book:Hide()
    self:StopUpdating()
    self:_SetAutopaused(false)
end

function BossChecklistBook:Toggle()
    if self:IsOpen() then
        self:Close()
    else
        self:Open()
    end
end

-------------------------------------------------------------------------------
-- State
-------------------------------------------------------------------------------

function BossChecklistBook:OnDefeatedChanged()
    local net = TheWorld ~= nil and TheWorld.net or nil
    local netvar = net ~= nil and net.bosschecklist_defeated or nil
    self.defeated = Codec.decode(netvar ~= nil and netvar:value() or nil)
    self.state = Progression.compute(self.entries, self.defeated, Config)

    self:_RefreshProgress()
    self.list:RefreshView()
    if self:IsOpen() then
        self:RefreshDetail()
    end
end

function BossChecklistBook:_BuildRows()
    return BookList.build(self.entries, self.tab, self.holidays, self.active_holidays)
end

-- With only holidays shown there is nothing to count, so the counter is left empty.
function BossChecklistBook:_RefreshProgress()
    local done, total = BookList.count(self.entries, self.defeated, self.tab)
    self.progress:SetString(total > 0 and string.format("Completed: %d / %d", done, total) or "")
end

function BossChecklistBook:SelectTab(tab)
    self.tab = tab
    self.tabs:Select(tab)
    self.rows = self:_BuildRows()
    self.list:SetItemsData(self.rows)
    self:_RefreshProgress()
    self:SelectEntry(self.selected_id)
end

-- Selects a row by its place in self.rows.
function BossChecklistBook:Select(row_index)
    local row = self.rows[row_index]
    self.selected_id = row ~= nil and row.entry.id or nil
    self.list:RefreshView()
    self:RefreshDetail()
end

-- Selects the entry with this id, or the first row when it is not listed (e.g. on another tab).
function BossChecklistBook:SelectEntry(id)
    self:Select(BookList.find_row(self.rows, id) or 1)
end

function BossChecklistBook:_GetUpcomingNames()
    local names = {}
    for i, index in ipairs(Progression.get_upcoming(self.state)) do
        names[i] = GameData.get_title(self.entries[index])
    end
    return names
end

function BossChecklistBook:RefreshDetail()
    local row = self.rows[BookList.find_row(self.rows, self.selected_id) or 0]
    if row == nil then
        return
    end
    if row.index == nil then
        self.detail:ShowHoliday(row.entry, row.active)
        return
    end
    local entry = row.entry
    self.detail:ShowEntry(entry, {
        status = self.state.status[row.index],
        defeated_day = self.defeated[entry.id],
        can_mark = Config.can_mark(TheNet:GetIsServerAdmin()),
        upcoming_names = self:_GetUpcomingNames(),
    })
end

return BossChecklistBook
