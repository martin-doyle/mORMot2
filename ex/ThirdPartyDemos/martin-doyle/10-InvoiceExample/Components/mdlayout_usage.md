# mdLayout - Adaptive Layout Manager

## Overview

The **mdLayout** framework provides a generic, reusable layout system for Lazarus/FPC and Delphi 7 applications that works across all platforms without using anchors or RAD-style constraints.

## Key Features

- **Relative Positioning**: Place controls relative to each other
- **Proportional Spacing**: Spacing adapts to control sizes and screen resolutions
- **Platform Abstraction**: Automatic platform-specific fixes (macOS button heights, transparency, etc.)
- **Type-Safe**: Compile-time checking of layout operations
- **Fluent API**: Optional builder pattern for readable code
- **Auto-Sizing**: Forms automatically size to their content

## Quick Start

### Basic Example

```pascal
uses
  mdLayout;

procedure TMyForm.FormShow(Sender: TObject);
var
  Layout: TLayoutHelper;
  Margins: TLayoutMargins;
begin
  // Create margins based on a base height (usually a label or button height)
  Margins := LayoutMargins(Button1.Height);
  Layout := TLayoutHelper.Create(Self, Margins);
  try
    // Apply platform fixes
    Layout.AdjustForPlatform;

    // Place controls
    Layout.Place(Label1, Edit1, ldRight, 0.5);  // Edit1 to the right of Label1
    Layout.Place(Label1, Label2, ldBelow, 0.5); // Label2 below Label1

    // Auto-size the form
    Layout.AutoSizeForm;
  finally
    Layout.Free;
  end;
end;
```

## Core Types

### TLayoutDirection

Defines the direction for relative placement:

- `ldRight` - Place to the right
- `ldBelow` - Place below
- `ldAbove` - Place above
- `ldLeft` - Place to the left

### TLayoutAlign

Alignment options for `AlignTo`:

- `laLeft`, `laCenter`, `laRight` - Horizontal alignment
- `laTop`, `laCenter`, `laBottom` - Vertical alignment

### TLayoutSpacing

Defines spacing between controls:

```pascal
// Proportional spacing (multiplied by reference height)
LayoutSpacingProportional(0.5)

// Fixed pixel spacing
LayoutSpacingFixed(10)
```

### TLayoutMargins

Form margins:

```pascal
// Auto-calculated margins
Margins := LayoutMargins(BaseHeight);

// Custom margins
Margins := LayoutMarginsCustom(10, 10, 20, 20, 15);
// Left, Top, Right, Bottom, Middle
```

## Widths from Texts

The ratio of text width to text height differs from font to font, so a multiple of the text height is no
width. These functions measure the longest text with the font of the form; frame, arrow and gaps are
shares of the text height. An `&` of a caption is not counted:

```pascal
LayoutTextWidth(Self, [Text1, Text2]);        // widest text
LayoutEditWidth(Self, [SampleCompany]);       // TEdit that shows the text
LayoutComboWidth(Self, PeriodCombo);          // widest item (set AutoSize := False for Cocoa)
LayoutCheckBoxWidth(Self, OpenCheckBox);
LayoutLabelWidth(Self, [LabelA, LabelB]);     // common width for the widest caption
Layout.FitButtons([SaveButton, CancelButton]);  // common width for the widest caption
EditDate.FittingWidth;                        // TDateEdit of mdDateEdit: date and format hint
```

Grid columns get their width from heading and sample text:

```pascal
Grid.AddColumn('Company', SampleCompany, taLeftJustify, True);  // True: takes the rest
Grid.AddColumn('Total', SampleMoney, taRightJustify);
Grid.Width := Grid.FitWidth;    // all headings and samples visible
Grid.FitColumns;                // after every change of the grid width
```

## Main Methods

### TLayoutHelper.Place

Place a control relative to another:

```pascal
// Simple placement with proportional spacing
Layout.Place(Reference, Target, ldBelow, 0.5);

// Placement with spacing object
Layout.Place(Reference, Target, ldRight, LayoutSpacingFixed(10));
```

### TLayoutHelper.PlaceColumn

Place multiple controls in a column:

```pascal
Layout.PlaceColumn(
  StartLabel,
  [Label2, Label3, Label4],
  LayoutSpacingProportional(0.5)
);
```

### TLayoutHelper.PlaceRow

Place multiple controls in a row:

```pascal
Layout.PlaceRow(
  StartButton,
  [OKButton, CancelButton, HelpButton],
  LayoutSpacingFixed(8)
);
```

### TLayoutHelper.PlaceSeparator

Place a separator (line/bevel) with asymmetric spacing - smaller space before, larger space after:

