{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgLogin.pas

  Last modified
    Date : 28.12.2026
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
unit rgLogin;

interface

{$I mormot.defines.inc}

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Menus,
  MdForms, mdLayout;

type

  { TLoginForm }

  TLoginForm = class(TMDChildForm)
    LabelUser: TLabel;
    LabelPassword: TLabel;
    EditUser: TEdit;
    EditPassword: TEdit;
    LoginButton: TButton;
    CancelButton: TButton;
    procedure FormShow(Sender: TObject);
    procedure LoginButtonClick(Sender: TObject);
  private
    procedure SetupLayout;
  public
    function GetFormMenu: TMainMenu; override;
  end;

{ ConnectServices: create the global RgServices, after a login in service mode;
  false if the user gave up }
function ConnectServices: boolean;

implementation

uses
  mormot.core.base,
  mormot.core.unicode,
  rgClient,
  rgConst;

{$R *.dfm}

function ConnectServices: boolean;
var
  LoginForm: TLoginForm;
begin
  Result := True;
  if RunMode = rmLocal then
  begin
    RgServices := TRgServiceClient.CreateLocal;
    Exit;
  end;
  RgServices := TRgServiceClient.CreateService;
  LoginForm := TLoginForm.Create(nil);
  try
    Result := LoginForm.ShowModal = mrOk;
  finally
    LoginForm.Free;
  end;
end;

{ TLoginForm }

procedure TLoginForm.FormShow(Sender: TObject);
begin
  SetupLayout;
end;

procedure TLoginForm.SetupLayout;
begin
  InitLayout(Canvas.TextHeight('Ag'), EditUser.Height,
    LayoutLabelWidth(Self, [LabelUser, LabelPassword]),
    LayoutEditWidth(Self, [SampleUserName]));

  PrepareLabelEdit(LabelUser, EditUser);
  PrepareLabelEdit(LabelPassword, EditPassword);

  LabelUser.SetBounds(Layout.Margins.Left, Layout.Margins.Top,
    LabelWidth, EditHeight);
  Layout.PlaceRight(LabelUser, EditUser, 1.0);
  Layout.PlaceBelow(LabelUser, LabelPassword, 0.5);
  Layout.PlaceRight(LabelPassword, EditPassword, 1.0);

  Layout.FitButtons([LoginButton, CancelButton]);
  Layout.PlaceBelowRight(EditPassword, CancelButton, 1.0);
  Layout.PlaceLeft(CancelButton, LoginButton, 0.5);

  Layout.AutoSizeForm;
end;

procedure TLoginForm.LoginButtonClick(Sender: TObject);
var
  UserName: RawUtf8;
begin
  UserName := TrimU(StringToUtf8(EditUser.Text));
  if UserName = '' then
  begin
    EditUser.SetFocus;
    Exit;
  end;
  case RgServices.Login(HttpHost, HttpPort, UserName,
      StringToUtf8(EditPassword.Text)) of
    lrSuccess:
      ModalResult := mrOk;
    lrDenied:
    begin
      ShowMessage(mErrorLogin);
      EditPassword.SetFocus;
      EditPassword.SelectAll;
    end;
    lrNoServer:
      ShowMessage(Format(mErrorNoServer, [HttpHost, HttpPort]));
    lrUntrusted:
      ShowMessage(Format(mErrorUntrusted, [HttpHost, HttpPort]));
  end;
end;

function TLoginForm.GetFormMenu: TMainMenu;
begin
  Result := nil;
end;

end.
