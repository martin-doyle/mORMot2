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
  mormot.db.raw.sqlite3,
  mormot.db.raw.sqlite3.static,
  mormot.orm.core,
  mormot.rest.core,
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
  public
    constructor Create; override;
  published
    /// IP address to listen on: 127.0.0.1 = this computer only, '' = all
    property ListenAddress: RawUtf8
      read fListenAddress write fListenAddress;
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
    { CustomParseCmd: /password <name> [<group>] }
    function CustomParseCmd(P: PUtf8Char): boolean; override;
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

function TRgDaemon.CustomParseCmd(P: PUtf8Char): boolean;
var
  Group: RawUtf8;
begin
  Result := IdemPChar(P, 'PASSWORD') and (length(ParamUtf8) > 2);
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
  Address: RawUtf8;
begin
  SQLite3Log.Enter(self);
  OpenServer;
  if not fServer.Orm.TableHasRows(TAuthUser) then
    NewPassword('Admin', 'Admin');
  Address := HttpPort;
  if (fSettings as TRgDaemonSettings).ListenAddress <> '' then
    Address := Join([(fSettings as TRgDaemonSettings).ListenAddress, ':', HttpPort]);
  // http.sys can't be bound to an IP address: use sockets on Windows, too
  fHttpServer := TRestHttpServer.Create(Address, [fServer], '+', useHttpAsync, 4);
  SQLite3Log.Add.Log(sllInfo, 'Rechnung HTTP server started on %', [Address]);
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
