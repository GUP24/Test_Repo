SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersLocationOptions    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployersLocationOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployersLocationOptions]
GO
/****** Object:  Stored Procedure dbo.stp_U_EmployersLocationOptions    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_EmployersLocationOptions
		@EmployersLocationID int,
		@OptionsID int,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@EmployersID int ,
		@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  4/1/2002
	Created By		: Yogesh P
	Description		:  This Procedure updates an existing LocationOptions

	Modification Date	: 1/8/2003
	Modified By		: Yogesh P
	Description		:EmployersID added to the Parameter list
**/

/** Test Variable Definition

DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerKey = "CNFGCL"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag  = 0
				Set @TableName = 'EmployersLocationOptions'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmpLocationOptions'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
				Set	EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
				Where	EmployersLocationID = '+ltrim(@EmployersLocationID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID = '+ltrim(@EmployersID)
				Exec (@cmd)
				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction
						
				GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_EmployersLocationOptions to configuser
GO
 
