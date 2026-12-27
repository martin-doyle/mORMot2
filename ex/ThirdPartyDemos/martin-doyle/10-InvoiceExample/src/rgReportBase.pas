{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgReportBase.pas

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
unit rgReportBase;

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Menus, MdForms, mdLayout, mdGrids, mdDates;

type

  { TReportBaseForm }

  TReportBaseForm = class(TMDDBModeForm)
    FilterPanel: TPanel;
    PeriodCombo: TComboBox;
    LabelFromDate: TLabel;
    EditFromDate: TEdit;
    LabelToDate: TLabel;
    EditToDate: TEdit;
    CloseButton: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure CloseButtonClick(Sender: TObject);
    procedure PeriodComboChange(Sender: TObject);
    procedure PeriodEditChange(Sender: TObject);
    procedure FilterEditExit(Sender: TObject);
    procedure FilterEditKeyPress(Sender: TObject; var Key: char);
  private
    FLoadedFilter: string;
    FSettingPeriod: Boolean;  // the program sets the dates, not the user
    procedure SetPeriod(APeriod: TDatePeriod);
    { RefreshReport: loads the data if all filters are valid }
    procedure RefreshReport(AShowError: Boolean);
  protected
    FFromDate: TDateTime;
    FToDate: TDateTime;
    FResultGrid: TMDListGrid;
    { PlaceFilters: sets the widths of the edits and calls PlaceFilterRow }
    procedure PlaceFilters; virtual;
    { FilterText: the texts of all filters; a changed one reloads the data }
    function FilterText: string; virtual;
    { ReadFilters: values of all filters, false if one is invalid; FFromDate
      and FToDate are 0 without a limit }
    function ReadFilters(AShowError: Boolean): Boolean; virtual;
    { FilterError: shows the message and focuses the field if AShowError }
    procedure FilterError(AShowError: Boolean; AEdit: TEdit; const AMessage: string);
    { PlaceFilterRow: one row in FilterPanel; labels, combos and buttons get
      the width of their texts }
    procedure PlaceFilterRow(const AControls: array of TControl);
    procedure ConfigureColumns; virtual; abstract;
    procedure LoadData; virtual; abstract;
    function GetReportTitle: string; virtual; abstract;
  public
    function GetFormMenu: TMainMenu; override;
    procedure PlaceRows(ARows: Integer); override;
    function ShowReport: Boolean;
  end;

var
  ReportBaseForm: TReportBaseForm;

implementation

uses
  Math,
  rgConst;

{$R *.dfm}

function PeriodCaption(APeriod: TDatePeriod): string;
begin
  case APeriod of
    dpAll:          Result := mPeriodAll;
    dpLast12Months: Result := mPeriodLast12Months;
    dpThisMonth:    Result := mPeriodThisMonth;
    dpLastMonth:    Result := mPeriodLastMonth;
    dpThisYear:     Result := mPeriodThisYear;
    dpLastYear:     Result := mPeriodLastYear;
  else
    Result := mPeriodCustom;
  end;
end;

{ TReportBaseForm }

procedure TReportBaseForm.FormCreate(Sender: TObject);
var
  Period: TDatePeriod;
begin
  Caption := GetReportTitle;

  // Create result grid dynamically (BUG-004 fix pattern)
  FResultGrid := TMDListGrid.Create(Self);
  FResultGrid.Parent := Self;
  FResultGrid.RowSelect := True;

  ConfigureColumns;

  // the ItemIndex is the ordinal value of TDatePeriod
  for Period := Low(TDatePeriod) to High(TDatePeriod) do
    PeriodCombo.Items.Add(PeriodCaption(Period));
  PeriodCombo.ItemIndex := Ord(dpAll);
  SetPeriod(dpAll);
end;

procedure TReportBaseForm.SetPeriod(APeriod: TDatePeriod);
var
  FromDate, ToDate: TDateTime;
begin
  if not PeriodDates(APeriod, Date, FromDate, ToDate) then
    Exit;
  FSettingPeriod := True;
  try
    EditFromDate.Text := AppDateToStr(FromDate);
    EditToDate.Text := AppDateToStr(ToDate);
  finally
    FSettingPeriod := False;
  end;
end;

procedure TReportBaseForm.PeriodComboChange(Sender: TObject);
begin
  SetPeriod(TDatePeriod(PeriodCombo.ItemIndex));
  FilterEditExit(Sender);
end;

procedure TReportBaseForm.PeriodEditChange(Sender: TObject);
begin
  DateEditChange(Sender);
  if not FSettingPeriod then
    PeriodCombo.ItemIndex := Ord(dpCustom);
end;

procedure TReportBaseForm.FilterEditExit(Sender: TObject);
begin
  // no message for an invalid value: leaving the field must not block Close
  if FilterText <> FLoadedFilter then
    RefreshReport({ashowerror=}False);
end;

procedure TReportBaseForm.FilterEditKeyPress(Sender: TObject; var Key: char);
begin
  if Key = #13 then
  begin
    Key := #0;
    RefreshReport({ashowerror=}True);
  end;
end;

procedure TReportBaseForm.PlaceFilters;
begin
  EditFromDate.Width := LayoutEditWidth(Self, [SampleDate]);
  EditToDate.Width := EditFromDate.Width;
  PlaceFilterRow([PeriodCombo, LabelFromDate, EditFromDate, LabelToDate,
    EditToDate]);
end;

function TReportBaseForm.FilterText: string;
begin
  Result := EditFromDate.Text + #10 + EditToDate.Text;
end;

procedure TReportBaseForm.FilterError(AShowError: Boolean; AEdit: TEdit;
  const AMessage: string);
begin
  if not AShowError then
    Exit;
  ShowMessage(AMessage);
  AEdit.SetFocus;
end;

function TReportBaseForm.ReadFilters(AShowError: Boolean): Boolean;

  function ReadDate(AEdit: TEdit; out ADate: TDateTime): Boolean;
  begin
    Result := AppTryStrToOptionalDate(AEdit.Text, ADate);
    if not Result then
      FilterError(AShowError, AEdit, Format(mErrorInvalidDate, [AppDateFormatHint]));
  end;

begin
  Result := ReadDate(EditFromDate, FFromDate) and ReadDate(EditToDate, FToDate);
  if Result and (FToDate > 0) and (FFromDate > FToDate) then
  begin
    Result := False;
    FilterError(AShowError, EditFromDate, mErrorPeriodOrder);
  end;
end;

procedure TReportBaseForm.FormShow(Sender: TObject);
begin
  InitLayout(Canvas.TextHeight('Ag'), CloseButton.Height, 0, 0);
  PlaceFilters;
  Layout.FitButtons([CloseButton]);
  FitRows(ReportRows, MinGridRows);
end;

procedure TReportBaseForm.FormDestroy(Sender: TObject);
begin
  // Grid is freed automatically as child component
end;

procedure TReportBaseForm.PlaceFilterRow(const AControls: array of TControl);
var
  i, X, W, H, RowHeight: Integer;
  C: TControl;
begin
  // edits and combos have their own height: center all in one row
  RowHeight := 0;
  for i := Low(AControls) to High(AControls) do
    if not (AControls[i] is TLabel) then
      RowHeight := Max(RowHeight, AControls[i].Height);
  X := Layout.Margins.Left;
  for i := Low(AControls) to High(AControls) do
  begin
    C := AControls[i];
    W := C.Width;
    H := C.Height;
    if C is TLabel then
    begin
      TLabel(C).AutoSize := False;
      TLabel(C).Layout := tlCenter;
      W := LayoutLabelWidth(Self, [TLabel(C)]);
      H := RowHeight;
    end
    else if C is TComboBox then
      W := LayoutComboWidth(Self, TComboBox(C))
    else if C is TButton then
      W := LayoutButtonWidth(Self, [TButton(C)]);
    C.SetBounds(X, Layout.Margins.Top + (RowHeight - H) div 2, W, H);
    Inc(X, W + LabelHeight);
  end;
  FilterPanel.SetBounds(0, 0, X - LabelHeight, Layout.Margins.Top + RowHeight);
end;

procedure TReportBaseForm.PlaceRows(ARows: Integer);
begin
  // as wide as its columns, at least as the filters
  FResultGrid.SetBounds(Layout.Margins.Left, FilterPanel.Height + LabelHeight,
    Min(Max(FResultGrid.FitWidth, FilterPanel.Width - Layout.Margins.Left),
      Layout.MaxClientWidth - Layout.Margins.Left - Layout.Margins.Right),
    FResultGrid.RowsHeight(ARows));
  FResultGrid.FitColumns;
  Layout.Place(FResultGrid, CloseButton, ldBelow,
    LayoutSpacingFixed(Layout.Margins.Bottom));
  CloseButton.Left := FResultGrid.Left + FResultGrid.Width - CloseButton.Width;
end;

procedure TReportBaseForm.CloseButtonClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TReportBaseForm.RefreshReport(AShowError: Boolean);
begin
  if not ReadFilters(AShowError) then
    Exit;
  FLoadedFilter := FilterText;
  FResultGrid.Items.BeginUpdate;
  try
    FResultGrid.Items.Clear;
    LoadData;
  finally
    FResultGrid.Items.EndUpdate;
  end;
end;

function TReportBaseForm.ShowReport: Boolean;
begin
  RefreshReport({ashowerror=}True);
  Result := ShowModal = mrCancel;
end;

function TReportBaseForm.GetFormMenu: TMainMenu;
begin
  Result := nil;
end;

end.
