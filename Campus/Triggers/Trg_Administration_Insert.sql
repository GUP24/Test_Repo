if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_Administration_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_Administration_Insert]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

/*

    11/19/2003    kbeke    ttweb 5422 - if LogonID and UserName are supplied to this table, no need to insert into Logon table. 
        This is to accomadate the config migration process, so that usernames/passwords can be migrated from RT to Production 
        (without losing the username from RT)
    02/27/2008		BViall		Added Trigger Bypass Code (TD #8439)
	07/30/2008		Carlis		due to case sensitivity of SQL 2005, adding initial passwords as lower case.
*/


CREATE TRIGGER trg_Administration_Insert ON dbo.Administration
FOR INSERT
AS


IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @MaxUpdateNum money
declare @AdministrationID int
declare @EmployersID int
declare @LogonID int
declare @UserName varchar(50)
declare @FirstName  varchar(50)
declare @LastName  varchar(50)
declare @MiddleName  varchar(15)
declare @TerminationDate smalldatetime
declare @Email  varchar(50)
declare @AuditLogonID int
declare @TryCount int
declare @NewUserName varchar(50)
declare @MaxLogonID int
declare @AdminRoleID int
declare @rnd varchar(20)
declare @rnd4 char(4)
declare @AddNumber int
Declare @FirstLogon int
Declare @DB_Inc varchar(20)
Declare @SQL varchar(500)
Declare @SQL1 nvarchar(500)
Declare @paramdef nvarchar(500)
Declare @NCount int
Declare @InsertSQL varchar(1000)

Set quoted_identifier off

Set @FirstLogon = 1
Set @AddNumber = 11111111

select @AdministrationID=AdministrationID, @LogonID=LogonID, @UserName=UserName, 
	@FirstName=FirstName, @LastName=LastName, @MiddleName=MiddleName, @Email=Email, 
	@TerminationDate=TerminationDate, @AuditLogonID=AuditLogonID, @AdminRoleID = eeAdminRoleGroupID
from Inserted

Select @DB_Inc = IncCampusDatabaseName from eeDatabaseName

if (@TerminationDate is not null)
	Begin
    	set @FirstLogon = 2  
    end

if (@LogonID is null or @UserName is null or @LogonID = -1)
    begin

        select @TryCount = 0
        while @TryCount >= 0 
        	begin
                if @TryCount = 0 
             	    select @NewUserName = RTRIM(LTRIM(replace(@LastName, '''', ''))) + '_' + RTRIM(LTRIM(replace(@FirstName, '''', '')))
                else
              	    select @NewUserName = RTRIM(LTRIM(replace(@LastName, '''', ''))) + '_' + RTRIM(LTRIM(replace(@FirstName, '''', '')))  + convert ( varchar, @TryCount )


            	if Len(@NewUserName) < 6
            		Begin
                		Set @NewUserName = @NewUserName + Convert(varchar, @AddNumber)
                		Set @NewUserName = substring(@NewUserName,1,6)
            		End
            	If Len(@LastName) < 4
            		Begin
                		Set @LastName = RTRIM(LTRIM(@LastName))  + Convert(VarChar, @AddNumber)
                		Set @LastName = substring(@LastName,1,4)
            		End

            	Set @SQL =  'select @NCount = Count(*) from ' + ltrim(@DB_Inc) + '.dbo.Logon where UserName = ''' +  ltrim(@NewUserName) + ''''

            	Set @SQL1 = N''+ltrim(@SQL)+''
            	Set @paramdef = N' @NCount int OutPut'

            	Exec sp_executesql @SQL1, @paramdef, @NCount Output

                if (@NCount = 0 ) and ((select Count(*)  from Persons where UserName = @NewUserName) = 0 )
                    begin
                        select @TryCount = -1

						if @FirstLogon = 1
							set @LastName = lower(@LastName)

						Exec stp_S_NewID 16,1,0,0,0,0,0,@AuditLogonID,@MaxLogonID output

						Set @InsertSQL = 'insert into ' + ltrim(@DB_Inc) + '.dbo.Logon (LogonID,  UserName, PassLevel, DBConfigID, 
						FirstLogon, LogonType, ePassword,AuditLogonID) values ( ' + ltrim(@MaxLogonID) + ' , ''' +  ltrim(@NewUserName) + ''',
						5,1, ' + ltrim(@FirstLogon) + ' ,1,convert(varbinary(256), pwdencrypt( '''+ ltrim(@LastName) + ''' )), ' + ltrim(@AuditLogonID) + '  )'

						Exec (@InsertSQL)

                        update Administration 
                        set LogonID = @MaxLogonID, Username = @NewUserName 
                        where Administration.AdministrationID = @AdministrationID

                    end
                else
                    begin
                        select @TryCount = @TryCount + 1
                    end
            end
    end
END
