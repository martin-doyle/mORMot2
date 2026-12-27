inherited OpenItemsReportForm: TOpenItemsReportForm
  Caption = 'Open Items Report'
  ClientHeight = 500
  ClientWidth = 800
  inherited FilterPanel: TPanel
    Width = 800
    Height = 60
    object LabelMinAmount: TLabel
      Left = 380
      Height = 17
      Top = 20
      Width = 73
      Caption = 'Min Amount:'
    end
    object EditMinAmount: TEdit
      Left = 465
      Height = 25
      Top = 17
      Width = 80
      TabOrder = 3
      Text = '0'
      OnExit = FilterEditExit
      OnKeyPress = FilterEditKeyPress
    end
  end
  inherited CloseButton: TButton
    Left = 704
    Top = 460
  end
end
