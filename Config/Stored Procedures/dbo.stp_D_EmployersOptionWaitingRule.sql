SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_D_EmployersOptionWaitingRule
	@EmployersOptionWaitingRuleID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  7/2/2009
	Created By		: Subhash
	Description		: This Procedure deletes the EmployersOptionWaitingRule for a specific Product Event Option Combination

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersOptionWaitingRuleID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerOptionWaitingRUleID = 988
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
				Set @TableName = 'EmployersOptionWaitingRule'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearEmployersOptionWaitingRule'
			Else 
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			Set @cmd = 'Delete from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			Where EmployersOptionWaitingRuleID = '+ltrim(@EmployersOptionWaitingRuleID)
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
