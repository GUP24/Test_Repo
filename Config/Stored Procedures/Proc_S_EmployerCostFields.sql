SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployerCostFields]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployerCostFields]
GO
Create Procedure stp_U_EmployerCostFields
	@eeCostFieldID int,
	@EmployersID int,
	@CalculateCostFlag tinyint = 0,
	@CalculateVolumeFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 8/19/2002
	Created By		:  Yogesh P
	Description		: This Procedure updates the existing Cost Fields for an Employer.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @CalculateCostFlag = 0 and @CalculateVolumeFlag = 0
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployersCostFieldConfig Where EmployersID = '+ltrim(@EmployersID)+'
						and eeCostFieldID = '+ltrim(@eeCostFieldID)
			Else
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersCostFieldConfig
					Set	CalculateCostFlag = '+isnull(ltrim(str(@CalculateCostFlag)),0)+',CalculateVolumeFlag = '+isnull(ltrim(str(@CalculateVolumeFlag)),0)+',
							EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	EmployersID = '+ltrim(@EmployersID)+' and eeCostFieldID = '+ltrim(@eeCostFieldID)
					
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
