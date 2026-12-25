# In-game checks

Restart the game after staging. Use a copy of a save. Turn on "K247 Control Panel" and "K247 example pages".

- [x] The K gear is in the top menu. EX is not. EX WINDOW is.
- [x] The K gear opens the window, and closes it again.
- [x] The list shows Control Panel first, then the mods from A to Z.
- [x] Platform Picker, Line Insights and Line Name Studio say "Update this mod" until their 2.0.
- [x] A click on a value selects it at once. The buttons line up on both sides.
- [x] The Helicopter Maintenance example scrolls, and has a Help tab.
- [ ] EX WINDOW opens the window on the Helicopter Maintenance example, also when the window is open on another page.
- [ ] "Icons that only open settings: Shown" brings EX back at once. After save and load it is still there.
- [ ] Without K247 Control Panel, EX shows and EX WINDOW does nothing.
- [x] No `[kesso247_control_panel]` error lines in stdout.txt.

With the 2.0 branches of the other mods staged:

- [ ] The icons of Platform Picker and Line Insights are gone. Those of Line Name Studio and Warehouse Transfer stay.
- [ ] Each of the three mods has its page, and a change there takes effect at once.
- [ ] Platform Picker has its Help tab.
- [ ] Line Name Studio, Settings tab: the icon at the top opens the Control Panel on its page.
- [ ] The two Line Manager switches of Line Name Studio change the names in an open Line Manager at once.
- [ ] Without K247 Control Panel, all four mods work as before, with their own icons.

## Revision 3: Warehouse Transfer

- [ ] With Warehouse Transfer 2.0: its page has Transfer cost, and a change shows in its own Settings.
- [ ] With Warehouse Transfer 1.2: its page says "Update this mod".
