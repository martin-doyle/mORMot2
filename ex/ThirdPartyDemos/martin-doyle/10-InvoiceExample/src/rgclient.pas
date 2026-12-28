{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgClient.pas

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
unit rgClient;

interface

{$I mormot.defines.inc}

uses
  SysUtils,
  mormot.core.base,
  mormot.core.os,
  mormot.core.interfaces,
  mormot.core.text,
  mormot.core.unicode,
  mormot.crypt.factory,
  mormot.crypt.x509,
  mormot.net.sock,
  mormot.net.client,
  mormot.orm.core, mormot.rest.core, mormot.soa.core,
  mormot.rest.http.client,
  rgData, rgServiceInterfaces, rgServer;

type

  TRgLoginResult = (lrSuccess, lrDenied, lrNoServer, lrUntrusted);

  ERgUntrustedServer = class(ESynException);

  { TRgHttpSocket: accepts only a server certificate signed by CaFileName }

  TRgHttpSocket = class(THttpClientSocket)
  private
    function CertificateError: RawUtf8;
  public
    { OpenBind: called for each connection, before anything is sent }
    procedure OpenBind(const aServer, aPort: RawUtf8; doBind: boolean;
      aTLS: boolean = false; aLayer: TNetLayer = nlTcp;
      aSock: TNetSocket = NO_SOCKET; aReusePort: boolean = false); override;
  end;

  { TRgHttpClient }

  TRgHttpClient = class(TRestHttpClientSocket)
  protected
    procedure InternalOpen; override;
  end;

  { TRgServiceClient }

  TRgServiceClient = class(TObject)
  private
    fModel: TOrmModel;
    fServer: TRgServer;
    fHttpClient: TRestHttpClientSocket;
    fCustomerService: IRgCustomerService;
    fInvoiceService: IRgInvoiceService;
    fPaymentService: IRgPaymentService;
    fStatisticsService: IRgStatisticsService;
    fReportService: IRgReportService;
    procedure ReleaseServices;
  public
    constructor CreateLocal;
    constructor CreateService;
    destructor Destroy; override;
    { Login: the services of a remote server are only available afterwards.
      Uses TLS if CaFileName exists, and always for another computer }
    function Login(const AHost, APort, AUserName, APassword: RawUtf8): TRgLoginResult;
    { LastErrorCode: HTTP status of the last remote call, 0 in local mode }
    function LastErrorCode: integer;
    property CustomerService: IRgCustomerService read fCustomerService;
    property InvoiceService: IRgInvoiceService read fInvoiceService;
    property PaymentService: IRgPaymentService read fPaymentService;
    property StatisticsService: IRgStatisticsService read fStatisticsService;
    property ReportService: IRgReportService read fReportService;
  end;

var
  RgServices: TRgServiceClient;

implementation

uses
  rgConst;

var
  CaStore: ICryptStore;

{ TRgHttpSocket }

function TRgHttpSocket.CertificateError: RawUtf8;
var
  Cert: ICryptCert;
  Validity: TCryptCertValidity;
begin
  Cert := CaStore.Cache.Load(Secure.GetRawCert);
  Validity := CaStore.IsValid(Cert);
  if Validity <> cvValidSigned then
    Result := ToText(Validity)^
  else if not (cuTlsServer in Cert.GetUsage) then
    Result := 'not a server certificate'
  else if FindPropName(Cert.GetSubjects, Server) < 0 then
    Result := 'issued for another host'
  else
    Result := '';
end;

procedure TRgHttpSocket.OpenBind(const aServer, aPort: RawUtf8; doBind,
  aTLS: boolean; aLayer: TNetLayer; aSock: TNetSocket; aReusePort: boolean);
var
  Error: RawUtf8;
begin
  inherited OpenBind(aServer, aPort, doBind, aTLS, aLayer, aSock, aReusePort);
  Error := CertificateError;
  if Error = '' then
    Exit;
  Close;
  raise ERgUntrustedServer.CreateUtf8('%: %', [aServer, Error]);
end;

{ TRgHttpClient }

procedure TRgHttpClient.InternalOpen;
begin
  // SChannel knows the Windows certificate store only, and not our CA file:
  // its check is replaced by TRgHttpSocket - never set this flag without it
  TLS^.IgnoreCertificateErrors := true;
  fSocketClass := TRgHttpSocket;
  inherited InternalOpen;
end;

{ TRgServiceClient }

constructor TRgServiceClient.CreateLocal;
begin
  inherited Create;
  fModel := CreateModel;
  fServer := TRgServer.Create(fModel, DataFile, {authentication=}false);
  fServer.Services.Resolve(TypeInfo(IRgCustomerService), fCustomerService);
  fServer.Services.Resolve(TypeInfo(IRgInvoiceService), fInvoiceService);
  fServer.Services.Resolve(TypeInfo(IRgPaymentService), fPaymentService);
  fServer.Services.Resolve(TypeInfo(IRgStatisticsService), fStatisticsService);
  fServer.Services.Resolve(TypeInfo(IRgReportService), fReportService);
end;

constructor TRgServiceClient.CreateService;
begin
  inherited Create;
  fModel := CreateModel;
end;

function TRgServiceClient.Login(
  const AHost, APort, AUserName, APassword: RawUtf8): TRgLoginResult;
var
  CaFile: TFileName;
begin
  ReleaseServices;
  FreeAndNil(fHttpClient);
  CaFile := ApplicationPath + CaFileName;
  if FileExists(CaFile) then
  begin
    CaStore := CryptStoreX509.New;
    CaStore.AddFromFile(CaFile);
    fHttpClient := TRgHttpClient.Create(AHost, APort, fModel, {https=}true);
  end
  else
    // a public certificate is checked by the operating system
    fHttpClient := TRestHttpClientSocket.Create(AHost, APort, fModel,
      {https=}not IsThisComputer(Utf8ToString(AHost)));
  if not fHttpClient.SetUser(AUserName, APassword) then
  begin
    if fHttpClient.LastErrorCode = HTTP_FORBIDDEN then
      Result := lrDenied
    else if fHttpClient.LastErrorException = ERgUntrustedServer then
      Result := lrUntrusted
    else
      Result := lrNoServer;
    Exit;
  end;
  fHttpClient.ServiceDefine([IRgCustomerService, IRgInvoiceService,
    IRgPaymentService, IRgStatisticsService, IRgReportService], sicShared);
  fHttpClient.Services.Resolve(TypeInfo(IRgCustomerService), fCustomerService);
  fHttpClient.Services.Resolve(TypeInfo(IRgInvoiceService), fInvoiceService);
  fHttpClient.Services.Resolve(TypeInfo(IRgPaymentService), fPaymentService);
  fHttpClient.Services.Resolve(TypeInfo(IRgStatisticsService), fStatisticsService);
  fHttpClient.Services.Resolve(TypeInfo(IRgReportService), fReportService);
  Result := lrSuccess;
end;

function TRgServiceClient.LastErrorCode: integer;
begin
  Result := 0;
  if fHttpClient <> nil then
    Result := fHttpClient.LastErrorCode;
end;

procedure TRgServiceClient.ReleaseServices;
begin
  fCustomerService := nil;
  fInvoiceService := nil;
  fPaymentService := nil;
  fStatisticsService := nil;
  fReportService := nil;
end;

destructor TRgServiceClient.Destroy;
begin
  ReleaseServices;
  FreeAndNil(fHttpClient);
  FreeAndNil(fServer);
  FreeAndNil(fModel);
  inherited Destroy;
end;

initialization

finalization
  FreeAndNil(RgServices);

end.
