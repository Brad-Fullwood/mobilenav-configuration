namespace BradFullwood.MobileNAV.Configuration;

/// <summary>
/// The companies the document gets a code for. It starts with the companies of this environment. The user adds a row for a
/// company in another environment of the same tenant.
/// </summary>
page 77839 "BJF MN Login Codes Part"
{
    ApplicationArea = All;
    AutoSplitKey = true;
    Caption = 'Companies';
    DelayedInsert = true;
    Extensible = false;
    PageType = ListPart;
    SourceTable = "BJF MN Login Code";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Companies)
            {
                field(SelectedField; Rec.Selected)
                {
                }
                field(CompanyNameField; Rec."Company Name")
                {
                    trigger OnValidate()
                    begin
                        this.UpdateRow();
                    end;
                }
                field(EnvironmentField; Rec.Environment)
                {
                    trigger OnValidate()
                    begin
                        this.UpdateRow();
                    end;
                }
                field(LoginNameField; Rec."Login Name")
                {
                }
                field(MobileNAVSetUpField; Rec."MobileNAV Set Up")
                {
                    Editable = false;
                }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Validate(Selected, true);
        Rec.Validate(Environment, this.LoginCodeMgt.CurrentEnvironment());
    end;

    /// <summary>Fills the list with the companies of this environment.</summary>
    internal procedure LoadCompanies()
    begin
        this.LoginCodeMgt.LoadCompanies(Rec);
        CurrPage.Update(false);
    end;

    /// <summary>Returns the rows of the list.</summary>
    /// <param name="TempLoginCode">Receives the rows. It shares them with the list.</param>
    internal procedure GetCompanies(var TempLoginCode: Record "BJF MN Login Code" temporary)
    begin
        TempLoginCode.Copy(Rec, true);
        TempLoginCode.Reset();
    end;

    local procedure UpdateRow()
    begin
        Rec.Validate("MobileNAV Set Up", this.LoginCodeMgt.IsSetUp(Rec."Company Name", Rec.Environment));
        if Rec."Company Name" <> '' then
            Rec.Validate("Login Name", this.LoginCodeMgt.DefaultLoginName(Rec."Company Name", Rec.Environment));
    end;

    var
        LoginCodeMgt: Codeunit "BJF MN Login Code Mgt.";
}
