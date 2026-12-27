{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgReportPayments.pas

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
unit rgReportPayments;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, rgReportBase, rgClient, rgDtoTypes;

type

  { TPaymentReceiptsReportForm }

  TPaymentReceiptsReportForm = class(TReportBaseForm)
  protected
    procedure ConfigureColumns; override;
    procedure LoadData; override;
    function GetReportTitle: string; override;
  end;

var
  PaymentReceiptsReportForm: TPaymentReceiptsReportForm;

implementation

uses
  mdGrids,
  mormot.core.base,
  mormot.core.text,
  mormot.core.unicode,
  mdDates,
  mdNumbers,
  rgConst;

type
  TMDListItem = mdGrids.TMDListItem;

{$R *.dfm}

{ TPaymentReceiptsReportForm }

function TPaymentReceiptsReportForm.GetReportTitle: string;
begin
  Result := 'Payment Receipts Report';
end;

procedure TPaymentReceiptsReportForm.ConfigureColumns;
begin
  FResultGrid.AddColumn('Date', SampleDate);
  FResultGrid.AddColumn('Customer', SampleCompany, taLeftJustify, True);
  FResultGrid.AddColumn('Invoice No', SampleOrderNo);
  FResultGrid.AddColumn('Amount Paid', SampleMoney, taRightJustify);
end;

procedure TPaymentReceiptsReportForm.LoadData;
var
  Items: TDtoPaymentReceiptDynArray;
  i: integer;
  ListItem: TMDListItem;
begin
  RgServices.ReportService.GetPaymentReceiptsReport(FFromDate, FToDate, Items);

  for i := 0 to High(Items) do
  begin
    ListItem := FResultGrid.Items.Add;
    ListItem.Caption := AppDateToStr(Items[i].PaymentDate);
    ListItem.SubItems.Add(Utf8ToString(Items[i].Company));
    ListItem.SubItems.Add(Utf8ToString(Items[i].OrderNo));
    ListItem.SubItems.Add(FormatCurr(FMT_CURR_DISPLAY, Items[i].AmountPaid));
    ListItem.Data := Pointer(PtrInt(Items[i].OrderID));
  end;
end;

end.
