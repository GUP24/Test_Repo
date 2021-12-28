SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_EmployersLocationOptions    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_EmployersLocationOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_EmployersLocationOptions]
GO


/****** Object:  Stored Procedure dbo.stp_I_EmployersLocationOptions    Script Date: 05/01/2002 3:06:56 PM ******/

Create Procedure stp_I_EmployersLocationOptions
	@EmployersLocationID int,
	@OptionsID int,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@EmployersID int,
	@ReturnCode int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/1/2002
	Created By		: Yogesh P
	Description		:  This Procedure inserts data in the EmployersLocationOptions table in Campus

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		: EmployersID added as an Additional parameter
**/

/** Test Variable Definition
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int


Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(700)
Declare @paramdef nvarchar(100)
Declare @LocationCount int
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersLocationOptions'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmpLocationOptions'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd1 = N''+'Select @LocationCount  = count(*)  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
					Where EmployersLocationID = '+ltrim(@EmployersLocationID)+' and OptionsID= '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)
			Set @paramdef = N' @LocationCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @LocationCount Output

			If @LocationCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			(EmployersLocationID,OptionsID,EmployersID,EmployerKey,AuditLogonID)Values	('+ltrim(@EmployersLocationID)+','+ltrim(@OptionsID)+',
			'+ltrim(@EmployersID)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
			
			Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode  = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	GOTO ReturnResult
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_EmployersLocationOptions to configuser
GO
 


