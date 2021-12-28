SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_D_EmployersWaitingRule    Script Date: 6/5/2002 2:49:19 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_EmployersWaitingRule]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_EmployersWaitingRule]
GO


/****** Object:  Stored Procedure dbo.stp_D_EmployersWaitingRule    Script Date: 05/01/2002 3:05:48 PM ******/

Create Procedure stp_D_EmployersWaitingRule
	@EmployerWaitingRuleID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 
	Created By		: Yogesh P
	Description		: This Procedure deletes the EmployersWaitingRule for a specific Product Event Combination

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployerWaitingRuleID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerWaitingRUleID = 988
Set @CNFServerInfoID = 1
Set @NYFlag = 0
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
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'EmployersWaitingRule'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmployersWaitingRule'
			Else 
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			Set @cmd = 'Delete from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			Where EmployerWaitingRuleID = '+ltrim(@EmployerWaitingRuleID)
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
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
Grant Execute on stp_D_EmployersWaitingRule to configuser
GO
