-- Boss Checklist - a page whose content scrolls when it is taller than the page: only what is
-- inside the page shows, and a scroll bar in the Cookbook's textures (up and down arrows, a line
-- and a handle that shows the position) appears on the right while the content does not fit.
-- The mouse wheel scrolls it while the mouse is over it.
--
-- Usage:
--   local scroller = parent:AddChild(ScrollPage(width, height))
--   scroller:Clear()
--   ... add the content to scroller.page, top at y = height / 2 ...
--   scroller:TrackInteractive(button, button_y) -- for each widget that reacts to the mouse
--   scroller:SetContentBottom(bottom_y)          -- the y of the content's bottom (nil: it fits)
-- The origin is the middle of the page's left edge, like the content's.

local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local UI = require "bosschecklist/ui"

local SCROLL_STEP = 40
local SCROLLBAR_X = 12        -- right of the page
local ARROW_SCALE = 0.4       -- quagmire_recipe_scroll_arrow_hover.tex, 46 x 82
local HANDLE_W, HANDLE_H = 20, 28
local SIDE_ROOM = 10          -- shown past the left and right edges, so slot frames stay whole
local BOTTOM_MARGIN = 10      -- left under the content when scrolled to the end

local ScrollPage = Class(Widget, function(self, width, height)
    Widget._ctor(self, "BossChecklistScrollPage")
    self.width = width
    self.height = height
    self.scroll = 0        -- how far the content is scrolled down
    self.max_scroll = 0
    self.interactive = {}  -- widgets that react to the mouse, with their y in the content

    local view = self:AddChild(Widget("view"))
    view:SetScissor(-SIDE_ROOM, -height / 2, width + 2 * SIDE_ROOM, height)
    -- An invisible page-sized image, so the mouse wheel also works over the empty parts.
    local hit_area = view:AddChild(Image(UI.SQUARE_ATLAS, "square.tex"))
    hit_area:SetSize(width, height)
    hit_area:SetPosition(width / 2, 0)
    hit_area:SetTint(1, 1, 1, 0)
    self.page = view:AddChild(Widget("page"))

    self:_BuildScrollbar()
end)

function ScrollPage:_BuildScrollbar()
    local x = self.width + SCROLLBAR_X
    local arrow_y = self.height / 2 - 8
    self.scrollbar = self:AddChild(Widget("scrollbar"))

    local line = self.scrollbar:AddChild(Image(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_bar.tex"))
    line:ScaleToSize(4, 2 * arrow_y - 40)
    line:SetPosition(x, 0)

    local up = self.scrollbar:AddChild(ImageButton(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_arrow_hover.tex"))
    up:SetScale(ARROW_SCALE)
    up:SetPosition(x, arrow_y)
    up:SetOnClick(function() self:ScrollBy(-SCROLL_STEP) end)

    local down = self.scrollbar:AddChild(ImageButton(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_arrow_hover.tex"))
    down:SetScale(-ARROW_SCALE) -- the same arrow, upside down
    down:SetPosition(x, -arrow_y)
    down:SetOnClick(function() self:ScrollBy(SCROLL_STEP) end)

    self.handle = self.scrollbar:AddChild(Image(UI.RECIPEBOOK_ATLAS, "quagmire_recipe_scroll_handle.tex"))
    self.handle:ScaleToSize(HANDLE_W, HANDLE_H)
    self.handle:SetClickable(false)
    self.handle_top = arrow_y - 30
    self.scrollbar:Hide()
end

-- Removes the content, before a new page is built.
function ScrollPage:Clear()
    self.page:KillAllChildren()
    self.interactive = {}
end

-- Remembers a widget that reacts to the mouse (a button, an image with hover text), so it stops
-- reacting while it is scrolled out of the page: the scissor hides it, but does not stop clicks.
function ScrollPage:TrackInteractive(widget, y)
    self.interactive[#self.interactive + 1] = { widget = widget, y = y }
end

-- Called once the content is built: shows the scroll bar if it does not fit, and goes to the top.
function ScrollPage:SetContentBottom(bottom_y)
    local content_h = bottom_y ~= nil and (self.height / 2 - bottom_y + BOTTOM_MARGIN) or 0
    self.max_scroll = math.max(0, content_h - self.height)
    if self.max_scroll > 0 then
        self.scrollbar:Show()
    else
        self.scrollbar:Hide()
    end
    self:_SetScroll(0)
end

function ScrollPage:_SetScroll(scroll)
    self.scroll = math.max(0, math.min(scroll, self.max_scroll))
    self.page:SetPosition(0, self.scroll)
    local half_h = self.height / 2
    for _, item in ipairs(self.interactive) do
        local y = item.y + self.scroll
        item.widget:SetClickable(y <= half_h and y >= -half_h)
    end
    local fraction = self.max_scroll > 0 and self.scroll / self.max_scroll or 0
    self.handle:SetPosition(self.width + SCROLLBAR_X, self.handle_top - fraction * 2 * self.handle_top)
end

function ScrollPage:ScrollBy(delta)
    self:_SetScroll(self.scroll + delta)
end

function ScrollPage:OnControl(control, down)
    if ScrollPage._base.OnControl(self, control, down) then
        return true
    end
    if down and self.focus and self.max_scroll > 0 then
        if control == CONTROL_SCROLLBACK then
            self:ScrollBy(-SCROLL_STEP)
            return true
        elseif control == CONTROL_SCROLLFWD then
            self:ScrollBy(SCROLL_STEP)
            return true
        end
    end
    return false
end

return ScrollPage
