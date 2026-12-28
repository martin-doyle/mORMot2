object LoginForm: TLoginForm
  Left = 400
  Height = 130
  Top = 250
  Width = 300
  BorderStyle = bsDialog
  Caption = 'Rechnung - Login'
  ClientHeight = 130
  ClientWidth = 300
  Color = clBtnFace
  Font.Color = clWindowText
  Position = poDesktopCenter
  OnShow = FormShow
  object LabelUser: TLabel
    Left = 16
    Height = 18
    Top = 20
    Width = 35
    Caption = 'User:'
  end
  object LabelPassword: TLabel
    Left = 16
    Height = 18
    Top = 52
    Width = 68
    Caption = 'Password:'
  end
  object EditUser: TEdit
    Left = 100
    Height = 26
    Top = 16
    Width = 150
    TabOrder = 0
  end
  object EditPassword: TEdit
    Left = 100
    Height = 26
    Top = 48
    Width = 150
    PasswordChar = '*'
    TabOrder = 1
  end
  object LoginButton: TButton
    Left = 94
    Height = 25
    Top = 90
    Width = 75
    Caption = '&Login'
    Default = True
    TabOrder = 2
    OnClick = LoginButtonClick
  end
  object CancelButton: TButton
    Left = 175
    Height = 25
    Top = 90
    Width = 75
    Cancel = True
    Caption = '&Cancel'
    ModalResult = 2
    TabOrder = 3
  end
end
