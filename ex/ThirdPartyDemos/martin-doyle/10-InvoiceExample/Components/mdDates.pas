{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : mdComponents

  Module : mdDates.pas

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
unit mdDates;

{$I mormot.defines.inc}

interface

uses
  SysUtils;

type
  { TDatePeriod: periods offered in filters }
  TDatePeriod = (dpAll, dpLast12Months, dpThisMonth, dpLastMonth, dpThisYear,
    dpLastYear, dpCustom);

{ Date formatting helpers - use system locale, never hardcoded formats }
{ AppDateToStr: empty for 0, i.e. no date }
function AppDateToStr(const ADate: TDateTime): string;
{ AppTryStrToDate: date written with separators; without a year the current one.
  The separator of the system format means the order of the system, otherwise
  point = d.m.y, slash = m/d/y, hyphen = y-m-d }
function AppTryStrToDate(const AText: string; out ADate: TDateTime): Boolean;
{ AppTryStrToOptionalDate: 0 for an empty text }
function AppTryStrToOptionalDate(const AText: string; out ADate: TDateTime): Boolean;
function AppDateFormatHint: string;
{ SampleDate: a date with two digits for day and month, for column and field
  widths }
function SampleDate: string;
{ PeriodDates: first and last day of APeriod, seen from AToday; false for
  dpCustom, whose days the user enters. 0 = no limit, both days of dpAll }
function PeriodDates(APeriod: TDatePeriod; const AToday: TDateTime;
  out AFrom, ATo: TDateTime): Boolean;

{$IFNDEF FPC}
{$IF CompilerVersion < 22}
{ FormatSettings: of the system locale, as in SysUtils of later versions }
function FormatSettings: TFormatSettings;
{$IFEND}
{$ENDIF}

implementation

{$IFNDEF FPC}
{$IF CompilerVersion < 22}
// before Delphi XE the settings are global variables of SysUtils
function FormatSettings: TFormatSettings;
begin
  GetLocaleFormatSettings(0, Result);
end;
{$IFEND}
{$ENDIF}

const
  MinYear = 1900;   // an earlier year is a typing error

function AppDateToStr(const ADate: TDateTime): string;
begin
  if ADate = 0 then
    Result := ''
  else
    Result := SysUtils.DateToStr(ADate);
end;

{ DateOrder: order of day, month and year for ASeparator, e.g. 'dmy' }
function DateOrder(ASeparator: Char): string;
var
  Fmt: string;
  i: Integer;
begin
  if ASeparator = FormatSettings.DateSeparator then
  begin
    Result := '';
    Fmt := LowerCase(FormatSettings.ShortDateFormat);
    for i := 1 to Length(Fmt) do
      if (Fmt[i] in ['d', 'm', 'y']) and (Pos(Fmt[i], Result) = 0) then
        Result := Result + Fmt[i];
  end
  else if ASeparator = '.' then
    Result := 'dmy'
  else if ASeparator = '/' then
    Result := 'mdy'
  else
    Result := 'ymd';
end;

function AppTryStrToDate(const AText: string; out ADate: TDateTime): Boolean;
var
  Text, Order: string;
  Separator: Char;
  Parts: array[0..2] of string;
  i, Last, Y, M, D: Integer;
begin
  Result := False;
  ADate := 0;
  Text := Trim(AText);
  Separator := #0;
  Last := 0;
  for i := 1 to Length(Text) do
    if Text[i] in ['0'..'9'] then
      Parts[Last] := Parts[Last] + Text[i]
    else if (Text[i] in ['.', '/', '-']) and (Parts[Last] <> '') and
            (Last < 2) and ((Last = 0) or (Text[i] = Separator)) then
    begin
      Separator := Text[i];
      Inc(Last);
    end
    else
      Exit;
  // '31.12.': the point after the month belongs to a date without year
  if (Last = 2) and (Parts[2] = '') and (Separator = '.') then
    Dec(Last);
  if (Last = 0) or (Parts[Last] = '') then
    Exit;
  Order := DateOrder(Separator);
  if Last = 1 then
    Delete(Order, Pos('y', Order), 1);
  if Length(Order) <> Last + 1 then
    Exit;
  Y := CurrentYear;
  M := 0;
  D := 0;
  for i := 0 to Last do
    if Order[i + 1] = 'y' then
    begin
      if not (Length(Parts[i]) in [2, 4]) then
        Exit;
      Y := StrToInt(Parts[i]);
      if Length(Parts[i]) = 2 then
        Inc(Y, 2000);
    end
    else if Length(Parts[i]) > 2 then
      Exit
    else if Order[i + 1] = 'm' then
      M := StrToInt(Parts[i])
    else
      D := StrToInt(Parts[i]);
  Result := (Y >= MinYear) and TryEncodeDate(Y, M, D, ADate);
end;

function AppTryStrToOptionalDate(const AText: string; out ADate: TDateTime): Boolean;
begin
  Result := AppTryStrToDate(AText, ADate) or (Trim(AText) = '');
end;

function AppDateFormatHint: string;
begin
  Result := FormatSettings.ShortDateFormat;
end;

function SampleDate: string;
begin
  Result := AppDateToStr(EncodeDate(2000, 12, 28));
end;

function PeriodDates(APeriod: TDatePeriod; const AToday: TDateTime;
  out AFrom, ATo: TDateTime): Boolean;
var
  Y, M, D: Word;
begin
  Result := APeriod <> dpCustom;
  AFrom := 0;
  ATo := Trunc(AToday);
  DecodeDate(AToday, Y, M, D);
  case APeriod of
    dpAll:
      ATo := 0;
    dpLast12Months:
      AFrom := EncodeDate(Y - 1, M, 1);
    dpThisMonth:
      AFrom := EncodeDate(Y, M, 1);
    dpLastMonth:
    begin
      ATo := EncodeDate(Y, M, 1) - 1;
      DecodeDate(ATo, Y, M, D);
      AFrom := EncodeDate(Y, M, 1);
    end;
    dpThisYear:
      AFrom := EncodeDate(Y, 1, 1);
    dpLastYear:
    begin
      AFrom := EncodeDate(Y - 1, 1, 1);
      ATo := EncodeDate(Y - 1, 12, 31);
    end;
  end;
end;

end.
