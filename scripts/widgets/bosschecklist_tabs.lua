-- Boss Checklist - the tabs above the book, in the style of the game's Cookbook: "All", then one
-- tab per kind of entry. One tab is selected at a time.
-- It only shows the tabs and reports clicks; which rows a tab lists is decided by the book
-- (see bosschecklist/booklist).
--
-- Usage:
--   local tabs = parent:AddChild(BookTabs(width, function(tab) ... end))
--   tabs:Select(BookList.ALL)
-- The origin is the middle of the row of tabs; the parent should draw it behind the book, so
-- only the top of each tab shows above the page.

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local BookList = require "bosschecklist/booklist"
local Kind = require "bosschecklist/kind"
local UI = require "bosschecklist/ui"

-- Of the 372 x 80 Cookbook tab texture: narrowed, so five tabs fit on the flat part of the book's
-- top edge (149 x 48 each).
local TAB_SCALE_X, TAB_SCALE_Y = 0.4, 0.6
local TAB_TEXT_SIZE = 20
-- The texture's top band is a flourish, so the label sits a little below the tab's middle to look
-- centred in the part that shows above the book.
local LABEL_Y = -2
local ICON_ATLAS = "images/crafting_menu_icons.xml"
local ICON_SIZE = 22
local ICON_GAP = 4

-- How each tab looks. The icons are the game's crafting menu filter icons.
local LOOKS =
{
    [BookList.ALL] = { label = "All" },
    [Kind.BOSS] = { label = "Bosses", icon = "filter_skull.tex" },
    [Kind.MINIBOSS] = { label = "Mini-bosses", icon = "filter_weapon.tex" },
    [Kind.EVENT] = { label = "Events", icon = "station_cartography.tex" },
    [Kind.HOLIDAY] = { label = "Holidays", icon = "filter_events.tex" }, -- the game's own holiday icon
}

-- "All", then one tab per kind, in the kinds' own order.
local function get_tab_keys()
    local keys = { BookList.ALL }
    for _, kind in ipairs(Kind.ORDER) do
        keys[#keys + 1] = kind
    end
    return keys
end

local BookTabs = Class(Widget, function(self, width, on_select)
    Widget._ctor(self, "BossChecklistTabs")
    self.on_select = on_select -- fn(tab), called when a tab is clicked
    self.tabs = {}             -- [key] = button
    self.selected = nil

    local keys = get_tab_keys()
    local spacing = width / #keys
    for i, key in ipairs(keys) do
        local tab = self:AddChild(self:_MakeTab(key, LOOKS[key]))
        tab:SetPosition((i - (#keys + 1) / 2) * spacing, 0)
        self.tabs[key] = tab
    end
end)

function BookTabs:_MakeTab(key, info)
    local tab = ImageButton(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_tab_inactive.tex",
        nil, nil, nil, "quagmire_recipe_tab_active.tex")
    tab:SetNormalScale(TAB_SCALE_X, TAB_SCALE_Y)
    tab:SetFocusScale(TAB_SCALE_X, TAB_SCALE_Y)
    tab:SetText(info.label)
    tab:SetTextSize(TAB_TEXT_SIZE)
    tab:SetFont(HEADERFONT)
    tab:SetTextColour(UICOLOURS.GOLD)
    tab:SetTextFocusColour(UICOLOURS.GOLD)
    tab:SetTextSelectedColour(UICOLOURS.GOLD)
    tab.clickoffset = Vector3(0, 5, 0)

    -- Icon, then label, centred together on the tab.
    local text_w = tab.text:GetRegionSize()
    local icon_w = info.icon ~= nil and (ICON_SIZE + ICON_GAP) or 0
    tab.text:SetPosition(icon_w / 2, LABEL_Y)
    if info.icon ~= nil then
        local icon = tab:AddChild(Image(ICON_ATLAS, info.icon))
        icon:ScaleToSize(ICON_SIZE, ICON_SIZE)
        icon:SetPosition(-text_w / 2 - ICON_GAP / 2, LABEL_Y + 2)
        icon:SetClickable(false)
    end

    tab:SetOnClick(function() self.on_select(key) end)
    return tab
end

-- Shows `key` as the selected tab, in front of the others like the Cookbook does.
function BookTabs:Select(key)
    if self.selected ~= nil then
        self.selected:Unselect()
    end
    self.selected = self.tabs[key]
    if self.selected ~= nil then
        self.selected:Select()
        self.selected:MoveToFront()
    end
end

return BookTabs
