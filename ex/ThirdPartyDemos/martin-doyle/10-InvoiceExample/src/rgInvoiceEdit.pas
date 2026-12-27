{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgInvoiceEdit.pas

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
unit rgInvoiceEdit;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Menus, MdForms, mdLayout, mdGrids, rgDtoTypes,
  rgInvoiceItemEdit;

type

  { TInvoiceEditForm }

  TInvoiceEditForm = class(TMDDBModeForm)
    LabelCustomer: TLabel;
    LabelCustomerValue: TLabel;
    LabelOrderNo: TLabel;
    EditOrderNo: TEdit;
    LabelSaleDate: TLabel;
    EditSaleDate: TEdit;
    LabelShipDate: TLabel;
    EditShipDate: TEdit;
    ItemsToolbarPanel: TPanel;
    AddItemButton: TButton;
    EditItemButton: TButton;
    RemoveItemButton: TButton;
    LabelTotalValue: TLabel;
    SaveButton: TButton;
    CancelButton: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure AddItemButtonClick(Sender: TObject);
    procedure EditItemButtonClick(Sender: TObject);
    procedure RemoveItemButtonClick(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure CancelButtonClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  private
    FItems: TDtoInvoiceItemArray;
    FInvoiceID: longint;
    FCustomerID: longint;
    FIsNew: Boolean;
    FSaveSuccessful: Boolean;
    FOriginalState: string;
    FItemsListGrid: TMDListGrid;
    procedure SetupLayout;
    procedure SetListGridColumns;
    procedure LoadItemsToListGrid;
    procedure UpdateButtons;
    procedure UpdateTotal;
    function ValidateInput: Boolean;
    function CurrentState: string;
    procedure ItemsListGridSelectItem(Sender: TObject; Item: TMDListItem;
      Selected: Boolean);
    procedure ItemsListGridDblClick(Sender: TObject);
  public
    function GetFormMenu: TMainMenu; override;
    procedure PlaceRows(ARows: Integer); override;
    function ShowNewInvoice(ACustomerID: longint): Boolean;
    function ShowEditInvoice(AInvoiceID: longint): Boolean;
    { InvoiceID: of the shown or newly created invoice }
    property InvoiceID: longint read FInvoiceID;
  end;

var
  InvoiceEditForm: TInvoiceEditForm;

implementation

uses
  Math,
  mormot.core.base,
  mormot.core.datetime,
  mormot.core.json,
  mormot.core.text,
  mormot.core.unicode,
  mdDates,
  mdNumbers,
  rgClient,
  rgConst;

{$R *.dfm}

{ TInvoiceEditForm }

procedure TInvoiceEditForm.FormCreate(Sender: TObject);
begin
  FInvoiceID := 0;
  FCustomerID := 0;
  FIsNew := False;
  FSaveSuccessful := False;
  SetLength(FItems, 0);

  // Create TMDListGrid (replaces TListView to fix BUG-004)
  FItemsListGrid := TMDListGrid.Create(Self);
  FItemsListGrid.Parent := Self;
  FItemsListGrid.OnSelectItem := ItemsListGridSelectItem;
  FItemsListGrid.OnDblClick := ItemsListGridDblClick;
  SetListGridColumns;

  EditSaleDate.OnChange := DateEditChange;
  EditShipDate.OnChange := DateEditChange;
end;

procedure TInvoiceEditForm.SetupLayout;
var
  GridWidth: Integer;
begin
  InitLayout(Canvas.TextHeight('Ag'), EditOrderNo.Height,
    LayoutLabelWidth(Self, [LabelCustomer, LabelOrderNo, LabelSaleDate,
      LabelShipDate]),
    LayoutEditWidth(Self, [SampleDate, SampleOrderNo]));

  // Prepare labels and edits
  PrepareLabel(LabelCustomer);
  PrepareLabel(LabelCustomerValue);
  PrepareLabelEdit(LabelOrderNo, EditOrderNo);
  PrepareLabelEdit(LabelSaleDate, EditSaleDate);
  PrepareLabelEdit(LabelShipDate, EditShipDate);

  // Position first row: customer (read-only)
  LabelCustomer.SetBounds(Layout.Margins.Left, Layout.Margins.Top,
    LabelWidth, EditHeight);
  Layout.PlaceRight(LabelCustomer, LabelCustomerValue, 1.0);

  // Position order number row
  Layout.PlaceBelow(LabelCustomer, LabelOrderNo, 0.5);
  Layout.PlaceRight(LabelOrderNo, EditOrderNo, 1.0);

  // Position sale date row
  Layout.PlaceBelow(LabelOrderNo, LabelSaleDate, 0.5);
  Layout.PlaceRight(LabelSaleDate, EditSaleDate, 1.0);

  // Position ship date on same row as sale date
  Layout.PlaceRight(EditSaleDate, LabelShipDate, 1.0);
  Layout.PlaceRight(LabelShipDate, EditShipDate, 1.0);

  // Items grid as wide as its columns, at least as the date row
  GridWidth := Min(Max(FItemsListGrid.FitWidth,
      EditShipDate.Left + EditShipDate.Width - Layout.Margins.Left),
    Layout.MaxClientWidth - Layout.Margins.Left - Layout.Margins.Right);
  LabelCustomerValue.Width :=
    Layout.Margins.Left + GridWidth - LabelCustomerValue.Left;

  // Items toolbar panel with its buttons
  Layout.FitButtons([AddItemButton, EditItemButton, RemoveItemButton]);
  AddItemButton.Left := 0;
  AddItemButton.Top := 0;
  Layout.PlaceRight(AddItemButton, EditItemButton, 0.3);
  Layout.PlaceRight(EditItemButton, RemoveItemButton, 0.3);
  ItemsToolbarPanel.Width := GridWidth;
  ItemsToolbarPanel.Height := AddItemButton.Height;
  Layout.PlaceBelow(LabelSaleDate, ItemsToolbarPanel, 1.0);

  FItemsListGrid.Width := GridWidth;
  Layout.PlaceBelow(ItemsToolbarPanel, FItemsListGrid, 0.3);
  Layout.FitButtons([SaveButton, CancelButton]);
  FitRows(InvoiceItemRows, MinGridRows);
end;

procedure TInvoiceEditForm.PlaceRows(ARows: Integer);
begin
  FItemsListGrid.Height := FItemsListGrid.RowsHeight(ARows);
  FItemsListGrid.FitColumns;

  // Total below the amounts
  LabelTotalValue.AutoSize := False;
  LabelTotalValue.SetBounds(FItemsListGrid.Left,
    FItemsListGrid.Top + FItemsListGrid.Height + LabelHeight div 2,
    FItemsListGrid.ColumnsWidth, LabelHeight);

  // Buttons at the right edge of the grid
  Layout.PlaceBelow(LabelTotalValue, CancelButton, 1.0);
  CancelButton.Left :=
    FItemsListGrid.Left + FItemsListGrid.Width - CancelButton.Width;
  Layout.PlaceLeft(CancelButton, SaveButton, 0.5);
end;

procedure TInvoiceEditForm.SetListGridColumns;
begin
  FItemsListGrid.RowSelect := True;
  FItemsListGrid.AddColumn('Pos', '999', taCenter);
  FItemsListGrid.AddColumn('Description', SampleDescription, taLeftJustify, True);
  FItemsListGrid.AddColumn('Qty', '9,999.99', taRightJustify);
  FItemsListGrid.AddColumn('Price', SampleMoney, taRightJustify);
  FItemsListGrid.AddColumn('Disc%', '100', taRightJustify);
  FItemsListGrid.AddColumn('Amount', SampleMoney, taRightJustify);
end;

procedure TInvoiceEditForm.LoadItemsToListGrid;
var
  i: Integer;
  ListItem: TMDListItem;
begin
  FItemsListGrid.Items.BeginUpdate;
  try
    FItemsListGrid.Items.Clear;

    for i := 0 to Length(FItems) - 1 do
    begin
      ListItem := FItemsListGrid.Items.Add;
      ListItem.Caption := IntToThousandString(FItems[i].Position);
      ListItem.SubItems.Add(Utf8ToString(FItems[i].Description));
      ListItem.SubItems.Add(FormatFloat(FMT_QTY_DISPLAY, FItems[i].Quantity));
      ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, FItems[i].ListPrice));
      ListItem.SubItems.Add(IntToThousandString(FItems[i].Discount));
      ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, FItems[i].Amount));
      ListItem.Data := Pointer(PtrInt(i));
    end;
  finally
    FItemsListGrid.Items.EndUpdate;
  end;

  UpdateTotal;
  UpdateButtons;
