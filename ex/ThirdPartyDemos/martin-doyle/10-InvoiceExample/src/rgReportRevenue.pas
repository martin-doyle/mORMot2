{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgReportRevenue.pas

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
unit rgReportRevenue;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, rgReportBase, rgClient, rgDtoTypes;

type

  { TCustomerRevenueReportForm }

  TCustomerRevenueReportForm = class(TReportBaseForm)
  protected
    procedure ConfigureColumns; override;
    procedure LoadData; override;
    function GetReportTitle: string; override;
  end;

var
  CustomerRevenueReportForm: TCustomerRevenueReportForm;

implementation

uses
  mdGrids,
  mormot.core.base,
  mormot.core.datetime,
  mormot.core.text,
  mormot.core.unicode,
  mdNumbers,
  rgConst;

type
  TMDListItem = mdGrids.TMDListItem;

{$R *.dfm}

{ TCustomerRevenueReportForm }

function TCustomerRevenueReportForm.GetReportTitle: string;
begin
  Result := 'Customer Revenue Report';
end;

procedure TCustomerRevenueReportForm.ConfigureColumns;
begin
  FResultGrid.AddColumn('Customer', SampleCompany, taLeftJustify, True);
  FResultGrid.AddColumn('Invoices', '9999', taRightJustify);
  FResultGrid.AddColumn('Total Revenue', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Total Paid', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Total Open', SampleMoney, taRightJustify);
end;

procedure TCustomerRevenueReportForm.LoadData;
var
  Items: TDtoCustomerRevenueDynArray;
  i: integer;
  ListItem: TMDListItem;
begin
  RgServices.ReportService.GetCustomerRevenueReport(FFromDate, FToDate, Items);

  for i := 0 to High(Items) do
  begin
    ListItem := FResultGrid.Items.Add;
    ListItem.Caption := Utf8ToString(Items[i].Company);
    ListItem.SubItems.Add(IntToThousandString(Items[i].InvoiceCount));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].TotalRevenue));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].TotalPaid));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].TotalOpen));
    ListItem.Data := Pointer(PtrInt(Items[i].CustomerID));
  end;
end;

end.
