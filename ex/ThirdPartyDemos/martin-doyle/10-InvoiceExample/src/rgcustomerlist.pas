{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgCustomerList.pas

  Last modified
    Date : 27.12.2026
    Author : Martin Doyle
    Email : martin-doyle@online.de

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to
    deal in the Software without restriction, including without limitation the
    rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
    sell copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in
    all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
    FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
    IN THE SOFTWARE.
--------------------------------------------------------------------------------
}
unit rgCustomerList;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, Menus, MdForms, mdLayout, mdGrids, rgClient, rgDtoTypes;

type
  TCustomerSelectedEvent = procedure(Sender: TObject; CustomerID: longint) of object;

  { TCustomerListForm }

  TCustomerListForm = class(TMDChildForm)
    ToolbarPanel: TPanel;
    NewButton: TButton;
    EditButton: TButton;
    DeleteButton: TButton;
    SearchEdit: TEdit;
    SearchTimer: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure NewButtonClick(Sender: TObject);
    procedure EditButtonClick(Sender: TObject);
    procedure DeleteButtonClick(Sender: TObject);
    procedure SearchEditChange(Sender: TObject);
    procedure SearchTimerTimer(Sender: TObject);
  private
    FOnCustomerSelected: TCustomerSelectedEvent;
    FSearchFilter: string;
    FCustomerListGrid: TMDListGrid;
    procedure LoadCustomers;
    { ReloadAndSelect: selects this customer, else the first one }
    procedure ReloadAndSelect(ACustomerID: longint);
    procedure SetListGridColumns;
    procedure UpdateButtons;
    procedure SetupLayout;
    function GetSelectedCustomerID: longint;
    procedure DoCustomerSelected(CustomerID: longint);
    procedure CustomerListGridSelectItem(Sender: TObject; Item: TMDListItem;
      Selected: Boolean);
    procedure CustomerListGridDblClick(Sender: TObject);
  public
    function GetFormMenu: TMainMenu; override;
    procedure GetContentSize(ARows: Integer; out AWidth, AHeight: Integer); override;
    procedure RefreshList;
    property OnCustomerSelected: TCustomerSelectedEvent read FOnCustomerSelected write FOnCustomerSelected;
  end;

var
  CustomerListForm: TCustomerListForm;

implementation

uses
  Math,
  mormot.core.base,
  mormot.core.text,
  mormot.core.unicode,
  rgConst,
  rgCustomerEdit;

{$R *.dfm}

{ TCustomerListForm }

procedure TCustomerListForm.FormCreate(Sender: TObject);
begin
  FSearchFilter := '';

  // Create TMDListGrid (replaces TListView for BUG-004 fix)
  FCustomerListGrid := TMDListGrid.Create(Self);
  FCustomerListGrid.Parent := Self;
  FCustomerListGrid.OnSelectItem := CustomerListGridSelectItem;
  FCustomerListGrid.OnDblClick := CustomerListGridDblClick;

  SetListGridColumns;
end;

procedure TCustomerListForm.FormDestroy(Sender: TObject);
begin
  // nothing to free - services accessed via RgServices global
end;

procedure TCustomerListForm.FormShow(Sender: TObject);
begin
  SetupLayout;
  FCustomerListGrid.Align := alClient;
  FCustomerListGrid.FitColumns;
  ReloadAndSelect(0);
end;

procedure TCustomerListForm.FormResize(Sender: TObject);
begin
  if FCustomerListGrid <> nil then
    FCustomerListGrid.FitColumns;
end;

procedure TCustomerListForm.SetupLayout;
var
  Margin: Integer;
begin
  InitLayout(Canvas.TextHeight('Ag'), SearchEdit.Height, 0, 0);
  Margin := LabelHeight div 2;

  Layout.FitButtons([NewButton, EditButton, DeleteButton]);
  ToolbarPanel.Height := NewButton.Height + 2 * Margin;
  NewButton.Left := Margin;
  NewButton.Top := Margin;
  Layout.PlaceRow(NewButton, [EditButton, DeleteButton],
    LayoutSpacingFixed(Margin));

  // the search field fills the rest of the row
  SearchEdit.Left := DeleteButton.Left + DeleteButton.Width + LabelHeight;
  SearchEdit.Top := (ToolbarPanel.Height - SearchEdit.Height) div 2;
  SearchEdit.Width := ToolbarPanel.ClientWidth - SearchEdit.Left - Margin;
  SearchEdit.Anchors := [akTop, akLeft, akRight];
end;

procedure TCustomerListForm.GetContentSize(ARows: Integer;
  out AWidth, AHeight: Integer);
begin
  AWidth := Max(FCustomerListGrid.FitWidth, SearchEdit.Left +
    LayoutEditWidth(Self, [SampleCity]) + LabelHeight div 2);
  AHeight := ToolbarPanel.Height + FCustomerListGrid.RowsHeight(ARows);
end;

procedure TCustomerListForm.SetListGridColumns;
begin
  FCustomerListGrid.RowSelect := True;
  FCustomerListGrid.AddColumn('Company', SampleCompany, taLeftJustify, True);
  FCustomerListGrid.AddColumn('City', SampleCity, taLeftJustify, True);
end;

procedure TCustomerListForm.LoadCustomers;
var
  Customers: TDtoCustomerDynArray;
  Item: TMDListItem;
  i: integer;
  FilterLower: RawUtf8;
  CompanyLower: RawUtf8;
  CityLower: RawUtf8;
  CustomerNoLower: RawUtf8;
  MatchesFilter: Boolean;
