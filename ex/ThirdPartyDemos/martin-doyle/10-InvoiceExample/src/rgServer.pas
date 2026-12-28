{:
---------------------------------------------------(C) martindoyle 2017-2026 --
 Project : Rechnung

 Using mORMot2
     Synopse mORMot2 framework. Copyright (C) 2025 Arnaud Bouchez
     Synopse Informatique - http://synopse.info

  Module : rgServer.pas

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
unit rgServer;

interface

{$I mormot.defines.inc}

uses
  SysUtils,
  mormot.core.base,
  mormot.core.os,
  {$ifdef OSPOSIX}
  mormot.lib.openssl11, // TLS on server and client side: SChannel on Windows
  {$endif OSPOSIX}
  mormot.crypt.core,
  mormot.crypt.other, // BCrypt for the password hash, on server and client side
  mormot.crypt.secure,
  mormot.orm.base,
  mormot.orm.core,
  mormot.rest.core,
  mormot.rest.client,
  mormot.rest.server,
  mormot.soa.core,
  mormot.soa.server,
  mormot.rest.sqlite3,
  mormot.db.raw.sqlite3.static,
  rgData,
  rgServiceInterfaces,
  rgServiceImplementation;

type

  { TRgServer }

  TRgServer = class(TRestServerDB)
  public
    { aAuthentication=true for any remote access: every service needs a login }
    constructor Create(aModel: TOrmModel; const aDBFileName: TFileName;
        aAuthentication: boolean); reintroduce;
    { ResetPassword: set and return a new random password, only its hash is
      stored; a missing user is created. aGroup='' keeps the group of the user,
      or is 'User' for a new one }
    function ResetPassword(const aLogonName, aGroup: RawUtf8): RawUtf8;
  end;

implementation

{ TRgServer }

constructor TRgServer.Create(aModel: TOrmModel; const aDBFileName: TFileName;
  aAuthentication: boolean);
var
  i: integer;
begin
  inherited Create(aModel, aDBFileName, aAuthentication);
  // no default users, since their password is publicly known
  CreateMissingTables(0, [itoNoAutoCreateUsers]);
  ServiceDefine(TRgCustomerService, [IRgCustomerService], sicShared);
  ServiceDefine(TRgInvoiceService, [IRgInvoiceService], sicShared);
  ServiceDefine(TRgPaymentService, [IRgPaymentService], sicShared);
  ServiceDefine(TRgStatisticsService, [IRgStatisticsService], sicShared);
  ServiceDefine(TRgReportService, [IRgReportService], sicShared);
  if not aAuthentication then
    Exit;
  // the session is checked by a 32-bit URI signature and a random bearer
  Options := Options + [rsoAuthenticationBearerHeader];
  (AuthenticationRegister(TRestServerAuthenticationDefault) as
    TRestServerAuthenticationSignedUri).Algorithm := suaSHA256;
  // only the known groups have access, and User is not allowed to delete
  for i := 0 to Services.Count - 1 do
    (Services.Index(i) as TServiceFactoryServerAbstract).
      DenyAll.AllowAllByName(['Admin', 'Supervisor', 'User']);
  (Services.Info(TypeInfo(IRgCustomerService)) as TServiceFactoryServerAbstract).
    DenyByName(['DeleteCustomer'], ['User']);
  (Services.Info(TypeInfo(IRgInvoiceService)) as TServiceFactoryServerAbstract).
    DenyByName(['DeleteInvoice'], ['User']);
end;

function TRgServer.ResetPassword(const aLogonName, aGroup: RawUtf8): RawUtf8;
var
  User: TAuthUser;
  Group: RawUtf8;
  GroupID: TID;
begin
  User := TAuthUser.Create(Orm, 'LogonName=?', [aLogonName]);
  try
    Group := aGroup;
    if (Group = '') and (User.ID = 0) then
      Group := 'User';
    if Group <> '' then
    begin
      GroupID := Orm.MainFieldID(TAuthGroup, Group);
      if GroupID = 0 then
        ERestException.RaiseUtf8('Unknown group %', [Group]);
      User.GroupRights := TAuthGroup(PtrInt(GroupID)); // stored as ID
    end;
    if User.ID = 0 then
    begin
      User.LogonName := aLogonName;
      User.DisplayName := aLogonName;
    end;
    Result := TAesPrng.Main.RandomPassword(16);
    User.SetPassword(Result, mcfBCryptSha256);
    if Orm.AddOrUpdate(User) = 0 then
      ERestException.RaiseUtf8('User % could not be saved', [aLogonName]);
  finally
    User.Free;
  end;
end;

end.
