SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_Formula    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_Formula]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_Formula]
GO
/****** Object:  Stored Procedure dbo.stp_U_Formula    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_Formula
		@ProductsID int,
		@KeyCombinationID int,
		@EmployersID int,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/26/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the existing Formula for the EmployerKey

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

DECLARE	@ProductsID int
DECLARE	@KeyCombinationID int
DECLARE	@EmployersID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int

Set @ProductsID = 119
Set @KeyCombinationID = 5
Set @EmployersID = 2
Set @EmployerKey = "Configure Formula"
Set @AuditLogonID = 3333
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
			If @NYFlag = 0
				Set @TableName = 'Formula'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearFormula'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where	ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)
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
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_Formula to configuser
GO
