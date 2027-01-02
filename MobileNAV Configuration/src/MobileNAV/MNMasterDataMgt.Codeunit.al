namespace BradFullwood.MobileNAV.Configuration;

/// <summary>Writes MobileNAV master data a definition declares: categories with their translations, and profiles.</summary>
codeunit 77767 "BJF MN Master Data Mgt."
{
    Access = Internal;
    Permissions = tabledata "MobileNAV Category Transl." = rim,
        tabledata "MobileNAV Master Data" = rim;

    /// <summary>Creates the category or updates its description. Order is MobileNAV's own append-to-end default.</summary>
    /// <param name="CategoryCode">The menu category code.</param>
    /// <param name="Description">The category description.</param>
    procedure EnsureCategory(CategoryCode: Code[20]; Description: Text[250])
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        if this.FindCategory(CategoryCode, MasterData) then begin
            if (Description = '') or (MasterData.Description = Description) then
                exit;
            MasterData.Validate(Description, CopyStr(Description, 1, MaxStrLen(MasterData.Description)));
            MasterData.Modify(false);
            exit;
        end;
        MasterData.Init();
        MasterData.Validate(Type, MasterData.Type::Category);
        MasterData.Validate(Code, CategoryCode);
        MasterData.Validate(Description, CopyStr(Description, 1, MaxStrLen(MasterData.Description)));
        MasterData.Insert(true);
    end;

    procedure FindCategory(CategoryCode: Code[20]; var MasterData: Record "MobileNAV Master Data"): Boolean
    begin
        exit(MasterData.Get(MasterData.Type::Category, CategoryCode, 0, '', MasterData.Area::Normal));
    end;

    procedure EnsureCategoryTranslation(CategoryCode: Code[20]; LanguageCode: Code[10]; Description: Text[250])
    var
        CategoryTranslation: Record "MobileNAV Category Transl.";
    begin
        if CategoryTranslation.Get(CategoryCode, LanguageCode) then begin
            if CategoryTranslation.Description = Description then
                exit;
            CategoryTranslation.Validate(Description, CopyStr(Description, 1, MaxStrLen(CategoryTranslation.Description)));
            CategoryTranslation.Modify(false);
            exit;
        end;
        CategoryTranslation.Init();
        CategoryTranslation.Validate(Category, CategoryCode);
        CategoryTranslation.Validate("Language Code", LanguageCode);
        CategoryTranslation.Validate(Description, CopyStr(Description, 1, MaxStrLen(CategoryTranslation.Description)));
        CategoryTranslation.Insert(false);
    end;

    // MobileNAV's Profile table relation cannot see pending declarations, and field overrides use Insert(false).
    procedure ValidateProfileReferences(var TempLine: Record "BJF MN Config Line" temporary; var MasterData: Record "MobileNAV Master Data")
    var
        Resolved: Dictionary of [Code[30], Boolean];
    begin
        TempLine.Reset();
        TempLine.SetRange(Operation, TempLine.Operation::Profile);
        if TempLine.FindSet() then
            repeat
                this.CheckProfileLength(TempLine.Profile);
                Resolved.Set(TempLine.Profile, true);
            until TempLine.Next() = 0;

        TempLine.SetFilter(Operation, '%1|%2', TempLine.Operation::"Profile Page", TempLine.Operation::"Profile Field");
        TempLine.SetFilter(Profile, '<>%1', ''); // Blank expands to all assigned profiles at apply time.
        MasterData.SetLoadFields(Code);
        if TempLine.FindSet() then
            repeat
                if not Resolved.ContainsKey(TempLine.Profile) then begin
                    this.CheckProfileReference(TempLine, MasterData);
                    Resolved.Add(TempLine.Profile, true);
                end;
            until TempLine.Next() = 0;
        TempLine.Reset();
    end;

    // The master lookup alone cannot identify the page or control that needs correcting.
    local procedure CheckProfileReference(TempLine: Record "BJF MN Config Line" temporary; var MasterData: Record "MobileNAV Master Data")
    begin
        this.CheckProfileLength(TempLine.Profile);
        if this.FindProfile(TempLine.Profile, MasterData) then
            exit;
        if TempLine.Operation = TempLine.Operation::"Profile Field" then
            Error(this.FieldProfileErr, TempLine."Control Name", TempLine."Page ID", TempLine.Profile, CompanyName());
        Error(this.PageProfileErr, TempLine."Page ID", TempLine.Profile, CompanyName());
    end;

    // Profile Setup accepts longer names than the master key. Never redirect a declaration to its prefix.
    local procedure CheckProfileLength(ProfileCode: Code[30])
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        if StrLen(ProfileCode) > MaxStrLen(MasterData.Code) then
            Error(this.ProfileLengthErr, ProfileCode, MaxStrLen(MasterData.Code));
    end;

    /// <summary>Creates the profile or updates its description, as MobileNAV's own import does.</summary>
    /// <param name="ProfileCode">The MobileNAV profile code.</param>
    /// <param name="Description">The category description.</param>
    procedure EnsureProfile(ProfileCode: Code[30]; Description: Text[250])
    var
        MasterData: Record "MobileNAV Master Data";
    begin
        this.CheckProfileLength(ProfileCode);
        if this.FindProfile(ProfileCode, MasterData) then begin
            if (Description = '') or (MasterData.Description = Description) then
                exit;
            MasterData.Validate(Description, CopyStr(Description, 1, MaxStrLen(MasterData.Description)));
            MasterData.Modify(false);
            exit;
        end;
        MasterData.Init();
        MasterData.Validate(Type, MasterData.Type::Profile);
        MasterData.Validate(Code, CopyStr(ProfileCode, 1, MaxStrLen(MasterData.Code)));
        MasterData.Validate(Description, CopyStr(Description, 1, MaxStrLen(MasterData.Description)));
        MasterData.Insert(false);
    end;

    procedure FindProfile(ProfileCode: Code[30]; var MasterData: Record "MobileNAV Master Data"): Boolean
    begin
        if StrLen(ProfileCode) > MaxStrLen(MasterData.Code) then
            exit(false);
        exit(MasterData.Get(MasterData.Type::Profile, CopyStr(ProfileCode, 1, MaxStrLen(MasterData.Code)), 0, '', MasterData.Area::Normal));
    end;

    var
        ProfileLengthErr: Label 'MobileNAV profile %1 exceeds the master code limit of %2 characters. Shorten the profile code and its references.', Comment = '%1 = profile code, %2 = maximum length';
        FieldProfileErr: Label 'Control %1 on page %2 refers to missing MobileNAV profile %3 in %4. Declare it with Profile() or correct the control override.', Comment = '%1 = control, %2 = page ID, %3 = profile code, %4 = company';
        PageProfileErr: Label 'Page %1 refers to missing MobileNAV profile %2 in %3. Declare it with Profile() or correct the page override.', Comment = '%1 = page ID, %2 = profile code, %3 = company';
}
