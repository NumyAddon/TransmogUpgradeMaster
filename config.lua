--- @class TUM_NS: NumyConfigNS
local ns = select(2, ...);

--- @class TUM_Config
local TUM_Config = {}
ns.TUM_Config = TUM_Config;

local Config = ns.Config;

--- @enum TUM_Config_ModifierKeyOptions
TUM_Config.modifierKeyOptions = {
    always = "always",
    shift = "shift",
    ctrl = "ctrl",
    alt = "alt",
    never = "never",
};

--- @enum TUM_Config_AutoConfirmCatalystOptions
TUM_Config.autoConfirmCatalystOptions = {
    never = "never",
    previousSeason = "previousSeason",
    always = "always",
};

TUM_Config.settingKeys = {
    hideWhenCollected = "hideWhenCollected",
    showCollectedModifierKey = "showCollectedModifierKey",
    showCollectedFromOtherItemModifierKey = "showCollectedFromOtherItemModifierKey",
    showUncollectedModifierKey = "showUncollectedModifierKey",
    showWarbandCatalystInfoModifierKey = "showWarbandCatalystInfoModifierKey",
    warbandCatalystClassList = "warbandCatalystClassList",
    autoConfirmCatalyst = "autoConfirmCatalyst",
    baganatorIconSize = "baganatorIconSize",
    debug = "debug",
};

