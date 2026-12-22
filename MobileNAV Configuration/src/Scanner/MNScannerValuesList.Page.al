namespace BradFullwood.MobileNAV.Configuration;

/// <summary>The value sets MULTISOFT's guide gives for one scanner.</summary>
page 77838 "BJF MN Scanner Values List"
{
    ApplicationArea = All;
    Caption = 'MobileNAV Scanner Values';
    Editable = false;
    Extensible = false;
    PageType = List;
    SourceTable = "BJF MN Scanner Values";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(ValueSets)
            {
                field(LineNoField; Rec."Line No.")
                {
                }
                field(IntentActionField; Rec."Intent Action")
                {
                }
                field(IntentCategoryField; Rec."Intent Category")
                {
                }
                field(DataIdField; Rec."Data Id")
                {
                }
            }
        }
    }

    /// <summary>Sets the value sets the list shows.</summary>
    /// <param name="TempValues">The value sets.</param>
    internal procedure SetValues(var TempValues: Record "BJF MN Scanner Values" temporary)
    begin
        Rec.Copy(TempValues, true);
    end;
}
