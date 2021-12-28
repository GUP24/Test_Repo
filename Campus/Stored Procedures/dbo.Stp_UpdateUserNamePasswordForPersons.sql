SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE STAGE.[Stp_UpdateUserNamePasswordForPersons]
							(
								@intPersonsID 		int,
								@intAuditLogonID 	int,
								@strUserName 		varchar(50),
								@strPassword 		varchar(40),
								@RetCode 			int 			output)

-- @RetCode = 	0 -- Insert SuccessFul
--		1 -- User Name Present	

AS

-- Begin Test Data
--Declare @intPersonsID int,@intAuditLogonID int,@strUserName varchar(50),@strPassword varchar(40),@RetCode int
--Select @intPersonsID=214313,@intAuditLogonID=-2,@strUserName='jja666111111',@strPassword='tester123'
-- End Test Data

/********************************************************************************
FOR:			[Will Create User Name and Password for Person Added by Campus or Census Load]
CAMPUS VERSION: [4.5]
DATE CREATED:	[07/26/2002]
AUTHOR: 		[Pradeep Kumar]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
[Date]		[Your Name]	[Description of Change]
09/26/2003  kbeke		Updating so that if username/password exists, it will update with new
						Updated to use EmployerPersonStatus to determine FirstLogon
03/10/2004	subhash		First logon for terminated employees need not be updated when admin changing their usernames/passwords
						Note: for some reason if the Employer setting of DisableLogonFlag set to disable and Admin/load tries 
						to change username/paword it will not update the flag since its already in disabled/terminated state.
08/11/2004	cknight		TD's #61 and #876.  The persons table was getting updated with a logonID even when
						the insert to the logon table failed.  I put in a check on @@ROWCOUNT to make sure it was
						successful before updating the persons table.
09/28/2004	TBUI		"exec sp_executesql @SQL1" used to be "exec sp_executesql @SQL" at the bottom
12/02/2004	yogesh		changed the logic of updating a username/ password for single sign on clients. if client configured for 
						single sign on and the information is being loaded through the file, this process updates new fields in the database.
7/30/2008	carlis		due to case sensitivity of SQL 2005, adding initial passwords as lower case.
********************************************************************************/
Declare @MaxLogonId int
Declare @eeStatusID int
Declare @FirstLogon int
Declare @DB_Inc varchar(20)
Declare @SQL varchar(1000)
Declare @SQL1 nvarchar(1000)
Declare @paramdef nvarchar(1000)
Declare @NCount int
Declare @InsertSQL varchar(1000)
Declare @InsertSQL1 nvarchar(1000)
Declare @LogonID int
Declare @tiSignOnType tinyint
Declare @iEmployersID int

set @FirstLogon = 1

select 	@FirstLogon = (case when DisableLogonFlag = 0 then 2 else 1 end), 
	    @LogonID = isnull(p.LogonID, 0),
	    @tiSignOnType = e.SignOnType,
	    @iEmployersID = e.EmployersID
from 	Persons p 
		left join EmployerPersonStatus eps 	on 	p.eePersonStatusID 	= 	eps.eePersonStatusID  
											and p.EmployersID 		= 	eps.EmployersID
		inner join Employers 	e			on e.EmployersID = p.EmployersID
where 	p.PersonsID = @intPersonsID

Select 	@DB_Inc = IncCampusDatabaseName from eeDatabaseName

Set @SQL =  
	'
	select 	@NCount = Count(*) 
	from 	' + ltrim(@DB_Inc) + '.dbo.Logon 
    where 	UserName 	= 	"' + ltrim(@strUserName) + '" 
    and 	LogonID 	!= 	' + cast(@LogonID as varchar)

Set @SQL1 = N''+ltrim(@SQL)+''
Set @paramdef = N' @NCount int OutPut'

Exec sp_executesql @SQL1, @paramdef, @NCount Output

if (@NCount > 0)
	Begin
    	Set @RetCode = 1
	    return
	End
Else
	Begin
		if @FirstLogon = 1
			set @strPassword = lower(@strPassword)

        if @LogonID = 0
            begin
				Exec stp_S_NewID 16,1,0,0,0,0,0,@intAuditLogonID,@MaxLogonID output

				-- Insert record into the logon table in the inc database
				Set @InsertSQL = 
					'
					Insert 	into ' + @DB_Inc + '.dbo.Logon 
							(
							LogonID, 
							UserName, 
							PassLevel, 
							DBConfigId, 
							FirstLogon, 
							LogonType, 
							ePassword, 
							AuditLogonID
							) 
					Values 	(' + ltrim(@MaxLogonId) + ', "' + ltrim(@strUserName) + '", 3, 1, ' +
							ltrim(@FirstLogon) + ', 1,  CONVERT(varbinary(256), pwdencrypt( "' + ltrim(@strPassword)  + '")), '+ ltrim(@intAuditLogonID) + ')
						'
				
				SET @InsertSQL1 = N''+ltrim(@InsertSQL)+''
         
         		Exec sp_executesql @InsertSQL1
		
				-- Only update the persons table if the insert to the logon table was successful
				IF @@ROWCOUNT > 0
					BEGIN
						Update 	Persons 
						set 	UserName = @strUserName , 
								LogonID = @MaxLogonId 
						where 	PersonsID = @intPersonsID 
						
						Set @RetCode = 0
					END
				ELSE
					SET @RetCode = 1
			end
        else
            begin
            	if (@tiSignOnType  = 1) AND len(@strPassword) = 0 
            		set @SQL = 
                		'
                		update 	' + @DB_Inc + '.dbo.Logon 
						set 	ClientUserKey 	= 	"' + ltrim(@strUserName) + '", 
								FirstLogon 		= 	CASE FirstLogon 
														WHEN 2 THEN 2 
														ELSE ' + cast(@FirstLogon as varchar) + ' 
													END, 
								ClientID		=	'+ltrim(@iEmployersID)+',
								ePassword 		= 	convert(varbinary(256), pwdencrypt( "' + ltrim(@strPassword) + '")), 
								AuditLogonID 	= 	' + cast(@intAUditLogonID as varchar) + '
						where 	LogonID 		= 	' + cast(@LogonID as varchar)
            	Else	
					set @SQL = 
						'
						update 	' + @DB_Inc + '.dbo.Logon 
						set 	UserName 		= 	"' + ltrim(@strUserName) + '", 
								FirstLogon 		= 	CASE FirstLogon 
														WHEN 2 THEN 2 
														ELSE ' + cast(@FirstLogon as varchar) + ' 
													END, 
								ePassword 		= 	convert(varbinary(256), pwdencrypt( "' + ltrim(@strPassword) + '")), 
								AuditLogonID 	= 	' + cast(@intAUditLogonID as varchar) + '
						where 	LogonID 		= 	' + cast(@LogonID as varchar)

                SET @SQL1 = N'' + ltrim(@SQL) + ''

                exec sp_executesql @SQL1

                set @RetCode = 0
            end
	End

GO