begin
  FCustomerListGrid.Items.BeginUpdate;
  try
    FCustomerListGrid.Items.Clear;
    RgServices.CustomerService.ListCustomers(Customers);
    FilterLower := LowerCaseUnicode(StringToUtf8(FSearchFilter));

    for i := 0 to High(Customers) do
    begin
      if FilterLower <> '' then
      begin
        CompanyLower := LowerCaseUnicode(Customers[i].Company);
        CityLower := LowerCaseUnicode(Customers[i].City);
        CustomerNoLower := LowerCaseUnicode(Customers[i].CustomerNo);
        MatchesFilter := (PosEx(FilterLower, CompanyLower) > 0) or
                         (PosEx(FilterLower, CityLower) > 0) or
                         (PosEx(FilterLower, CustomerNoLower) > 0);
      end
      else
        MatchesFilter := True;

      if MatchesFilter then
      begin
        Item := FCustomerListGrid.Items.Add;
        Item.Caption := Utf8ToString(Customers[i].Company);
        Item.SubItems.Add(Utf8ToString(Customers[i].City));
        Item.Data := Pointer(PtrInt(Customers[i].CustomerID));
      end;
    end;
  finally
    FCustomerListGrid.Items.EndUpdate;
  end;
end;

procedure TCustomerListForm.ReloadAndSelect(ACustomerID: longint);
begin
  // the invoices are loaded once, for the final selection
  FCustomerListGrid.OnSelectItem := nil;
  try
    LoadCustomers;
    if not FCustomerListGrid.SelectByData(Pointer(PtrInt(ACustomerID))) then
      FCustomerListGrid.ItemIndex := 0;
  finally
    FCustomerListGrid.OnSelectItem := CustomerListGridSelectItem;
  end;
  UpdateButtons;
  DoCustomerSelected(GetSelectedCustomerID);
end;

procedure TCustomerListForm.UpdateButtons;
var
  HasSelection: Boolean;
begin
  HasSelection := FCustomerListGrid.Selected <> nil;
  EditButton.Enabled := HasSelection;
  DeleteButton.Enabled := HasSelection;
end;

function TCustomerListForm.GetSelectedCustomerID: longint;
begin
  Result := 0;
  if FCustomerListGrid.Selected <> nil then
    Result := longint(PtrInt(FCustomerListGrid.Selected.Data));
end;

procedure TCustomerListForm.DoCustomerSelected(CustomerID: longint);
begin
  if Assigned(FOnCustomerSelected) then
    FOnCustomerSelected(Self, CustomerID);
end;

procedure TCustomerListForm.CustomerListGridSelectItem(Sender: TObject;
  Item: TMDListItem; Selected: Boolean);
begin
  UpdateButtons;
  if Selected then
    DoCustomerSelected(GetSelectedCustomerID)
  else if FCustomerListGrid.Selected = nil then
    DoCustomerSelected(0);
end;

procedure TCustomerListForm.CustomerListGridDblClick(Sender: TObject);
begin
  if FCustomerListGrid.Selected <> nil then
    EditButtonClick(Sender);
end;

procedure TCustomerListForm.NewButtonClick(Sender: TObject);
var
  EditForm: TCustomerEditForm;
begin
  EditForm := TCustomerEditForm.Create(Self);
  try
    EditForm.NewCustomer;
    if EditForm.ModalResult = mrOk then
      ReloadAndSelect(EditForm.CustomerID);
  finally
    EditForm.Free;
  end;
end;

procedure TCustomerListForm.EditButtonClick(Sender: TObject);
var
  CustomerID: longint;
  EditForm: TCustomerEditForm;
begin
  CustomerID := GetSelectedCustomerID;
  if CustomerID > 0 then
  begin
    EditForm := TCustomerEditForm.Create(Self);
    try
      EditForm.ShowCustomer(CustomerID);
      if EditForm.ModalResult = mrOk then
        RefreshList;
    finally
      EditForm.Free;
    end;
  end;
end;

procedure TCustomerListForm.DeleteButtonClick(Sender: TObject);
var
  CustomerID: longint;
  Res: TCustomerEditResult;
begin
  CustomerID := GetSelectedCustomerID;
  if CustomerID > 0 then
  begin
    if MessageDlg('Are you sure you want to delete this customer?',
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      Res := RgServices.CustomerService.DeleteCustomer(CustomerID);
      case Res of
        cerSuccess:
          RefreshList;
        cerHasReferences:
          ShowMessage('This customer cannot be deleted because there are existing invoices.');
        cerNotFound:
          ShowMessage('Customer not found.');
      else
        ShowMessage('Database error. The customer could not be deleted.');
      end;
    end;
  end;
end;

procedure TCustomerListForm.SearchEditChange(Sender: TObject);
begin
  // every query goes to the server: wait for a typing pause
  SearchTimer.Enabled := False;
  SearchTimer.Enabled := True;
end;

procedure TCustomerListForm.SearchTimerTimer(Sender: TObject);
begin
  SearchTimer.Enabled := False;
  FSearchFilter := SearchEdit.Text;
  RefreshList;
end;

procedure TCustomerListForm.RefreshList;
begin
  ReloadAndSelect(GetSelectedCustomerID);
end;

function TCustomerListForm.GetFormMenu: TMainMenu;
begin
  Result := nil;
end;

end.