```pascal
// Place separator with default spacing (0.6 before, 1.5 after)
Layout.PlaceSeparator(LastLabel, SeparatorLine, FirstSystemLabel);

// Custom spacing
Layout.PlaceSeparator(LastLabel, SeparatorLine, FirstSystemLabel, 0.5, 2.0);
```

**Use Case**: Perfect for visual dividers in About dialogs, settings forms, or any UI where you want to separate sections with a line that has more breathing room after it than before it.

### TLayoutHelper.CalculateMaxWidth

Get maximum width from an array of controls:

```pascal
MaxWidth := Layout.CalculateMaxWidth([Label1, Label2, Label3]);
```

### TLayoutHelper.AutoSizeForm

Automatically resize form to fit content. The form never gets larger than the usable screen
(`MaxClientWidth`, `MaxClientHeight`); content that does not fit is reached with scroll bars. A form with
a grid reduces the rows first:

```pascal
Rows := ReportRows;
PlaceControls(Rows);
while (Rows > MinGridRows) and (Layout.ContentHeight > Layout.MaxClientHeight) do
begin
  Dec(Rows);
  PlaceControls(Rows);
end;
Layout.AutoSizeForm;
```

```pascal
// Auto-size with optional minimums
Layout.AutoSizeForm(400, 300);  // Min 400x300
Layout.AutoSizeForm;             // No minimums
```

### TLayoutHelper.AdjustForPlatform

Apply platform-specific fixes:

```pascal
Layout.AdjustForPlatform;  // Fixes macOS button heights, image transparency, etc.
```

## Advanced Examples

### Form with Label/Edit Pairs

```pascal
procedure TDataForm.FormShow(Sender: TObject);
var
  Layout: TLayoutHelper;
  Margins: TLayoutMargins;
  RowTop: Integer;
begin
  Margins := LayoutMargins(EditName.Height);
  Layout := TLayoutHelper.Create(Self, Margins);
  try
    Layout.AdjustForPlatform;

    // First row
    LabelName.SetBounds(Margins.Left, Margins.Top, LabelName.Width, LabelName.Height);
    Layout.Place(LabelName, EditName, ldRight, LayoutSpacingFixed(10));

    // Second row
    Layout.Place(LabelName, LabelEmail, ldBelow, 1.0);
    Layout.Place(LabelEmail, EditEmail, ldRight, LayoutSpacingFixed(10));

    // Button row
    Layout.AutoSizeForm;
    OKButton.SetBounds(
      ClientWidth - Margins.Right - OKButton.Width,
      ClientHeight - Margins.Bottom - OKButton.Height,
      OKButton.Width, OKButton.Height
    );
    Layout.Place(OKButton, CancelButton, ldLeft, LayoutSpacingFixed(8));

  finally
    Layout.Free;
  end;
end;
```

### Using the Fluent API

```pascal
procedure TDialogForm.FormShow(Sender: TObject);
var
  Layout: TLayoutHelper;
  Builder: TLayoutBuilder;
  Margins: TLayoutMargins;
begin
  Margins := LayoutMargins(16);
  Layout := TLayoutHelper.Create(Self, Margins);
  try
    Layout.AdjustForPlatform;

    // Set initial position
    Label1.SetBounds(Margins.Left, Margins.Top, Label1.Width, Label1.Height);

    // Use builder for chain of placements
    Builder := TLayoutBuilder.Create(Layout, Label1);
    try
      Builder
        .Below(0.5).Add(Label2)
        .Below(0.5).Add(Label3)
        .Below(2.0).Add(ButtonOK)  // Larger gap before button
        .Done;
    finally
      Builder.Free;
    end;

    Layout.AutoSizeForm;
  finally
    Layout.Free;
  end;
end;
```

### Grid Layout

```pascal
procedure TGridForm.ArrangeInGrid;
var
  Layout: TLayoutHelper;
  Margins: TLayoutMargins;
  Row, Col: Integer;
  CellWidth, CellHeight: Integer;
  CurrentControl: TControl;
begin
  Margins := LayoutMargins(20);
  Layout := TLayoutHelper.Create(Self, Margins);
  try
    Layout.AdjustForPlatform;

    CellWidth := 100;
    CellHeight := 30;

    for Row := 0 to 2 do
      for Col := 0 to 2 do
      begin
        CurrentControl := GridControls[Row * 3 + Col];
        CurrentControl.SetBounds(
          Margins.Left + Col * (CellWidth + 10),
          Margins.Top + Row * (CellHeight + 10),
          CellWidth,
          CellHeight
        );
      end;

    Layout.AutoSizeForm;
  finally
    Layout.Free;
  end;
end;
```

## Platform-Specific Behavior

The framework automatically handles platform differences:

### macOS (DARWIN)
- Button heights adjusted to 22 pixels
- Image transparency disabled (transparency issues on macOS)

### Windows/Linux
- Standard control heights preserved
- No special adjustments needed

