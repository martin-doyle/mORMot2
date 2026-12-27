{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgReportMonthly.pas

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
unit rgReportMonthly;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, rgReportBase, rgClient, rgDtoTypes;

type

  { TMonthlyOverviewReportForm }

  TMonthlyOverviewReportForm = class(TReportBaseForm)
  protected
    procedure ConfigureColumns; override;
    procedure LoadData; override;
    function GetReportTitle: string; override;
  end;

var
  MonthlyOverviewReportForm: TMonthlyOverviewReportForm;

implementation

uses
  mdGrids,
  mormot.core.base,
  mormot.core.datetime,
  mormot.core.text,
  mormot.core.unicode,
  mdNumbers;

type
  TMDListItem = mdGrids.TMDListItem;

{$R *.dfm}

{ TMonthlyOverviewReportForm }

function TMonthlyOverviewReportForm.GetReportTitle: string;
begin
  Result := 'Monthly Overview Report';
end;

procedure TMonthlyOverviewReportForm.ConfigureColumns;
begin
  FResultGrid.AddColumn('Month', '--- September ---', taLeftJustify, True);
  FResultGrid.AddColumn('Invoices', '9999', taRightJustify);
  FResultGrid.AddColumn('Revenue', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Payments', SampleMoney, taRightJustify);
  FResultGrid.AddColumn('Open', SampleMoney, taRightJustify);
end;

procedure TMonthlyOverviewReportForm.LoadData;
var
  Items: TDtoMonthlyOverviewDynArray;
  Totals: TDtoMonthlyOverview;
  i: integer;
  ListItem: TMDListItem;
begin
  RgServices.ReportService.GetMonthlyOverviewReport(FFromDate, FToDate, Items, Totals);

  // Add monthly rows
  for i := 0 to High(Items) do
  begin
    ListItem := FResultGrid.Items.Add;
    ListItem.Caption := Utf8ToString(Items[i].MonthName);
    ListItem.SubItems.Add(IntToThousandString(Items[i].InvoiceCount));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].Revenue));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].PaymentsReceived));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].OpenAmount));
  end;

  // Add totals row
  ListItem := FResultGrid.Items.Add;
  ListItem.Caption := '--- ' + Utf8ToString(Totals.MonthName) + ' ---';
  ListItem.SubItems.Add(IntToThousandString(Totals.InvoiceCount));
  ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Totals.Revenue));
  ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Totals.PaymentsReceived));
  ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Totals.OpenAmount));
end;

end.
