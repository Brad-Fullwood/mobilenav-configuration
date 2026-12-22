namespace BradFullwood.MobileNAV.Configuration;

/// <summary>A company to make a login code for.</summary>
table 77839 "BJF MN Login Code"
{
    Access = Internal;
    Caption = 'MobileNAV Login Code';
    DataClassification = OrganizationIdentifiableInformation;
    TableType = Temporary;

    fields
    {
        field(1; "Line No."; Integer)
        {
            AllowInCustomizations = Never;
            Caption = 'Line No.';
            ToolTip = 'Specifies the order of the companies.';
        }
        field(2; Selected; Boolean)
        {
            Caption = 'Selected';
            ToolTip = 'Specifies whether the document gets a code for this company.';
        }
        field(3; "Company Name"; Text[30])
        {
            Caption = 'Company';
            ToolTip = 'Specifies the Business Central company the code signs in to.';
        }
        field(4; Environment; Text[50])
        {
            Caption = 'Environment';
            ToolTip = 'Specifies the Business Central environment the company is in. On-premises it is the server instance.';
        }
        field(5; "Login Name"; Text[50])
        {
            Caption = 'Login Name';
            ToolTip = 'Specifies the name the login gets on the MobileNAV Login screen of the device.';
        }
        field(6; "MobileNAV Set Up"; Boolean)
        {
            Caption = 'MobileNAV Set Up';
            ToolTip = 'Specifies whether MobileNAV is set up in the company. A company in another environment is not checked.';
        }
    }

    keys
    {
        key(PK; "Line No.")
        {
            Clustered = true;
        }
    }
}
