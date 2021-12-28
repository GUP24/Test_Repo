CREATE PROCEDURE STAGE.stp_CheckLogon
	@sUserName varchar(50) = null,
	@sPassword varchar(50) = null,
	@iClientID int = 0,
	@sClientUserKey varchar(200) = Null,
	@tiParamID tinyint = 0
AS

SET NOCOUNT ON

/**********************************************************************************************************************************************
	--ProcedureName	: stp_CheckLogon
		-- Purpose	: This procedure validates the UserName and Password of a particular logon
		-- Notes	: SpecID : 60-01
					ParamID 	= 1 -- for person standard logon process
								= 2 -- for person single sign on process
								= 3 -- for Administrator logon
		-- Created By	: yogesh
		-- Created On	:  11/22/2004

		-- Modifications:
	
Date		Name		Description
7/30/2008	Carlis		due to case sensitivity of SQL 2005, adding initial passwords as lower case.
**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure

Declare		@sUserName varchar(50),
			@sPassword varchar(50),
			@iClientID int,
			@sClientUserKey varchar(200) ,
			@tiParamID tinyint 
Select		@sUserName = 'ASKJ464157458',
			@sPassword = 'winter1234',
			@iClientID = 0,
			@sClientUserKey = '',
			@tiParamID = 1

**/
-- End Test Code

--Begin Variable Declaration
Declare @CampusDBName varchar(50)
Declare @cmd nvarchar(1000)
Declare @paramdef nvarchar(200)
Declare @SingleSignOnType tinyint
Declare @iLogonID int 
Declare	@RetVal int 
Declare @ePassword varbinary(255)
Declare @FirstLogon tinyint
--End Variable Declaration

-- Begin Variable Initialization
Set @iLogonID	= -1	-- Did not validate the logon
Set @RetVal		= 1		-- Failed password validation
-- End Variable Initialization

If @tiParamID = 2 -- Single SignOn -- Person
	BEGIN
		Select @CampusDBName  = CampusDatabaseName from eeDatabaseName
		Set @RetVal = 0 -- Since SSO does not validate passwords, set the return value to passed.
		Set @cmd = N''+' Select @SingleSignOnType = SignOnType from '+ltrim(@CampusDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@iClientID)
		Set @paramdef = N' @SingleSignOnType tinyint output'

		exec sp_executesql @cmd,@paramdef,@SingleSignOnType Output

		If @SingleSignOnType = 1
			Select @iLogonID = isnull(LogonID,0)from Logon Where ClientID = @iClientID and ClientUserKey = @sClientUserKey and FirstLogon <> 2
		Else If @SingleSignOnType = 2
			BEGIN
				Set @cmd = N''+' Select @iLogonID = p.LogonID from '+ltrim(@CampusDBName)+'.dbo.Persons p INNER JOIN Logon l
									ON p.LogonID = l.LogonID
									Where EmployersID = '+ltrim(@iClientID)+' and l.FirstLogon <> 2 and 
									convert(varchar(255),MapperID) = '''+ltrim(@sClientUserKey)+''''
				Set @paramdef = N' @iLogonID int Output '
				exec sp_executesql @cmd,@paramdef,@iLogonID Output
				Set @iLogonID = isnull(@iLogonID,0)
			END
	END
Else -- Person or Admin
	BEGIN
		SELECT	@iLogonID = isnull(LogonID,-1), @ePassword = ePassword, @FirstLogon = FirstLogon 
		FROM	Logon 
		WHERE	UserName = @sUserName and FirstLogon != 2

		If (@FirstLogon = 1 AND pwdcompare(lower(@sPassword),@ePassword,0) = 1 AND @iLogonID > 0)
			BEGIN
				SET @RetVal = 0 -- Passed Password Validation
				GOTO FINISH
			END

		If (pwdcompare(@sPassword,@ePassword,0) = 1 AND @iLogonID > 0)
			Set @RetVal = 0 -- Passed Password Validation

	END

FINISH:
Select LogonID,UserName,@RetVal as RetVal,FirstLogon from Logon Where LogonID = @iLogonID

GO

