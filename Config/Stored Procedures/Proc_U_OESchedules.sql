SET QUOTED_IDENTIFIER  OFF SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_OESchedules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OESchedules]
GO
Create Procedure stp_U_OESchedules
	@OESchedulesID int,
	@EmployersID int,
	@EmployersLocationID int = 0,
	@eeClassID int,
	@OEEmployerPlanInfoID int,
	@BeginDate smalldatetime,
	@EndDate smalldatetime,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@AllLocationFlag tinyint = 0,
	@AllProductsFlag tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:
 
	Modification Date	: 1/8/2003
	Modified By		: Yogesh
	Description		: Removed EndCorrectDate from the list
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @CampusConfigFlag tinyint
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @CampusConfigFlag = CampusConfigFlag from '+ltrim(@CampDBName)+'.dbo.eeCampusConfig'+''
			Set @paramdef = N' @CampusConfigFlag tinyint Output'
			Exec sp_executesql @cmd1,@paramdef,@CampusConfigFlag Output

			If @CampusConfigFlag = 1
				BEGIN
					Set @cmd1 = N''+' Select @BeginDate = EnrollmentStartDate,@EndDate = EnrollmentEndDate from '+ltrim(@CampDBName)+'.dbo.OEEmployerPlanInfo Where
						OEEmployerPlanInfoID = '+ltrim(@OEEmployerPlanInfoID)+''
					Set @paramdef = N' @BeginDate smalldatetime Output, @EndDate smalldatetime Output '
					Exec sp_executesql @cmd1,@paramdef,@BeginDate Output,@EndDate Output
				END
		
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.OESchedules
				Set BeginDate = "'+ltrim(@BeginDate)+'",EndDate = "'+ltrim(@EndDate)+'",
				EmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
				Where OESchedulesID = '+ltrim(@OESchedulesID)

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
Grant Execute on stp_U_OESchedules to configuser
GO
 
       
