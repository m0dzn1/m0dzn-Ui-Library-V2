                control.Frame = row
                return control
            end

            table.insert(tab._cards, card)
            tab._updateCanvas()
            return card
        end

        table.insert(window._tabs, tab)
        if not window._selectedTab then
            selectTab(tab)
        end
        return tab
    end

    m0dzn._activeWindow = window
    return window
end

function m0dzn:Notify(options)
    if self._activeWindow and self._activeWindow.Notify then
        self._activeWindow:Notify(options)
    else
        warn("[m0dzn UI V2] Create a window before calling m0dzn:Notify().")
    end
end

function m0dzn:Destroy()
    if self._activeWindow and self._activeWindow.Destroy then
        self._activeWindow:Destroy()
    end
end

return m0dzn
