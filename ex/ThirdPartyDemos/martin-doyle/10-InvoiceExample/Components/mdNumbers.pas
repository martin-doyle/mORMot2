{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : mdComponents

  Module : mdNumbers.pas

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
unit mdNumbers;

{$I mormot.defines.inc}

interface

const
  FMT_CURR_DISPLAY = '#,##0.00';    // currency in grids/labels
  FMT_CURR_EDIT    = '0.00';        // currency in edit fields
  FMT_QTY_DISPLAY  = '#,##0.##';    // quantity in grids/labels
  FMT_QTY_EDIT     = '0.##';        // quantity in edit fields

procedure FilterNumericKey(var Key: char; AllowNegative: Boolean = True);

{ TryStrToMoney: amount in the format of FormatSettings, at most two decimals.
  Thousand separators count only in groups of three and with decimals }
function TryStrToMoney(const S: string; out Value: currency): Boolean;

{ TryStrToQuantity: same rule, any number of decimals }
function TryStrToQuantity(const S: string; out Value: Double): Boolean;

{ SampleMoney: the longest amount to show, for column and field widths }
function SampleMoney: string;

implementation

uses
  SysUtils,
  mdDates; // FormatSettings of Delphi 7

procedure FilterNumericKey(var Key: char; AllowNegative: Boolean);
begin
  if AllowNegative then
  begin
    if not (Key in ['0'..'9', ',', '.', '-', #8, #13]) then
      Key := #0;
  end
  else
  begin
    if not (Key in ['0'..'9', ',', '.', #8, #13]) then
      Key := #0;
  end;
end;


{ PlainNumber: S without thousand separators if it is written in the format of
  FormatSettings; '' if not }
function PlainNumber(const S: string; AMaxDecimals: Integer): string;
var
  Text: string;
  i, First, DecPos, Digits: Integer;
  Grouped: Boolean;
begin
  Result := '';
  Text := Trim(S);
  First := 1;
  if (Text <> '') and (Text[1] = '-') then
    First := 2;
  DecPos := Pos(FormatSettings.DecimalSeparator, Text);
  if DecPos = 0 then
    DecPos := Length(Text) + 1
  else if (DecPos = Length(Text)) or (Length(Text) - DecPos > AMaxDecimals) then
    Exit;
  Grouped := False;
  Digits := 0;
  for i := First to Length(Text) do
    if Text[i] in ['0'..'9'] then
      Inc(Digits)
    else if (i < DecPos) and (Text[i] = FormatSettings.ThousandSeparator) then
    begin
      // one to three digits first, then groups of three
      if (Digits = 0) or (Digits > 3) or (Grouped and (Digits <> 3)) then
        Exit;
      Grouped := True;
      Digits := 0;
    end
    else if i = DecPos then
    begin
      if (Digits = 0) or (Grouped and (Digits <> 3)) then
        Exit;
      Digits := 0;
    end
    else
      Exit;
  // without decimals a separator could be meant as the decimal one
  if (Digits = 0) or (Grouped and (DecPos > Length(Text))) then
    Exit;
  Result := Text;
  if Grouped then
    Result := StringReplace(Text, FormatSettings.ThousandSeparator, '',
      [rfReplaceAll]);
end;

function SampleMoney: string;
begin
  Result := FormatCurr(FMT_CURR_DISPLAY, 9999999.99);
end;

function TryStrToMoney(const S: string; out Value: currency): Boolean;
begin
  Value := 0;
  Result := TryStrToCurr(PlainNumber(S, 2), Value);
end;

function TryStrToQuantity(const S: string; out Value: Double): Boolean;
begin
  Value := 0;
  Result := TryStrToFloat(PlainNumber(S, MaxInt), Value);
end;

end.
