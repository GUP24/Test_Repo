
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_I_OEEmployerPlanInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_OEEmployerPlanInfo]
GO
Create Procedure stp_I_OEEmployerPlanInfo
	@OEEmployerPlanInfoID int = NULL,
	@EmployersID int,
	@PlanLogicalName varchar(100),
	@PlanStartDate smalldatetime  = NULL,
	@PlanEndDate smalldatetime  = NULL,
	@OEFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@EnrollmentStartDate smalldatetime = NULL,
	@EnrollmentEndDate smalldatetime = NULL,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/22/2002
	Created By			: Yogesh P
	Description			: This Procedure creates a new plan for the OESchedule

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
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @OEEmployerPlanInfoID is NULL
				BEGIN
					Set @cmd1 = N''+' Select @OEEmployerPlanInfoID = isnull(max(OEEmployerPlanInfoID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo '
					Set @paramdef = N' @OEEmployerPlanInfoID int Output '
					Exec sp_executesql @cmd1,@paramdef,@OEEmployerPlanInfoID Output
				END
				
			If @OEEmployerPlanInfoID is NOT NULL AND @OEEmployerPlanInfoID > 0
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo (OEEmployerPlanInfoID,EmployersID,PlanLogicalName,PlanStartDate,PlanEndDate,OEFlag,
						EnrollmentStartDate,EnrollmentEndDate,EmployerKey,AuditLogonID) Values('+ltrim(@OEEmployerPlanInfoID)+','+ltrim(@EmployersID)+',"'+ltrim(@PlanLogicalName)+'", '+isnull('"'+ltrim(@PlanStartDate)+'"',@Str1)+', 
						 '+isnull('"'+ltrim(@PlanEndDate)+'"',@Str1)+','+isnull(ltrim(str(@OEFlag)),0)+','+isnull('"'+ltrim(@EnrollmentStartDate)+'"',@Str1)+','+isnull('"'+ltrim(@EnrollmentEndDate)+'"',@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @OEEmployerPlanInfoID
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
       
