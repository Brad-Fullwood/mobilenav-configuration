namespace BradFullwood.MobileNAV.Example.Tests;

using BradFullwood.MobileNAV.Configuration;

/// <summary>
/// Fails when the example provider names a page, control or button function that does not
/// exist. The check reads only Business Central metadata, so it needs no MobileNAV data.
/// </summary>
codeunit 50150 "Example Provider Test"
{
    Subtype = Test;
    Access = Internal;

    /// <summary>Every declaration of the example provider resolves against the metadata.</summary>
    [Test]
    procedure ExampleProviderIsValid()
    var
        ProviderAssert: Codeunit "BJF MN Provider Assert";
    begin
        ProviderAssert.AssertProviderIsValid(Enum::"BJF MN Config Provider"::Example);
    end;

    [Test]
    procedure LaterAndExistingProfilesResolve()
    var
        TempMasterData: Record "MobileNAV Master Data" temporary;
        Configuration: Codeunit "BJF MN Config Builder";
    begin
        this.AddMasterRow(TempMasterData, true, '0007');
        Configuration.Page(Page::"MobileNAV Item")
            .OnlineInProfile('0008')
            .Field(this.ControlTok).ExceptInProfile('0007')
            .Field('Inventory').NotInProfiles()
            .Profile('0008', '');
        this.CheckProfiles(Configuration, TempMasterData);
    end;

    [Test]
    procedure MissingFieldProfileKeepsZeros()
    var
        TempMasterData: Record "MobileNAV Master Data" temporary;
        Configuration: Codeunit "BJF MN Config Builder";
    begin
        this.AddMasterRow(TempMasterData, false, '0007');
        Configuration.Profile('7', '').Page(Page::"MobileNAV Item")
            .Field(this.ControlTok).OnlyInProfile('0007');
        asserterror this.CheckProfiles(Configuration, TempMasterData);
        this.AssertMissingProfile();
        if not GetLastErrorText().Contains(this.ControlTok) then
            Error(this.WrongErrorErr, GetLastErrorText());
    end;

    [Test]
    procedure MissingPageProfileStopsPlan()
    var
        TempMasterData: Record "MobileNAV Master Data" temporary;
        Configuration: Codeunit "BJF MN Config Builder";
    begin
        Configuration.Page(Page::"MobileNAV Item").ExcludeFromProfile('0007');
        asserterror this.CheckProfiles(Configuration, TempMasterData);
        this.AssertMissingProfile();
    end;

    [Test]
    procedure LongProfileCannotAliasMasterKey()
    var
        TempMasterData: Record "MobileNAV Master Data" temporary;
        Configuration: Codeunit "BJF MN Config Builder";
    begin
        this.AddMasterRow(TempMasterData, true, 'ABCDEFGHIJKLMNOPQRST');
        if this.MasterDataManagement.FindProfile(this.LongProfileTok, TempMasterData) then
            Error(this.AliasErr);
        Configuration.Profile(this.LongProfileTok, '');
        asserterror this.CheckProfiles(Configuration, TempMasterData);
        if not GetLastErrorText().Contains(this.LongProfileTok) then
            Error(this.WrongErrorErr, GetLastErrorText());
    end;

    // Seed only the temporary key. MobileNAV validation belongs to the live setup workflow.
    local procedure AddMasterRow(var TempMasterData: Record "MobileNAV Master Data" temporary; IsProfile: Boolean; MasterCode: Code[20])
    begin
#pragma warning disable PC0037
        if IsProfile then
            TempMasterData.Type := TempMasterData.Type::Profile
        else
            TempMasterData.Type := TempMasterData.Type::Category;
        TempMasterData.Code := MasterCode;
#pragma warning restore PC0037
        TempMasterData.Insert(false);
    end;

    local procedure CheckProfiles(var Configuration: Codeunit "BJF MN Config Builder"; var TempMasterData: Record "MobileNAV Master Data" temporary)
    var
        TempLine: Record "BJF MN Config Line" temporary;
        TempProperty: Record "BJF MN Config Property" temporary;
    begin
        Configuration.GetDefinition(TempLine, TempProperty);
        this.MasterDataManagement.ValidateProfileReferences(TempLine, TempMasterData);
    end;

    local procedure AssertMissingProfile()
    begin
        if not (GetLastErrorText().Contains('0007') and GetLastErrorText().Contains(Format(Page::"MobileNAV Item")) and
                GetLastErrorText().Contains(CompanyName())) then
            Error(this.WrongErrorErr, GetLastErrorText());
    end;

    var
        MasterDataManagement: Codeunit "BJF MN Master Data Mgt.";
        ControlTok: Label 'Item Category Code', Locked = true;
        LongProfileTok: Label 'ABCDEFGHIJKLMNOPQRSTU', Locked = true;
        AliasErr: Label 'An overlong profile matched a different master code.';
        WrongErrorErr: Label 'Unexpected profile validation error: %1', Comment = '%1 = actual error';
}