end;

procedure TInvoiceEditForm.UpdateButtons;
var
  HasSelection: Boolean;
begin
  HasSelection := FItemsListGrid.Selected <> nil;
  EditItemButton.Enabled := HasSelection;
  RemoveItemButton.Enabled := HasSelection;
end;

procedure TInvoiceEditForm.UpdateTotal;
var
  Total: currency;
  i: Integer;
begin
  Total := 0;
  for i := 0 to Length(FItems) - 1 do
    Total := Total + FItems[i].Amount;
  LabelTotalValue.Caption := 'Total: ' + FormatCurr(FMT_CURR_DISPLAY, Total);
end;

procedure TInvoiceEditForm.FormDestroy(Sender: TObject);
begin
  SetLength(FItems, 0);
end;

procedure TInvoiceEditForm.ItemsListGridSelectItem(Sender: TObject;
  Item: TMDListItem; Selected: Boolean);
begin
  UpdateButtons;
end;

procedure TInvoiceEditForm.ItemsListGridDblClick(Sender: TObject);
begin
  if FItemsListGrid.Selected <> nil then
    EditItemButtonClick(Sender);
end;

procedure TInvoiceEditForm.AddItemButtonClick(Sender: TObject);
var
  NewItem: TDtoInvoiceItem;
  ItemEditForm: TInvoiceItemEditForm;
  Len: Integer;
