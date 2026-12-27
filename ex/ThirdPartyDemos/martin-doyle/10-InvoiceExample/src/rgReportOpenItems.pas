{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgReportOpenItems.pas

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
unit rgReportOpenItems;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, rgReportBase, rgClient, rgDtoTypes;

type

  { TOpenItemsReportForm }

  TOpenItemsReportForm = class(TReportBaseForm)
    LabelMinAmount: TLabel;
    EditMinAmount: TEdit;
  private
    FMinAmount: currency;
  protected
    procedure ConfigureColumns; override;
    procedure LoadData; override;
    function GetReportTitle: string; override;
    procedure PlaceFilters; override;
    function FilterText: string; override;
    function ReadFilters(AShowError: Boolean): Boolean; override;
  end;

var
  OpenItemsReportForm: TOpenItemsReportForm;

implementation

uses
  mdGrids,
  mormot.core.base,
  mormot.core.datetime,
  mormot.core.text,
  mormot.core.unicode,
  mdDates,
  mdNumbers,
  mdLayout,
  rgConst;

type
  TMDListItem = mdGrids.TMDListItem;

{$R *.dfm}

{ TOpenItemsReportForm }

function TOpenItemsReportForm.GetReportTitle: string;
begin
  Result := 'Open Items Report';
end;

procedure TOpenItemsReportForm.PlaceFilters;
begin
  inherited PlaceFilters;
  EditMinAmount.Width := LayoutEditWidth(Self, [SampleMoney]);
  PlaceFilterRow([PeriodCombo, LabelFromDate, EditFromDate, LabelToDate,
    EditToDate, LabelMinAmount, EditMinAmount]);
end;

function TOpenItemsReportForm.FilterText: string;
begin
  Result := inherited FilterText + #10 + EditMinAmount.Text;
end;

procedure TOpenItemsReportForm.ConfigureColumns;
begin
  FResultGrid.AddColumn('Company', SampleCompany, taLeftJustify, True);
  FResultGrid.AddColumn('Invoice No', SampleOrderNo);
  FResultGrid.AddColumn('Sale Date', SampleDate);
  FResultGrid.AddColumn('Total', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Open Amount', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Days', '99,999', taRightJustify);
end;

function TOpenItemsReportForm.ReadFilters(AShowError: Boolean): Boolean;
begin
  Result := inherited ReadFilters(AShowError);
  if Result and not TryStrToMoney(EditMinAmount.Text, FMinAmount) then
  begin
    Result := False;
    FilterError(AShowError, EditMinAmount, 'Please enter a valid minimum amount.');
  end;
end;

procedure TOpenItemsReportForm.LoadData;
var
  Items: TDtoOpenItemDynArray;
  i: integer;
  ListItem: TMDListItem;
begin
  RgServices.ReportService.GetOpenItemsReport(FFromDate, FToDate, FMinAmount, Items);

  for i := 0 to High(Items) do
  begin
    ListItem := FResultGrid.Items.Add;
    ListItem.Caption := Utf8ToString(Items[i].Company);
    ListItem.SubItems.Add(Utf8ToString(Items[i].OrderNo));
    ListItem.SubItems.Add(AppDateToStr(Items[i].SaleDate));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].ItemsTotal));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].OpenAmount));
    ListItem.SubItems.Add(IntToThousandString(Items[i].DaysOverdue));
    ListItem.Data := Pointer(PtrInt(Items[i].OrderID));
  end;
end;

end.
