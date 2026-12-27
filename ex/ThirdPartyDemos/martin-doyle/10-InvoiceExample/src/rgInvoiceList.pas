{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgInvoiceList.pas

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
unit rgInvoiceList;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, Menus, MdForms, mdLayout, mdGrids, rgClient, rgDtoTypes;

type
  TPaymentCompletedEvent = procedure(Sender: TObject) of object;

  { TInvoiceListForm }

  TInvoiceListForm = class(TMDChildForm)
    ToolbarPanel: TPanel;
    NewButton: TButton;
    EditButton: TButton;
    DeleteButton: TButton;
    PayButton: TButton;
    LegendPanel: TPanel;
    LegendPaid: TLabel;
    LegendOpen: TLabel;
    LegendOverdue: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure NewButtonClick(Sender: TObject);
    procedure EditButtonClick(Sender: TObject);
    procedure DeleteButtonClick(Sender: TObject);
    procedure PayButtonClick(Sender: TObject);
  private
    FCurrentCustomerID: longint;
    FOnPaymentCompleted: TPaymentCompletedEvent;
    FInvoiceListGrid: TMDListGrid;
    procedure LoadInvoices;
    { ReloadAndSelect: selects this invoice, else the first one }
    procedure ReloadAndSelect(AInvoiceID: longint);
    procedure SetListGridColumns;
    procedure UpdateButtons;
    procedure SetupLayout;
    function GetSelectedInvoiceID: longint;
    function GetSelectedInvoice: TDtoOrder;
    function StatusToIndicator(AStatus: TInvoiceStatus): string;
    function IsSelectedInvoiceOpen: Boolean;
    procedure InvoiceListGridSelectItem(Sender: TObject; Item: TMDListItem;
      Selected: Boolean);
    procedure InvoiceListGridDblClick(Sender: TObject);
  public
    function GetFormMenu: TMainMenu; override;
    procedure GetContentSize(ARows: Integer; out AWidth, AHeight: Integer); override;
    procedure LoadForCustomer(ACustomerID: longint);
    procedure RefreshList;
    procedure ClearList;
    property OnPaymentCompleted: TPaymentCompletedEvent
      read FOnPaymentCompleted write FOnPaymentCompleted;
  end;

var
  InvoiceListForm: TInvoiceListForm;

implementation

uses
  Math,
  mormot.core.base,
  mormot.core.text,
  mormot.core.unicode,
  mdDates,
  mdNumbers,
  rgConst,
  rgPaymentEntry,
  rgInvoiceEdit;

{$R *.dfm}

const
  // Cross-platform ASCII symbols
  STATUS_PAID = '[+]';
  STATUS_OPEN = '[o]';
  STATUS_OVERDUE = '[!]';

{ TInvoiceListForm }

procedure TInvoiceListForm.FormCreate(Sender: TObject);
begin
  FCurrentCustomerID := 0;

  // Create TMDListGrid (replaces TListView for consistency)
  FInvoiceListGrid := TMDListGrid.Create(Self);
  FInvoiceListGrid.Parent := Self;
  FInvoiceListGrid.Align := alClient;
  FInvoiceListGrid.OnSelectItem := InvoiceListGridSelectItem;
  FInvoiceListGrid.OnDblClick := InvoiceListGridDblClick;

  SetListGridColumns;
end;

procedure TInvoiceListForm.FormDestroy(Sender: TObject);
begin
  // nothing to free - services accessed via RgServices global
end;

procedure TInvoiceListForm.FormShow(Sender: TObject);
begin
  SetupLayout;
  UpdateButtons;
end;

procedure TInvoiceListForm.FormResize(Sender: TObject);
begin
  if FInvoiceListGrid <> nil then
    FInvoiceListGrid.FitColumns;
end;

procedure TInvoiceListForm.SetupLayout;
var
  Margin: Integer;
begin
  InitLayout(Canvas.TextHeight('Ag'), NewButton.Height, 0, 0);
  Margin := LabelHeight div 2;

  // Toolbar buttons
  Layout.FitButtons([NewButton, EditButton, DeleteButton, PayButton]);
  ToolbarPanel.Height := NewButton.Height + 2 * Margin;
  NewButton.Left := Margin;
  NewButton.Top := Margin;
  Layout.PlaceRow(NewButton, [EditButton, DeleteButton],
    LayoutSpacingFixed(Margin));
  Layout.Place(DeleteButton, PayButton, ldRight, LayoutSpacingFixed(2 * Margin));

  // Legend labels
  LegendPanel.Height := LabelHeight + 2 * Margin;
  LegendPaid.Left := Margin;
  LegendPaid.Top := Margin;
  Layout.PlaceRow(LegendPaid, [LegendOpen, LegendOverdue],
    LayoutSpacingFixed(LabelHeight));
end;

procedure TInvoiceListForm.GetContentSize(ARows: Integer;
  out AWidth, AHeight: Integer);
begin
  AWidth := Max(FInvoiceListGrid.FitWidth,
    PayButton.Left + PayButton.Width + LabelHeight div 2);
  AHeight := ToolbarPanel.Height + FInvoiceListGrid.RowsHeight(ARows) +
    LegendPanel.Height;
end;

procedure TInvoiceListForm.SetListGridColumns;
begin
  FInvoiceListGrid.RowSelect := True;
  FInvoiceListGrid.AddColumn('No.', SampleOrderNo, taLeftJustify, True);
  FInvoiceListGrid.AddColumn('Date', SampleDate, taLeftJustify, True);
  FInvoiceListGrid.AddColumn('Amount', SampleMoney, taRightJustify, True);
  FInvoiceListGrid.AddColumn('Paid', SampleMoney, taRightJustify, True);
  FInvoiceListGrid.AddColumn('Open', SampleMoney, taRightJustify, True);
  FInvoiceListGrid.AddColumn('', STATUS_PAID, taCenter);
end;

function TInvoiceListForm.StatusToIndicator(AStatus: TInvoiceStatus): string;
begin
  case AStatus of
    isPaid: Result := STATUS_PAID;
    isOpen: Result := STATUS_OPEN;
    isOverdue: Result := STATUS_OVERDUE;
  else
    Result := '';
  end;
end;

procedure TInvoiceListForm.LoadInvoices;
var
  Invoices: TDtoOrderDynArray;
  Item: TMDListItem;
  i: Integer;
begin
  FInvoiceListGrid.Items.BeginUpdate;
  try
    FInvoiceListGrid.Items.Clear;

    if FCurrentCustomerID <= 0 then
      Exit;

    RgServices.InvoiceService.ListInvoicesForCustomer(FCurrentCustomerID, Invoices);

    for i := 0 to High(Invoices) do
    begin
      Item := FInvoiceListGrid.Items.Add;
      Item.Caption := Utf8ToString(Invoices[i].OrderNo);
      Item.SubItems.Add(AppDateToStr(Invoices[i].SaleDate));
      Item.SubItems.Add(Format('%.2n', [Invoices[i].ItemsTotal]));
      Item.SubItems.Add(Format('%.2n', [Invoices[i].AmountPaid]));
      Item.SubItems.Add(Format('%.2n', [Invoices[i].OpenAmount]));
      Item.SubItems.Add(StatusToIndicator(Invoices[i].Status));
      Item.Data := Pointer(PtrInt(Invoices[i].OrderID));
    end;
  finally
    FInvoiceListGrid.Items.EndUpdate;
  end;
end;

procedure TInvoiceListForm.UpdateButtons;
var
  HasSelection: Boolean;
begin
  HasSelection := FInvoiceListGrid.Selected <> nil;
  EditButton.Enabled := HasSelection;
  DeleteButton.Enabled := HasSelection;
  PayButton.Enabled := HasSelection and IsSelectedInvoiceOpen;
  NewButton.Enabled := FCurrentCustomerID > 0;
end;

function TInvoiceListForm.GetSelectedInvoiceID: longint;
begin
  Result := 0;
  if FInvoiceListGrid.Selected <> nil then
    Result := longint(PtrInt(FInvoiceListGrid.Selected.Data));
end;

function TInvoiceListForm.GetSelectedInvoice: TDtoOrder;
var
  Invoices: TDtoOrderDynArray;
  InvoiceID: longint;
  i: Integer;
begin
  Finalize(Result);
  FillChar(Result, SizeOf(Result), 0);
  InvoiceID := GetSelectedInvoiceID;
  if InvoiceID <= 0 then
    Exit;

  RgServices.InvoiceService.ListInvoicesForCustomer(FCurrentCustomerID, Invoices);
  for i := 0 to High(Invoices) do
  begin
    if Invoices[i].OrderID = InvoiceID then
    begin
      Result := Invoices[i];
      Exit;
    end;
  end;
end;

function TInvoiceListForm.IsSelectedInvoiceOpen: Boolean;
var
  Item: TMDListItem;
  OpenStr: string;
begin
  Result := False;
  Item := FInvoiceListGrid.Selected;
  if Item = nil then
    Exit;
  if Item.SubItems.Count < 4 then
    Exit;

  OpenStr := Item.SubItems[3];
  Result := (Trim(OpenStr) <> '') and (Trim(OpenStr) <> '0') and
            (Trim(OpenStr) <> '0,00') and (Trim(OpenStr) <> '0.00');
end;

procedure TInvoiceListForm.InvoiceListGridSelectItem(Sender: TObject;
  Item: TMDListItem; Selected: Boolean);
begin
  UpdateButtons;
end;

procedure TInvoiceListForm.InvoiceListGridDblClick(Sender: TObject);
begin
  if FInvoiceListGrid.Selected <> nil then
    EditButtonClick(Sender);
end;

procedure TInvoiceListForm.NewButtonClick(Sender: TObject);
var
  EditForm: TInvoiceEditForm;
begin
  if FCurrentCustomerID > 0 then
  begin
    EditForm := TInvoiceEditForm.Create(Application);
    try
      if EditForm.ShowNewInvoice(FCurrentCustomerID) then
      begin
        ReloadAndSelect(EditForm.InvoiceID);
        if Assigned(FOnPaymentCompleted) then
          FOnPaymentCompleted(Self);
      end;
    finally
      EditForm.Free;
    end;
  end;
end;

procedure TInvoiceListForm.EditButtonClick(Sender: TObject);
var
  InvoiceID: longint;
  EditForm: TInvoiceEditForm;
begin
  InvoiceID := GetSelectedInvoiceID;
  if InvoiceID > 0 then
  begin
    EditForm := TInvoiceEditForm.Create(Application);
    try
      if EditForm.ShowEditInvoice(InvoiceID) then
      begin
        RefreshList;
        if Assigned(FOnPaymentCompleted) then
          FOnPaymentCompleted(Self);
      end;
    finally
      EditForm.Free;
    end;
  end;
end;

procedure TInvoiceListForm.DeleteButtonClick(Sender: TObject);
var
  InvoiceID: longint;
  Res: TInvoiceEditResult;
begin
  InvoiceID := GetSelectedInvoiceID;
  if InvoiceID > 0 then
  begin
    if MessageDlg('Are you sure you want to delete this invoice?',
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      Res := RgServices.InvoiceService.DeleteInvoice(InvoiceID);
      case Res of
        ierSuccess:
        begin
          RefreshList;
          if Assigned(FOnPaymentCompleted) then
            FOnPaymentCompleted(Self);
        end;
        ierNotFound:
          ShowMessage('Invoice not found.');
      else
        ShowMessage('Database error. The invoice could not be deleted.');
      end;
    end;
  end;
end;

procedure TInvoiceListForm.PayButtonClick(Sender: TObject);
var
  Invoice: TDtoOrder;
  PaymentForm: TPaymentEntryForm;
begin
  Invoice := GetSelectedInvoice;
  if Invoice.OrderID <= 0 then
    Exit;

  if Invoice.OpenAmount <= 0 then
  begin
    ShowMessage('This invoice is already fully paid.');
    Exit;
  end;

  PaymentForm := TPaymentEntryForm.Create(Application);
  try
    if PaymentForm.ShowPaymentEntry(Invoice.OrderID, Utf8ToString(Invoice.OrderNo),
      Invoice.OpenAmount) then
    begin
      RefreshList;
      if Assigned(FOnPaymentCompleted) then
        FOnPaymentCompleted(Self);
    end;
  finally
    PaymentForm.Free;
  end;
end;

procedure TInvoiceListForm.LoadForCustomer(ACustomerID: longint);
begin
  FCurrentCustomerID := ACustomerID;
  RefreshList;
end;

procedure TInvoiceListForm.RefreshList;
begin
  ReloadAndSelect(GetSelectedInvoiceID);
end;

procedure TInvoiceListForm.ReloadAndSelect(AInvoiceID: longint);
begin
  LoadInvoices;
  if not FInvoiceListGrid.SelectByData(Pointer(PtrInt(AInvoiceID))) then
    FInvoiceListGrid.ItemIndex := 0;
  UpdateButtons;
end;

procedure TInvoiceListForm.ClearList;
begin
  FCurrentCustomerID := 0;
  FInvoiceListGrid.Items.Clear;
  UpdateButtons;
end;

function TInvoiceListForm.GetFormMenu: TMainMenu;
begin
  Result := nil;
end;

end.