begin
  FillChar(NewItem, SizeOf(NewItem), 0);
  NewItem.Quantity := 1;
  NewItem.ListPrice := 0;
  NewItem.Discount := 0;

  ItemEditForm := TInvoiceItemEditForm.Create(Self);
  try
    if ItemEditForm.ShowItemEdit(NewItem, True) then
    begin
      Len := Length(FItems);
      SetLength(FItems, Len + 1);
      NewItem.Position := Len + 1;
      NewItem.Amount := CalcItemAmount(NewItem.ListPrice, NewItem.Quantity,
        NewItem.Discount);
      FItems[Len] := NewItem;
      LoadItemsToListGrid;
    end;
  finally
    ItemEditForm.Free;
  end;
end;

procedure TInvoiceEditForm.EditItemButtonClick(Sender: TObject);
var
  Index: Integer;
  Item: TDtoInvoiceItem;
  ItemEditForm: TInvoiceItemEditForm;
begin
  if FItemsListGrid.Selected = nil then
    Exit;

  Index := Integer(PtrInt(FItemsListGrid.Selected.Data));
  if (Index < 0) or (Index >= Length(FItems)) then
    Exit;

  Item := FItems[Index];

  ItemEditForm := TInvoiceItemEditForm.Create(Self);
  try
    if ItemEditForm.ShowItemEdit(Item, False) then
    begin
      Item.Position := Index + 1;
      Item.Amount := CalcItemAmount(Item.ListPrice, Item.Quantity,
        Item.Discount);
      FItems[Index] := Item;
      LoadItemsToListGrid;
    end;
  finally
    ItemEditForm.Free;
  end;
end;

procedure TInvoiceEditForm.RemoveItemButtonClick(Sender: TObject);
var
  Index, i: Integer;
