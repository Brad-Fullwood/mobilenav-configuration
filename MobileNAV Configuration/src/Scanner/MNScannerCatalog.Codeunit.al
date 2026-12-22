namespace BradFullwood.MobileNAV.Configuration;

/// <summary>
/// Reads the scanner list the app ships, Resources/Scanners/Scanners.json. The devices are those of MULTISOFT's device
/// compatibility page, and each setup holds the values and the steps of the MULTISOFT guide for that make. To add a
/// device, add it to the file. MobileNAV has no table or function with these values: its own settings screen on the
/// device asks the user to type them.
/// </summary>
codeunit 77836 "BJF MN Scanner Catalog"
{
    Access = Internal;

    /// <summary>Fills a table with one row per scanner.</summary>
    /// <param name="TempScanner">Receives the scanners. Cleared first.</param>
    procedure LoadScanners(var TempScanner: Record "BJF MN Scanner" temporary)
    var
        SetupToken: JsonToken;
        ModelToken: JsonToken;
        SetupObject: JsonObject;
    begin
        TempScanner.Reset();
        TempScanner.DeleteAll(false);
        foreach SetupToken in this.Setups() do begin
            SetupObject := SetupToken.AsObject();
            foreach ModelToken in SetupObject.GetArray(this.ModelsTok) do begin
                TempScanner.Init();
                TempScanner.Validate(Manufacturer, CopyStr(SetupObject.GetText(this.ManufacturerTok), 1, MaxStrLen(TempScanner.Manufacturer)));
                TempScanner.Validate(Name, StrSubstNo(this.NameTok, TempScanner.Manufacturer, ModelToken.AsValue().AsText()));
                TempScanner.Validate("Setup Id", CopyStr(SetupObject.GetText(this.IdTok), 1, MaxStrLen(TempScanner."Setup Id")));
                TempScanner.Validate("Scanner Mode", Enum::"BJF MN Scanner Mode".FromInteger(SetupObject.GetInteger(this.ModeTok)));
                TempScanner.Validate("Guide Date", CopyStr(SetupObject.GetText(this.GuideDateTok), 1, MaxStrLen(TempScanner."Guide Date")));
                TempScanner.Validate("Guide URL", CopyStr(SetupObject.GetText(this.GuideTok), 1, MaxStrLen(TempScanner."Guide URL")));
                TempScanner.Insert(false);
            end;
        end;
        if TempScanner.FindFirst() then; // Put the caller on the first row. An empty table has none.
    end;

    /// <summary>Fills a table with the value sets of a setup, in the order the guide says to try them.</summary>
    /// <param name="SetupId">The setup of the scanner.</param>
    /// <param name="TempValues">Receives the value sets. Cleared first.</param>
    procedure LoadValues(SetupId: Code[30]; var TempValues: Record "BJF MN Scanner Values" temporary)
    var
        SetupObject: JsonObject;
        ValuesObject: JsonObject;
        ValuesToken: JsonToken;
        LineNo: Integer;
    begin
        TempValues.Reset();
        TempValues.DeleteAll(false);
        if not this.FindSetup(SetupId, SetupObject) then
            exit;
        foreach ValuesToken in SetupObject.GetArray(this.ValuesTok) do begin
            ValuesObject := ValuesToken.AsObject();
            LineNo += 1;
            TempValues.Init();
            TempValues.Validate("Line No.", LineNo);
            TempValues.Validate("Intent Action", CopyStr(ValuesObject.GetText(this.ActionTok), 1, MaxStrLen(TempValues."Intent Action")));
            TempValues.Validate("Intent Category", CopyStr(ValuesObject.GetText(this.CategoryTok), 1, MaxStrLen(TempValues."Intent Category")));
            TempValues.Validate("Data Id", CopyStr(ValuesObject.GetText(this.DataIdTok), 1, MaxStrLen(TempValues."Data Id")));
            TempValues.Insert(false);
        end;
        if TempValues.FindFirst() then; // Put the caller on the first row. An empty table has none.
    end;

    /// <summary>
    /// Returns the steps that set up the scanner itself. A step is a text. A setting is an array of a name and a value,
    /// and the value can hold {action}, {category} or {dataId}.
    /// </summary>
    /// <param name="SetupId">The setup of the scanner.</param>
    /// <returns>The steps and settings, in order. Empty when the scanner needs none.</returns>
    procedure GetSteps(SetupId: Code[30]): JsonArray
    var
        NoSteps: JsonArray;
        SetupObject: JsonObject;
    begin
        if not this.FindSetup(SetupId, SetupObject) then
            exit(NoSteps);
        exit(SetupObject.GetArray(this.StepsTok));
    end;

    /// <summary>Returns where the user finds the values, for a scanner whose guide gives none.</summary>
    /// <param name="SetupId">The setup of the scanner.</param>
    /// <returns>The instruction, or '' when the guide gives the values.</returns>
    procedure GetReadFromDeviceText(SetupId: Code[30]): Text
    var
        SetupObject: JsonObject;
    begin
        if this.FindSetup(SetupId, SetupObject) then
            if SetupObject.Contains(this.ReadFromDeviceTok) then
                exit(SetupObject.GetText(this.ReadFromDeviceTok));
        exit('');
    end;

    local procedure FindSetup(SetupId: Code[30]; var SetupObject: JsonObject): Boolean
    var
        SetupToken: JsonToken;
    begin
        foreach SetupToken in this.Setups() do begin
            SetupObject := SetupToken.AsObject();
            if SetupObject.GetText(this.IdTok) = SetupId then
                exit(true);
        end;
        exit(false);
    end;

    local procedure Setups(): JsonArray
    begin
        if not this.Loaded then begin
            this.Catalog := NavApp.GetResourceAsJson(this.CatalogPathTok, TextEncoding::UTF8);
            this.Loaded := true;
        end;
        exit(this.Catalog.GetArray(this.SetupsTok));
    end;

    var
        Catalog: JsonObject;
        Loaded: Boolean;
        CatalogPathTok: Label 'Scanners/Scanners.json', Locked = true;
        SetupsTok: Label 'setups', Locked = true;
        IdTok: Label 'id', Locked = true;
        ManufacturerTok: Label 'manufacturer', Locked = true;
        ModelsTok: Label 'models', Locked = true;
        ModeTok: Label 'mode', Locked = true;
        ValuesTok: Label 'values', Locked = true;
        ActionTok: Label 'action', Locked = true;
        CategoryTok: Label 'category', Locked = true;
        DataIdTok: Label 'dataId', Locked = true;
        GuideTok: Label 'guide', Locked = true;
        GuideDateTok: Label 'guideDate', Locked = true;
        StepsTok: Label 'steps', Locked = true;
        ReadFromDeviceTok: Label 'readFromDevice', Locked = true;
        NameTok: Label '%1 %2', Locked = true;
}