## Best Practices

1. **Always call AdjustForPlatform early** in FormShow
2. **Take widths from texts**, never from pixels or multiples of the text height
3. **Take gaps and margins from the text height**. Proportional spacing is a share of the height of the
   reference control: below a grid use `LayoutSpacingFixed(Round(0.5 * LabelHeight))`
4. **Set `AutoSize := False`** for combo boxes: Cocoa shrinks them otherwise
5. **Call AutoSizeForm** after placing all controls
6. **Free the Layout helper** in try/finally block

## Migration from Old Code

### Before (using custom Place function):

```pascal
procedure Place(const AReference, AComponent: TControl;
  ADirection: TDirection; ADistance: single);
var
  Left, Top: integer;
begin
  if ADirection = dirRight then
  begin
    Left := AReference.Left + AReference.Width + (round(ADistance * AReference.Height));
    Top := AReference.Top;
  end
  else if ADirection = dirBelow then
  begin
    Left := AReference.Left;
    Top := AReference.Top + AReference.Height + (round(ADistance * AReference.Height));
  end;
  AComponent.SetBounds(Left, Top, AComponent.Width, AComponent.Height);
end;
```

### After (using mdLayout):

```pascal
uses mdLayout;

var
  Layout: TLayoutHelper;
begin
  Layout := TLayoutHelper.Create(Self, LayoutMargins(16));
  try
    Layout.Place(Reference, Component, ldRight, 0.5);
    Layout.Place(Reference, Component, ldBelow, 0.5);
  finally
    Layout.Free;
  end;
end;
```

## Panel-Free Forms

**Do not use `TPanel` as a layout container in edit or dialog forms.**

Panels assign child controls coordinates *relative to the panel*, which conflicts with
`TLayoutHelper` calculating absolute positions on the form. Panels with `Align` properties
also claim space from the form client area before `AutoSizeForm` runs, distorting the result.

### When panels are NOT acceptable

- Wrapping input fields (`HeaderPanel`, `FooterPanel`, ...)
- Wrapping action buttons (`ButtonPanel`)
- Wrapping summary/totals labels (`TotalsPanel`)
- Nested toolbar panels inside content panels

### When panels ARE acceptable

- Visual groupbox alternative with a visible border (`BevelOuter <> bvNone`) around a
  static-size group of read-only fields
- Status bars or toolbars in the **main window** (`rgMain`) only — not in dialogs

### Resizable forms (FormResize)

Only for list forms (child windows in the main window workspace, sized by the main window).
Modal dialogs are `bsDialog` without `OnResize` and size themselves with `AutoSizeForm`;
a grid in a dialog gets its height from `TMDListGrid.RowsHeight(ARows)`.
Such a dialog overrides `PlaceRows(ARows)` and calls `FitRows(ARows, AMinRows)`, which shows fewer
rows on a low screen and ends with `AutoSizeForm`.

For list forms, extract layout code into a dedicated `SetupLayout` procedure and call it
from both `FormShow` and `FormResize`:

```pascal
procedure TMyResizableForm.SetupLayout;
var
  LabelH: Integer;
begin
  // Text height, not LabelFoo.Height: PrepareLabel changes the label height,
  // a second call would start from a larger base
  LabelH := Canvas.TextHeight('Ag');
  InitLayout(LabelH, EditFoo.Height, LayoutLabelWidth(Self, [LabelFoo]),
    LayoutEditWidth(Self, [SampleCompany]));

  // Place header controls
  LabelFoo.SetBounds(Layout.Margins.Left, Layout.Margins.Top, ...);
  Layout.Place(LabelFoo, EditFoo, ldRight, 1.0);
  // ...

  // Place footer controls relative to ClientHeight
  SaveButton.SetBounds(
    ClientWidth  - Layout.Margins.Right  - SaveButton.Width,
    ClientHeight - Layout.Margins.Bottom - SaveButton.Height,
    SaveButton.Width, SaveButton.Height);

  // Stretch middle control (grid, memo, ...) to fill remaining space
  Grid.SetBounds(
    Layout.Margins.Left,
    HeaderBottom,
    ClientWidth - Layout.Margins.Left - Layout.Margins.Right,
    FooterTop - HeaderBottom);
end;

procedure TMyResizableForm.FormShow(Sender: TObject);
begin
  SetupLayout;
end;

procedure TMyResizableForm.FormResize(Sender: TObject);
begin
  if Layout <> nil then
    SetupLayout;
end;
```

> `Layout` is the `TLayoutHelper` field provided by `TMDChildForm`. It is `nil` before
> `FormShow`, so the nil-check in `FormResize` prevents premature calls.

## See Also

- [rgAbout.pas](../rgabout.pas) - Real-world example of mdLayout usage
- [mdForms.pas](mdforms.pas) - Related form utilities
