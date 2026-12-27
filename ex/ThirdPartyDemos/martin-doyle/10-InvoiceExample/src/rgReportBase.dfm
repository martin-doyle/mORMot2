object ReportBaseForm: TReportBaseForm
  Left = 400
  Height = 500
  Top = 200
  Width = 700
  BorderStyle = bsDialog
  Caption = 'Report'
  ClientHeight = 500
  ClientWidth = 700
  Position = poMainFormCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnShow = FormShow
  object FilterPanel: TPanel
    Left = 0
    Height = 50
    Top = 0
    Width = 700
    BevelOuter = bvNone
    TabOrder = 0
    object LabelFromDate: TLabel
      Left = 140
      Height = 17
      Top = 20
      Width = 30
      Caption = 'From:'
    end
    object LabelToDate: TLabel
      Left = 290
      Height = 17
      Top = 20
      Width = 20
      Caption = 'To:'
    end
    object PeriodCombo: TComboBox
      Left = 16
      Height = 25
      Top = 17
      Width = 110
      Style = csDropDownList
      ItemHeight = 0
      TabOrder = 0
      OnChange = PeriodComboChange
    end
    object EditFromDate: TEdit
      Left = 180
      Height = 25
      Top = 17
      Width = 100
      TabOrder = 1
      OnChange = PeriodEditChange
      OnExit = FilterEditExit
      OnKeyPress = FilterEditKeyPress
    end
    object EditToDate: TEdit
      Left = 320
      Height = 25
      Top = 17
      Width = 100
      TabOrder = 2
      OnChange = PeriodEditChange
      OnExit = FilterEditExit
      OnKeyPress = FilterEditKeyPress
    end
  end
  object CloseButton: TButton
    Left = 604
    Height = 28
    Top = 460
    Width = 80
    Caption = '&Close'
    TabOrder = 1
    OnClick = CloseButtonClick
  end
end
