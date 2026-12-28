{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : RechnungDaemon.dpr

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
program RechnungDaemon;

{$APPTYPE CONSOLE}

{$I mormot.defines.inc}

uses
  {$I mormot.uses.inc}
  SysUtils,
  mormot.app.daemon,
  mormot.core.base,
  mormot.core.os,
  mormot.core.log,
  mormot.core.text,
  mormot.core.unicode,
  mormot.crypt.core,
  mormot.crypt.factory,
  mormot.crypt.x509,
  mormot.db.raw.sqlite3,
  mormot.db.raw.sqlite3.static,
  mormot.net.sock,
  mormot.orm.core,
  mormot.rest.core,
  mormot.rest.server,
  mormot.rest.http.server,
  rgConst,
  rgData,
  rgServer,
  rgServiceInterfaces,
  rgServiceImplementation;

type

  { TRgDaemonSettings }

  TRgDaemonSettings = class(TSynDaemonSettings)
  private
    fListenAddress: RawUtf8;
    fCertificateFile: TFileName;
    fPrivateKeyFile: TFileName;
  public
    constructor Create; override;
  published
    /// IP address to listen on: 127.0.0.1 = this computer only, '' = all
    // - any other address than 127.0.0.1 needs a certificate
    property ListenAddress: RawUtf8
      read fListenAddress write fListenAddress;
    /// PEM file with the server certificate, '' = no TLS
    property CertificateFile: TFileName
      read fCertificateFile write fCertificateFile;
    /// PEM file with the private key of the server certificate
    property PrivateKeyFile: TFileName
      read fPrivateKeyFile write fPrivateKeyFile;
  end;

  { TRgDaemon }

  TRgDaemon = class(TSynDaemon)
  protected
    FRunning: boolean;
    fModel: TOrmModel;
    fServer: TRgServer;
    fHttpServer: TRestHttpServer;
    procedure OpenServer;
    procedure CloseServer;
    { NewPassword: written to the console only, never to the log }
    procedure NewPassword(const aLogonName, aGroup: RawUtf8);
    { NewCertificate: write the TLS files, and use them in the settings }
    procedure NewCertificate(const aHostName: RawUtf8);
    { CustomParseCmd: /password <name> [<group>] and /certificate <hostname> }
    function CustomParseCmd(P: PUtf8Char): boolean; override;
    function CustomCommandLineSyntax: string; override;
  public
    constructor Create(aSettingsClass: TSynDaemonSettingsClass; const
        aWorkFolder, aSettingsFolder, aLogFolder: TFileName; const
        aSettingsExt: TFileName = '.settings'; const aSettingsName: TFileName =
        '');
    procedure Start; override;
    procedure Stop; override;
  end;

{ TRgDaemonSettings }

constructor TRgDaemonSettings.Create;
begin
  inherited Create;
  Log := LOG_VERBOSE;
  ServiceName := 'RechnungDaemon';
  ServiceDisplayName := 'Rechnung Daemon';
  ListenAddress := '127.0.0.1';
end;

{ TRgDaemon }

constructor TRgDaemon.Create(aSettingsClass: TSynDaemonSettingsClass; const
    aWorkFolder, aSettingsFolder, aLogFolder: TFileName; const aSettingsExt:
    TFileName = '.settings'; const aSettingsName: TFileName = '');
begin
  inherited Create(aSettingsClass, aWorkFolder, aSettingsFolder, aLogFolder, aSettingsExt, aSettingsName);
end;

procedure TRgDaemon.OpenServer;
begin
  fModel := CreateModel;
  fServer := TRgServer.Create(fModel, DataFile, {authentication=}true);
  fServer.DB.Synchronous := smOff;
  fServer.DB.LockingMode := lmExclusive;
end;

procedure TRgDaemon.CloseServer;
begin
  FreeAndNil(fServer);
  FreeAndNil(fModel);
end;

procedure TRgDaemon.NewPassword(const aLogonName, aGroup: RawUtf8);
begin
  ConsoleWrite('User: %  Password: %',
    [aLogonName, fServer.ResetPassword(aLogonName, aGroup)]);
end;

procedure TRgDaemon.NewCertificate(const aHostName: RawUtf8);
const
  VALID_DAYS = 825; // some platforms reject server certificates valid for longer
var
  Path: TFileName;
  CA, Cert: ICryptCert;

  procedure Save(const aFileName: TFileName; const aContent: RawByteString);
  begin
    if not FileFromString(aContent, aFileName) then
      ESynException.RaiseUtf8('% could not be written', [aFileName]);
  end;

begin
  Path := Executable.ProgramFilePath;
  // the private key of the CA is never saved, so that nobody can steal it:
  // a new certificate comes with a new CA file for all clients
  CA := CryptCertX509[caaES256].Generate(
    [cuCA, cuKeyCertSign], 'Rechnung CA', nil, VALID_DAYS);
  Cert := CryptCertX509[caaES256].Generate([cuDigitalSignature, cuTlsServer],
    Join([aHostName, ',localhost,127.0.0.1']), CA, VALID_DAYS);
  Save(Path + PrivateKeyFileName, Cert.Save(cccPrivateKeyOnly, '', ccfPem));
  Save(Path + CertificateFileName, Cert.Save(cccCertOnly, '', ccfPem));
  Save(Path + CaFileName, CA.Save(cccCertOnly, '', ccfPem));
  with fSettings as TRgDaemonSettings do
  begin
    CertificateFile := Path + CertificateFileName;
    PrivateKeyFile := Path + PrivateKeyFileName;
  end;
  ConsoleWrite('Certificate for % created, valid for % days.',
    [aHostName, VALID_DAYS]);
  ConsoleWrite('Copy % to the program folder of each client, and restart the ' +
    'daemon.', [CaFileName]);
  ConsoleWrite('Keep % secret.', [PrivateKeyFileName]);
end;

function TRgDaemon.CustomCommandLineSyntax: string;
begin
  Result := '/password <name> [<group>]  /certificate <hostname>';
end;

function TRgDaemon.CustomParseCmd(P: PUtf8Char): boolean;
var
  Group: RawUtf8;
begin
  Result := length(ParamUtf8) > 2;
  if not Result then
    Exit;
  if IdemPChar(P, 'CERTIFICATE') then
  begin
    try
      NewCertificate(ParamUtf8[2]);
    except
      on E: Exception do
      begin
        ConsoleWrite('%', [E.Message], ccLightRed);
        ExitCode := 1;
      end;
    end;
    Exit;
  end;
  Result := IdemPChar(P, 'PASSWORD');
  if not Result then
    Exit;
  if length(ParamUtf8) > 3 then
    Group := ParamUtf8[3];
  try
    try
      OpenServer;
      NewPassword(ParamUtf8[2], Group);
    finally
      CloseServer;
    end;
  except
    on E: Exception do
    begin
      ConsoleWrite('% - is the daemon still running?', [E.Message], ccLightRed);
      ExitCode := 1;
    end;
  end;
end;

procedure TRgDaemon.Start;
var
  Settings: TRgDaemonSettings;
  Address: RawUtf8;
  Security: TRestHttpServerSecurity;
  Tls: TNetTlsContext;
begin
  SQLite3Log.Enter(self);
  Settings := fSettings as TRgDaemonSettings;
  Security := secNone;
  if Settings.CertificateFile <> '' then
    Security := secTLS
  else if not IsThisComputer(Utf8ToString(Settings.ListenAddress)) then
    ESynException.RaiseUtf8('ListenAddress="%" needs a certificate: ' +
      'run /certificate <hostname> first', [Settings.ListenAddress]);
  InitNetTlsContext(Tls, {server=}true,
    Settings.CertificateFile, Settings.PrivateKeyFile);
  OpenServer;
  if not fServer.Orm.TableHasRows(TAuthUser) then
    NewPassword('Admin', 'Admin');
  Address := HttpPort;
  if Settings.ListenAddress <> '' then
    Address := Join([Settings.ListenAddress, ':', HttpPort]);
  // http.sys can't be bound to an IP address: use sockets on Windows, too
  try
    fHttpServer := TRestHttpServer.Create(Address, [fServer], '+', useHttpAsync,
      4, Security, '', '', HTTPSERVER_DEFAULT_OPTIONS, @Tls);
  except
    CloseServer; // e.g. invalid certificate: there is no fallback without TLS
    raise;
  end;
  SQLite3Log.Add.Log(sllInfo, 'Rechnung HTTP server started on %, TLS=%',
    [Address, Security = secTLS]);
  FRunning := True;
end;

procedure TRgDaemon.Stop;
begin
  if not FRunning then
    exit;
  SQLite3Log.Enter(self);
  try
    try
      FreeAndNil(fHttpServer);
      SQLite3Log.Add.Log(sllInfo, 'HTTP server stopped');
    except
      SQLite3Log.Add.Log(sllWarning, 'Error shutting down HTTP server');
    end;
  finally
    try
      CloseServer;
      SQLite3Log.Add.Log(sllInfo, 'Rechnung server stopped');
    except
      SQLite3Log.Add.Log(sllWarning, 'Error shutting down server');
    end;
    FRunning := false;
  end;
end;

var
  Daemon: TRgDaemon;

begin
  Daemon := TRgDaemon.Create(
    TRgDaemonSettings, Executable.ProgramFilePath, '', '');
  SQLite3Log.Add.Log(sllInfo, 'Daemon started, listening on port '  + HttpPort);
  try
    Daemon.CommandLine;
    SQLite3Log.Add.Log(sllInfo, 'Daemon shut down');
  finally
    Daemon.Free;
  end;
end.
