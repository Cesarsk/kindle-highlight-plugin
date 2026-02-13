Project spec: In-app sorter/editor for the selection/highlight popup menu 
in KOReader 1) Goal Build a third-party KOReader plugin that lets a user 
reorder, hide/show, and reset the selection/highlight popup menu (the 
buttons shown after selecting text or when opening the menu while editing 
an existing highlight) directly from the KOReader UI. Key requirement: it 
should automatically include menu actions added by other plugins (when 
they register buttons via the highlight-dialog registry), and not 
silently break them. 2) What KOReader does today (relevant internals) 2.1 
The menu is built from a registry and ordered deterministically In 
ReaderHighlight:onShowHighlightMenu(index), KOReader iterates 
self._highlight_buttons via ffiUtil.orderedPairs(...) to build the 
ButtonDialog contents. This makes ordering a function of the keys (e.g., 
"01_select", "02_highlight", ). 2.2 Other code (and other plugins) can 
add actions KOReader exposes:
		ReaderHighlight:addToHighlightDialog(idx, fn_button) to 
add an action into the popup menu registry A concrete example in the wild 
shows this is used to add new actions to the highlight menu. 2.3 
Visibility can be conditional Each button descriptor may define 
show_in_highlight_dialog_func; KOReader checks it at render time to 
decide whether to show the button. 2.4 Different contexts, same 
underlying menu builder
		Selecting text normally triggers onShowHighlightMenu() 
depending on default highlight action settings and whether its a 
single-word selection.
		Tapping an existing highlight opens an edit dialog, whose 
button calls onShowHighlightMenu(index) (same menu builder, with an 
index). 3) Feasibility & constraints 3.1 Feasibility: high This is a 
classic UI customization via monkey patching project. KOReader explicitly 
supports patching behavior at runtime via a patch system 
(userpatch.applyPatches(priority)), with documented execution priority 
slots. 3.2 Hard limits (what you cannot guarantee) You cant guarantee 
compatible with all plugins in the absolute sense, because:
		Another plugin/patch might replace (not wrap) the same 
function; load order decides who wins.
		A plugin might add UI elsewhere without registering a 
highlight action; your plugin cant discover it. So your plugin should aim 
for best-effort compatibility:
		Dont rename core keys.
		Dont delete other plugins entries from 
_highlight_buttons.
		Prefer wrap over replace where possible, but for ordering 
youll likely override the function that performs iteration. 4) Product 
requirements 4.1 User-visible features
	1. Manage Highlight Menu
		Show a list of actions (menu entries) known to KOReader.
		Allow:
		Move up / move down (or position number editing)
		Hide/show toggle
		Reset to default
	2. Auto-discover actions
		Include actions added by other plugins, as soon as they 
exist in the runtime registry.
	3. Safety
		Reset to default always available.
		Optionally: Never hide essential actions (e.g., keep 
Highlight/Select reachable)  or at least show a warning if the user 
tries.
	4. Performance
		Must be lightweight on old hardware: no indexing, no 
background scanning. (This project can stay cheap: it only processes 
~dozens of menu items per invocation.) 4.2 Scope boundaries (non-goals 
for v1)
		Dont attempt to reorder unrelated menus (top menu, 
dictionary view menu, etc.).
		Dont attempt drag-and-drop (too complex on e-ink + not 
necessary); use up/down buttons. 5) Compatibility strategy (core design 
choice) 5.1 Core principle: do not rename keys Many highlight-menu 
patches reorder buttons by renumbering keys (e.g., "03_copy"  
"01_copy"). Thats risky: another component might refer to a specific key 
string. Instead: Keep _highlight_buttons untouched and change only the 
iteration order at display time. 5.2 Implementation approach: override 
the menu builder loop KOReader currently does: for idx, fn_button in 
ffiUtil.orderedPairs(self._highlight_buttons) do
  ... end You will replace this with:
	1. iterate the users configured order list first
	2. then iterate any remaining keys in KOReaders default 
deterministic order (orderedPairs) so nothing disappears This preserves:
		other plugins keys
		unknown actions (they appear at the end until the user 
explicitly orders them) 6) Technical architecture 6.1 Repository / 
package layout Your plugin must be a directory matching .+%.koplugin and 
loadable via the plugin loader. Suggested structure: 
menu_sorter.koplugin/
  _meta.lua main.lua settings.lua patch_readerhighlight.lua 
  ui_manage_menu.lua README.md