begin
  if FItemsListGrid.Selected = nil then
    Exit;

  if MessageDlg('Are you sure you want to remove this item?',
                mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  Index := Integer(PtrInt(FItemsListGrid.Selected.Data));
  if (Index >= 0) and (Index < Length(FItems)) then
  begin
    for i := Index to Length(FItems) - 2 do
    begin
      FItems[i] := FItems[i + 1];
      FItems[i].Position := i + 1;
    end;
    SetLength(FItems, Length(FItems) - 1);
    LoadItemsToListGrid;
  end;
end;

function TInvoiceEditForm.ValidateInput: Boolean;
var
  SaleDate, ShipDate: TDateTime;
begin
  Result := False;

  if Trim(EditOrderNo.Text) = '' then
  begin
    ShowMessage('Invoice number is required.');
    EditOrderNo.SetFocus;
    Exit;
  end;

  if not AppTryStrToDate(EditSaleDate.Text, SaleDate) then
  begin
    ShowMessage(Format('Please enter a valid sale date (%s).', [AppDateFormatHint]));
    EditSaleDate.SetFocus;
    Exit;
  end;

  if not AppTryStrToOptionalDate(EditShipDate.Text, ShipDate) then
  begin
    ShowMessage(Format('Please enter a valid due date (%s).', [AppDateFormatHint]));
    EditShipDate.SetFocus;
    Exit;
  end;

  if Length(FItems) = 0 then
  begin
    ShowMessage('Invoice must have at least one item.');
    Exit;
  end;

  Result := True;
end;

procedure TInvoiceEditForm.SaveButtonClick(Sender: TObject);
var
  Invoice: TDtoInvoiceSave;
  SaleDate, ShipDate: TDateTime;
  SaveResult: TInvoiceEditResult;
begin
  if not ValidateInput then
    Exit;

  AppTryStrToDate(EditSaleDate.Text, SaleDate);
  AppTryStrToOptionalDate(EditShipDate.Text, ShipDate);

  Finalize(Invoice);
  FillChar(Invoice, SizeOf(Invoice), 0);
  Invoice.OrderNo := StringToUtf8(Trim(EditOrderNo.Text));
  Invoice.SaleDate := SaleDate;
  Invoice.ShipDate := ShipDate;
  Invoice.Items := FItems;

  if FIsNew then
    SaveResult := RgServices.InvoiceService.CreateInvoice(FCustomerID, Invoice, FInvoiceID)
  else
    SaveResult := RgServices.InvoiceService.UpdateInvoice(FInvoiceID, Invoice);

  case SaveResult of
    ierSuccess:
    begin
      FSaveSuccessful := True;
      ModalResult := mrOk;
    end;
    ierNotFound:
      ShowMessage('Invoice not found.');
    ierMissingField:
      ShowMessage('Required field is missing.');
    ierInvalidDiscount:
      ShowMessage('Discount must be between 0 and 100 percent.');
    ierDatabaseError:
      ShowMessage('Database error. Invoice could not be saved.');
  end;
end;

function TInvoiceEditForm.CurrentState: string;
begin
  Result := EditOrderNo.Text + #10 + EditSaleDate.Text + #10 +
    EditShipDate.Text + #10 +
    Utf8ToString(DynArraySaveJson(FItems, TypeInfo(TDtoInvoiceItemArray)));
end;

procedure TInvoiceEditForm.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  // called on every close: Cancel button, Esc and window close button
  if (ModalResult = mrOk) or Application.Terminated then
    Exit;
  CanClose := (CurrentState = FOriginalState) or
    (MessageDlg(mConfirmCancelChanges, mtConfirmation, [mbYes, mbNo], 0) = mrYes);
end;

procedure TInvoiceEditForm.CancelButtonClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TInvoiceEditForm.FormShow(Sender: TObject);
begin
  SetupLayout;
end;

function TInvoiceEditForm.ShowNewInvoice(ACustomerID: longint): Boolean;
var
  OrderNo: RawUtf8;
  Summary: TDtoCustomerSummary;
begin
  Result := False;
  FSaveSuccessful := False;

  if ACustomerID <= 0 then
  begin
    ShowMessage('Could not create new invoice. Customer not found.');
    Exit;
  end;

  FCustomerID := ACustomerID;
  FInvoiceID := 0;
  FIsNew := True;
  SetLength(FItems, 0);

  // Get customer name via statistics service
  RgServices.StatisticsService.GetCustomerSummary(ACustomerID, Summary);

  // Generate order number
  RgServices.InvoiceService.GenerateOrderNo(OrderNo);

  Caption := 'New Invoice';
  LabelCustomerValue.Caption := Utf8ToString(Summary.CustomerName);
  EditOrderNo.Text := Utf8ToString(OrderNo);
  EditSaleDate.Text := AppDateToStr(Date);
  EditShipDate.Text := AppDateToStr(Date + 14);

  LoadItemsToListGrid;
  FOriginalState := CurrentState;

  Result := (ShowModal = mrOk) and FSaveSuccessful;
end;

function TInvoiceEditForm.ShowEditInvoice(AInvoiceID: longint): Boolean;
var
  Detail: TDtoInvoiceDetail;
  Res: TInvoiceEditResult;
begin
  Result := False;
  FSaveSuccessful := False;

  Res := RgServices.InvoiceService.GetInvoice(AInvoiceID, Detail);
  if Res <> ierSuccess then
  begin
    ShowMessage('Invoice not found.');
    Exit;
  end;

  FInvoiceID := AInvoiceID;
  FCustomerID := Detail.CustomerID;
  FIsNew := False;
  FItems := Detail.Items;

  Caption := 'Edit Invoice';
  LabelCustomerValue.Caption := Utf8ToString(Detail.CustomerName);
  EditOrderNo.Text := Utf8ToString(Detail.OrderNo);
  EditSaleDate.Text := AppDateToStr(Detail.SaleDate);
  EditShipDate.Text := AppDateToStr(Detail.ShipDate);

  LoadItemsToListGrid;
  FOriginalState := CurrentState;

  Result := (ShowModal = mrOk) and FSaveSuccessful;
end;

function TInvoiceEditForm.GetFormMenu: TMainMenu;
begin
  Result := nil;
end;

end.