--- @return TUM_DB
function TUM_Config:Init()
    --- @type TransmogUpgradeMaster
    local TUM = ns.core;

    --- @class TUM_DB
    local defaults = {
        --- @type boolean
        hideWhenCollected = false,
        --- @type boolean
        debug = false,
        --- @type TUM_Config_ModifierKeyOptions
        showCollectedModifierKey = self.modifierKeyOptions.always,
        --- @type TUM_Config_ModifierKeyOptions
        showCollectedFromOtherItemModifierKey = self.modifierKeyOptions.always,
        --- @type TUM_Config_ModifierKeyOptions
        showUncollectedModifierKey = self.modifierKeyOptions.always,
        --- @type TUM_Config_ModifierKeyOptions
        showWarbandCatalystInfoModifierKey = self.modifierKeyOptions.shift,
        --- @type table<number, boolean> # [classID] = true/false
        warbandCatalystClassList = {},
        --- @type TUM_Config_AutoConfirmCatalystOptions
        autoConfirmCatalyst = self.autoConfirmCatalystOptions.previousSeason,
        --- @type number
        baganatorIconSize = 15,
        --- @type boolean
        UI_treatOtherItemAsCollected = false,
        --- @type boolean
        UI_todoListShown = true,
        --- @type table<TUM_Tier, boolean> # [tier] = true when that group is collapsed in the todo list; keyed by target tier (= upgrade track tier + 1)
        UI_todoListCollapsedTracks = {},
    };
    TransmogUpgradeMasterDB = TransmogUpgradeMasterDB or {};
    --- @type TUM_DB
    self.db = TransmogUpgradeMasterDB;
    for k, v in pairs(defaults) do
        if self.db[k] == nil then
            if k == "showCollectedFromOtherItemModifierKey" then
                self.db[k] = (self.db.showUncollectedModifierKey or v);
            else
                self.db[k] = v;
            end
        end
    end
    for classID = 1, GetNumClasses() do
        defaults.warbandCatalystClassList[classID] = true;
        if self.db.warbandCatalystClassList[classID] == nil then
            self.db.warbandCatalystClassList[classID] = true;
        end
    end

    Config:Init("Transmog Upgrade Master", "TransmogUpgradeMaster", self.db, defaults);

    do
        local showModifierOptions = {
            { text = "Always", value = self.modifierKeyOptions.always, tooltip = "Always show." },
            { text = "Shift", value = self.modifierKeyOptions.shift, tooltip = "Only while holding Shift.", label = "While holding SHIFT" },
            { text = "Ctrl", value = self.modifierKeyOptions.ctrl, tooltip = "Only while holding Ctrl.", label = "While holding CTRL" },
            { text = "Alt", value = self.modifierKeyOptions.alt, tooltip = "Only while holding Alt.", label = "While holding ALT" },
            { text = "Never", value = self.modifierKeyOptions.never, tooltip = "Never show." },
        };

        Config:MakeHeader(
            "Display Transmog Collection Status in Tooltip",
            "Show whether you have collected an Upgraded or Catalysed appearance in the tooltip."
        );
        Config:MakeDropdown(
            "Collected",
            self.settingKeys.showCollectedModifierKey,
            "When to display the Upgrade and Catalyst information for collected appearances.",
            showModifierOptions
        );
        Config:MakeDropdown(
            "Collected From Other Item",
            self.settingKeys.showCollectedFromOtherItemModifierKey,
            "When to display the Upgrade and Catalyst information for collected appearances that are learned from other items.",
            showModifierOptions
        );
        Config:MakeDropdown(
            "Uncollected",
            self.settingKeys.showUncollectedModifierKey,
            "When to display the Upgrade and Catalyst information for uncollected appearances.",
            showModifierOptions
        );

        Config:MakeHeader(
            "Warband Catalyst Info",
            "For warbound or BoE items, you can show the classes for which you can get an appearance by catalysing (and upgrading) the item."
        );
        local showWarbandInfo = Config:MakeDropdown(
            "Show Warband Catalyst Info",
            self.settingKeys.showWarbandCatalystInfoModifierKey,
            "When to display the Warband Catalyst information in the tooltip.",
            showModifierOptions
        );
        do
            local SELECT_ALL = "all";

            local function areAllSelected()
                for classID = 1, GetNumClasses() do
                    if not self.db.warbandCatalystClassList[classID] then return false; end
                end

                return true;
            end

            local function setAllSelected(selected)
                for classID = 1, GetNumClasses() do
                    self.db.warbandCatalystClassList[classID] = selected;
                end
            end

            local classDropdown = Config:MakeMultiSelectDropdown(
                "Displayed Classes",
                "The tooltip will show the Catalyst information for the selected classes, for warbound or BoE items.",
                function()
                    --- @type NumyConfig_MultiSelectOption[]
                    local options = { { text = "<Select All>", value = SELECT_ALL } };
                    for classID = 1, GetNumClasses() do
                        local className, classFile = GetClassInfo(classID);
                        table.insert(options, { text = RAID_CLASS_COLORS[classFile]:WrapTextInColorCode(className), value = classID });
                    end

                    return options;
                end,
                function(value)
                    if value == SELECT_ALL then return areAllSelected(); end

                    return self.db.warbandCatalystClassList[value];
                end,
                function(value, selected)
                    if value == SELECT_ALL then
                        setAllSelected(selected);
                    else
                        self.db.warbandCatalystClassList[value] = selected;
                    end
                end,
                function()
                    if areAllSelected() then return ALL_CLASSES; end

                    local selected = 0;
                    for classID = 1, GetNumClasses() do
                        if self.db.warbandCatalystClassList[classID] then
                            selected = selected + 1;
                        end
                    end
                    if selected == 0 then return GRAY_FONT_COLOR:WrapTextInColorCode(NONE); end

                    return ("%d selected"):format(selected);
                end,
                function() setAllSelected(true); end
            );
            local function isVisible()
                return self.db.showWarbandCatalystInfoModifierKey ~= self.modifierKeyOptions.never;
            end
            classDropdown:SetParentInitializer(showWarbandInfo, isVisible);
            classDropdown:AddShownPredicate(isVisible);
        end

        Config:MakeHeader("Other Settings");
        local sliderOptions = Settings.CreateSliderOptions(5, 30, 0.5);
        sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(val) return ("%.1f"):format(val); end);
        local initializer, setting = Config:MakeSlider(
            "Baganator Icon Size",
            self.settingKeys.baganatorIconSize,
            "Adjust the size of the icon shown in Baganator. Use Baganator's settings to adjust the position of the icon.",
            sliderOptions
        );
        initializer:AddModifyPredicate(function() return C_AddOns.IsAddOnLoaded("Baganator") and Baganator and Baganator.API and true or false; end);
        setting:SetValueChangedCallback(function()
            if Baganator and Baganator.API then
                Baganator.API.RequestItemButtonsRefresh()
            end
        end);
        Config:MakeDropdown(
            "Auto Confirm Catalyst",
            self.settingKeys.autoConfirmCatalyst,
            "Automatically confirm the popup window when you try to Catalyse an item.",
            {
                { text = "Never", value = self.autoConfirmCatalystOptions.never, tooltip = "Never auto-confirm." },
                { text = "Previous Season", value = self.autoConfirmCatalystOptions.previousSeason, tooltip = "Auto-confirm for items from previous seasons that are free." },
                { text = "Always", value = self.autoConfirmCatalystOptions.always, tooltip = "Always auto-confirm, even if there are limited charges." },
            }
        );
        Config:MakeCheckbox("Debug Tooltip Info", self.settingKeys.debug, "If Checked, debug info will be shown in the tooltip.");

        Config:MakeButton(
            "Reset Transmog Cache",
            function() TransmogUpgradeMasterCacheDB = {}; TUM:InitItemSourceMap(); end,
            "Reset the Transmog cache. This will cause the addon to re-cache all items, which may take a minute or so. This can fix rare situations when transmog changes are hotfixed in by blizzard."
        );

        Config:MakeButton(
            "Open Collections UI",
            function() TUM.UI:ToggleUI(); end,
            string.format(
                "Open the Collections UI, you can also type %s in chat, or click on the Addon Compartment button to open this UI.",
                GREEN_FONT_COLOR:WrapTextInColorCode("/tum")
            )
        );
    end

    return self.db;
end

function TUM_Config:OpenSettings()
    Config:OpenSettings();
end
