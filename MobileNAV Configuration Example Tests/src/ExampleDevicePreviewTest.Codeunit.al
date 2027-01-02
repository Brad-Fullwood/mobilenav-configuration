namespace BradFullwood.MobileNAV.Example.Tests;

using BradFullwood.MobileNAV.Configuration;

/// <summary>
/// Draws the example provider's device pages through "BJF MN Screen Renderer" and checks the
/// drawing holds the item page's note and reorder button and the stock count's two wizard
/// stages. The renderer reads MobileNAV's live rows when they exist and draws from the
/// definition alone when they do not, so the test needs no MobileNAV data.
/// </summary>
codeunit 50153 "Example Device Preview Test"
{
    Subtype = Test;
    Access = Internal;

    /// <summary>The drawing of the example provider names its controls and its wizard stages.</summary>
    [Test]
    procedure ExampleProviderDrawsControlsAndStages()
    var
        ScreenRenderer: Codeunit "BJF MN Screen Renderer";
        Html: Text;
    begin
        Html := ScreenRenderer.Render(Enum::"BJF MN Config Provider"::Example, this.EnglishTok);

        this.AssertContains(Html, this.NotesControlTok);
        this.AssertContains(Html, this.ReorderButtonTok);
        this.AssertContains(Html, this.ScanStageCaptionTok);
        this.AssertContains(Html, this.CountStageCaptionTok);
    end;

    /// <summary>Literal values on new rows survive even when they look like defaults.</summary>
    [Test]
    procedure InsertPreviewKeepsLiteralValues()
    var
        TempLine: Record "BJF MN Preview Line" temporary;
        LineRef: RecordRef;
    begin
        TempLine."Provider ID" := '0';
        TempLine."New Value" := 'No';
        LineRef.GetTable(TempLine);
        this.AssertChange(LineRef.Field(TempLine.FieldNo("Provider ID")), true, '', true, '0');
        this.AssertChange(LineRef.Field(TempLine.FieldNo("New Value")), true, '', true, 'No');
        this.AssertChange(LineRef.Field(TempLine.FieldNo("Old Value")), true, '', false, '');
    end;

    /// <summary>New rows omit defaults in every session language. Existing rows show resets.</summary>
    [Test]
    procedure PreviewDistinguishesDefaultsFromResets()
    var
        TempResult: Record "Example Test Result" temporary;
        ResultRef: RecordRef;
    begin
        ResultRef.GetTable(TempResult);
        this.AssertChange(ResultRef.Field(TempResult.FieldNo(Success)), true, '', false, Format(false));
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Line No.")), true, '', false, '0');
        this.AssertChange(ResultRef.Field(TempResult.FieldNo(Success)), false, Format(true), true, Format(false));
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Line No.")), false, '1', true, '0');
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Method Name")), false, 'No', true, '');
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Method Name")), false, '', false, '');

        TempResult.Success := true;
        TempResult."Line No." := 1;
        TempResult."Method Name" := '0';
        ResultRef.GetTable(TempResult);
        this.AssertChange(ResultRef.Field(TempResult.FieldNo(Success)), true, '', true, Format(true));
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Line No.")), true, '', true, '1');
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Method Name")), false, 'No', true, '0');
        this.AssertChange(ResultRef.Field(TempResult.FieldNo("Method Name")), false, '0', false, '0');
    end;

    local procedure AssertChange(FieldRef: FieldRef; IsInsert: Boolean; OldValue: Text; ExpectedVisible: Boolean; ExpectedValue: Text)
    var
        Recorder: Codeunit "BJF MN Preview Recorder";
        NewValue: Text;
        Visible: Boolean;
    begin
        Visible := Recorder.TryGetChange(FieldRef, IsInsert, OldValue, NewValue);
        if (Visible <> ExpectedVisible) or (NewValue <> ExpectedValue) then
            Error(this.ChangeErr, FieldRef.Name(), ExpectedVisible, ExpectedValue, Visible, NewValue);
    end;

    local procedure AssertContains(Html: Text; Expected: Text)
    begin
        if not Html.Contains(Expected) then
            Error(this.MissingErr, Expected);
    end;

    var
        EnglishTok: Label 'ENU', Locked = true;
        NotesControlTok: Label 'ExampleNotes', Locked = true;
        ReorderButtonTok: Label 'ExampleFlagReorder', Locked = true;
        // The stage captions of the example provider in English; the test runs in an English session.
        ScanStageCaptionTok: Label 'Scan the item', Locked = true;
        CountStageCaptionTok: Label 'Count it', Locked = true;
        ChangeErr: Label 'Preview of %1 expected visibility %2 and value "%3", got %4 and "%5".', Comment = '%1 = field, %2 and %4 = expected and actual visibility, %3 and %5 = expected and actual value';
        MissingErr: Label 'The device preview does not contain "%1".', Comment = '%1 = expected text';
}