Plugin basics (meta + main) are typically modeled after hello-world style 
examples. 6.2 Settings storage Store a single config object in KOReader 
settings using the built-in settings system (e.g., 
LuaSettings/LuaDefaults). The LuaDefaults API provides open/read/save 
style operations for settings files. Config model (example): {
  version = 1, order = { "06_dictionary", "03_copy", "02_highlight", ... 
  }, -- desired order hidden = { ["05_wikipedia"] = true, 
  ["09_view_html"] = false, ... }, known = { ["06_dictionary"] = { 
  last_label = "Dictionary" }, ... }, -- optional
} Notes:
		order contains keys, not labels.
		hidden is a set/map.
		known is optional but helps show friendly names in the UI 
even when youre not currently selecting text. 6.3 Runtime discovery 
Discovery happens naturally at runtime because your patched 
onShowHighlightMenu has access to self._highlight_buttons (the live 
registry). Rules:
		When showing the menu, record all current keys into 
config.known.
		If a key doesnt exist anymore (KOReader update / plugin 
removed), ignore it (dont crash) and optionally flag as missing in UI. 
6.4 UI entry point Expose your Manage Highlight Menu screen via the 
reader main menu:
		You can register to main menu similarly to how 
ReaderHighlight registers itself post-init (pattern exists in 
readerhighlight init). (Your plugin will implement its own addToMainMenu 
hook or equivalent pattern common to KOReader plugins.) 7) Core patch: 
algorithm & pseudocode 7.1 Where to patch Patch 
ReaderHighlight:onShowHighlightMenu(index) because thats where ordering 
is currently decided. 7.2 Menu build algorithm (exact requirements) 
Given:
		buttons_registry = self._highlight_buttons (map: key fn)
		order = config.order (list of keys)
		hidden = config.hidden (map keytrue)
		Must respect show_in_highlight_dialog_func when present 
(same as core). Build:
	1. seen = {}
	2. For each key in order:
		if registry contains key and not hidden[key]:
		call fn_button(self, index)  button
		if button.show_in_highlight_dialog_func exists and 
returns false skip
		else add to dialog and seen[key]=true
	3. For each (key, fn_button) in ffiUtil.orderedPairs(registry):
		if not seen[key] and not hidden[key], process like above
	4. Keep KOReaders columns = 2 (v1), and the same anchor/tap-close 
semantics as core. 7.3 Minimal patch skeleton (agent-facing) -- 
patch_readerhighlight.lua (conceptual) local ffiUtil = 
require("ffi/util") local ButtonDialog = 
require("ui/widget/buttondialog") local ReaderHighlight = 
require("apps/reader/modules/readerhighlight") -- path may vary in 
require style local config = require("settings").load() local orig = 
ReaderHighlight.onShowHighlightMenu ReaderHighlight.onShowHighlightMenu = 
function(self, index)
  if not self.selected_text then return end local columns = 2 local grid 
  = {{}} local seen = {} local function push(btn)
    if #grid[#grid] >= columns then table.insert(grid, {}) end 
    table.insert(grid[#grid], btn)
  end local function try_add(key)
    local fn = self._highlight_buttons[key] if not fn or (config.hidden 
    and config.hidden[key]) then return end local btn = fn(self, index) 
    if btn.show_in_highlight_dialog_func and not 
    btn.show_in_highlight_dialog_func() then return end -- optional: 
    store friendly label for UI config.known = config.known or {} 
    config.known[key] = config.known[key] or {} 
    config.known[key].last_label = btn.text or 
    config.known[key].last_label push(btn) seen[key] = true
  end -- preferred order for _, key in ipairs(config.order or {}) do
    try_add(key)
  end -- append everything else deterministically for key, _ in 
  ffiUtil.orderedPairs(self._highlight_buttons) do
    if not seen[key] then try_add(key) end
  end -- build dialog in the same style as core self.highlight_dialog = 
  ButtonDialog:new{
    buttons = grid, anchor = function() return 
    self:_getDialogAnchor(self.highlight_dialog, index) end, 
    tap_close_callback = function() if self.hold_pos then self:clear() 
    end end,
  } require("ui/uimanager"):show(self.highlight_dialog) end 
Implementation notes:
		The require("apps/reader/modules/readerhighlight") line 
may need adjustment; the agent should follow KOReaders internal module 
naming conventions used by other plugins in-tree (start from HelloWorld / 
existing plugins as references).
		Keep patch minimal: avoid copying unrelated code from 
ReaderHighlight. 8) UI: Manage menu actions screen 8.1 Data source for UI 
list Use config.known as the primary list:
		It grows when actions are encountered in real usage.
		Provide a Discover now button that asks the user to 
select text once (or just instruct them to use the menu once), but dont 
block. 8.2 Display row format Each row:
		Label: known[key].last_label (fallback to key)
		Key: show small/secondary
		Toggle: visible/hidden
		Buttons: Up / Down (or numeric position edit)
		Optional: Pin to top, Move to bottom 8.3 Reset behavior 
Reset should:
		clear config.order and config.hidden (or set to defaults)
		optionally clear config.known (or keep it) 9) Testing 
