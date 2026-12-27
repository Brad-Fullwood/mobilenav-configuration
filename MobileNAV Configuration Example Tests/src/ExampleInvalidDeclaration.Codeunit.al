namespace BradFullwood.MobileNAV.Example.Tests;

using BradFullwood.MobileNAV.Configuration;

/// <summary>
/// The catalog resolves the registered provider by enum. Change only the temporary copy
/// returned by the builder, while this fixture is bound, without registering a broken provider.
/// </summary>
codeunit 50165 "Example Invalid Declaration"
{
    Access = Internal;
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"BJF MN Config Line", OnBeforeInsertEvent, '', false, false)]
    local procedure "BJF MN Config Line_OnBeforeInsertEvent"(var Rec: Record "BJF MN Config Line")
    begin
        if not Rec.IsTemporary() then
            exit;
        if (Rec."Page ID" = Page::"MobileNAV Item") and (Rec.Operation = Rec.Operation::Field) and
           (Rec."Control Name" = 'Item Category Code') then
            Rec.Validate("Page ID", 1999999999);
    end;

    // Temporary tables do not allocate AutoIncrement keys. A blank company can add a second finding.
    [EventSubscriber(ObjectType::Table, Database::"BJF Diagnostic Finding", OnBeforeInsertEvent, '', false, false)]
    local procedure "BJF Diagnostic Finding_OnBeforeInsertEvent"(var Rec: Record "BJF Diagnostic Finding")
    begin
        if not Rec.IsTemporary() then
            exit;
        this.NextEntryNo += 1;
        Rec.Validate("Entry No.", this.NextEntryNo);
    end;

    var
        NextEntryNo: Integer;
}
