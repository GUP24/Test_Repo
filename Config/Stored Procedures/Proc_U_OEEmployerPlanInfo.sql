
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_U_OEEmployerPlanInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OEEmployerPlanInfo]
GO
Create Procedure stp_U_OEEmployerPlanInfo
	@OEEmployerPlanInfoID int ,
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
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/22/2002
	Created By			: Yogesh P
	Description			: This Procedure updates an existing Plan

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
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo
				Set  	PlanLogicalName = "'+ltrim(@PlanLogicalName)+'",
						PlanStartDate =  '+isnull('"'+ltrim(@PlanStartDate)+'"',@Str1)+', 
						PlanEndDate =  '+isnull('"'+ltrim(@PlanEndDate)+'"',@Str1)+', 
						OEFlag = '+isnull(ltrim(str(@OEFlag)),0)+',
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
						EnrollmentStartDate =  '+isnull('"'+ltrim(@EnrollmentStartDate)+'"',@Str1)+', 
						EnrollmentEndDate =  '+isnull('"'+ltrim(@EnrollmentEndDate)+'"',@Str1)+', 						
						AuditLogonID = '+ltrim(@AuditLogonID)+'
				Where OEEmployerPlanInfoID = '+ltrim(@OEEmployerPlanInfoID)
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
       