plan 9.1 Fast dev loop: desktop emulator Use KOReaders build tooling:
		Build emulator: ./kodev build
		Run emulator: ./kodev run 9.2 Logging / debugging 
Instrument with logger.dbg(...); logs go to crash.log on most targets. 
9.3 Unit tests (optional but recommended) KOReader runs tests with busted 
via meson; you can run:
		./kodev test / ./kodev test front 9.4 Manual scenario 
matrix (must-pass)
	1. Normal selection
		Select multiple words menu shows in configured order
		Toggle hide/show menu updates immediately next open
	2. Single-word selection
		Ensure conditional buttons still appear when appropriate 
(e.g., Hyphenate only when condition holds)
	3. Existing highlight edit
		Tap existing highlight open edit dialog press menu 
ordering applies
	4. Third-party plugin action
		Install a plugin/patch that adds an action via 
addToHighlightDialog
		Confirm:
		it appears even if not explicitly ordered (appended to 
end)
		it becomes reorderable once discovered
	5. Misconfiguration safety
		Hide most actions ensure Reset restores functionality 9.5 
Old hardware smoke test On an older Kindle/Kobo:
		Open/close menu repeatedly; ensure no noticeable lag
		Ensure no memory growth / crash when opening menu many 
times 10) Risk register & mitigations
	1. Upstream changes to ReaderHighlight
		Risk: onShowHighlightMenu signature/behavior changes
		Mitigation: keep patch small; add compat mode guard; 
detect missing fields and fall back to calling original
	2. Patch conflicts
		Risk: another patch overwrites the same function last
		Mitigation:
		try to wrap and preserve the previous version (if 
present)
		clearly document incompatibilities
		provide a disable plugin quick escape (normal plugin 
manager)
	3. Dynamic labels
		Some buttons have labels that change with context (e.g., 
Select vs Extend)
		Mitigation: store last seen label, but allow UI to show 
key if label is stale
	4. User hides critical actions
		Mitigation: add warning + always show Reset to default 
inside your plugin UI 11) Milestones (agent execution plan) M0 Scaffold
		Copy/clone hello-world style plugin structure
		Make plugin appear in KOReader and open a dummy settings 
screen M1 Patch works (no UI)
		Implement patched onShowHighlightMenu
		Hardcode a test order list in config
		Verify ordering on emulator + device M2 Persistence
		Implement config load/save via KOReader settings system
		Ensure changes survive restart M3 In-app editor UI
		Implement list, up/down, hide/show, reset
		Validate it updates runtime behavior immediately M4 
Compatibility hardening
		Unknown keys appended deterministically
		Discovery list updates when new actions appear
		Guardrails + reset safety M5 Packaging & docs
		README with install steps (copy folder to 
koreader/plugins/)
		Troubleshooting section (check crash.log, common 
conflicts) 12) References (for the agent)
		ReaderHighlight highlight-menu registry, 
addToHighlightDialog, onShowHighlightMenu, conditional visibility, and 
current default ordering approach:
		Example of a plugin adding a highlight action via 
addToHighlightDialog:
		Patch system (userpatch.applyPatches(priority)) and 
documented patch execution priorities:
		Plugin basics / hello-world starting points:
		Plugin loader behavior (*.koplugin directories):
		Emulator build/run: ./kodev build / ./kodev run:
		Debugging with logger.dbg and crash.log:
		Unit tests via ./kodev test:
		Community confirmation that highlight menu ordering is 
driven by numeric key prefixes (useful context, but treat as secondary): 
MobileRead 13) Open questions (agent should decide early)
	1. Should ordering be global or per-document type (EPUB vs PDF) 
or per-book?
	2. Should the plugin expose columns = 1/2/3 as a setting 
(KOReader currently uses 2 in the menu builder)?
	3. Should unknown actions default to visible at end (recommended) 
or hidden until explicitly enabled (riskier)?
If you want a tighter agent-ready set of acceptance criteria (checkbox list) and a concrete _meta.lua + main.lua skeleton that matches KOReader plugin conventions, tell me whether youre targeting Kindle only or also Kobo/Android, and whether you prefer the settings screen under Tools or under Reader settings  Highlights.
