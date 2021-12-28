
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_OESchedules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_OESchedules]
GO
Create Procedure stp_I_OESchedules
	@OESchedulesID int = NULL,
	@EmployersID int = 0,
	@EmployersLocationID int = 0,
	@eeClassID int = 0,
	@OEEmployerPlanInfoID int = 0,
	@BeginDate smalldatetime = NULL,
	@EndDate smalldatetime = NULL,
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
	Creation Date 		: 7/22/2002
	Created By			: Yogesh P
	Description				: This Procedure creates a schedule for Plan. It Loads for one\all Locations and one\All Products

	Modification Date	: 1/8/2003
	Modified By			: Yogesh P
	Description				: Removed the EndCorrectDate field as it is no longer present in the DB
**/

/** Test Variable Definition
DECLARE @OESchedulesID int 
DECLARE	@EmployersID int
DECLARE	@EmployersLocationID int 
DECLARE	@eeClassID int
DECLARE	@OEEmployerPlanInfoID int
DECLARE	@BeginDate smalldatetime
DECLARE	@EndDate smalldatetime
DECLARE	@EndCorrectDate smalldatetime 
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@AllLocationFlag tinyint
DECLARE	@AllProductsFlag tinyint
DECLARE	@ReturnCode int 

Set @EmployersID = 32
Set @EmployersLocationID = 130
Set @eeClassID = 99
Set @OEEmployerPlanInfoID = 2
Set @BeginDate = "01/01/2002"
Set @EndDate = "01/01/2002"
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1
Set @AllProductsFlag = 0
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @NewOEScheduleProductsID int,@ProductsID int,@CampusConfigFlag tinyint

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	BEGIN TRANSACTION OESchedule_Create
	If @CampDBName ! = ""
		BEGIN
			If @AllProductsFlag = 0 and @OESchedulesID IS NULL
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
							
						Set @cmd1 = N''+' Select @OESchedulesID = isnull(max(OESchedulesID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.OESchedules'+''
						Set @paramdef = N' @OESchedulesID int Output '
						Exec sp_executesql @cmd1,@paramdef,@OESchedulesID Output
		--				SELECT @OESchedulesID
						If @EmployersLocationID > 0 
							BEGIN
								Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OESchedules (OESchedulesID,eeClassID,EmployersLocationID,EmployersID,BeginDate,EndDate,OEEmployerPlanInfoID,
									EmployerKey,AuditLogonID) Values ('+ltrim(@OESchedulesID)+','+ltrim(@eeClassID)+','+ltrim(@EmployersLocationID)+','+ltrim(@EmployersID)+',"'+ltrim(@BeginDate)+'","'+ltrim(@EndDate)+'", '+ltrim(@OEEmployerPlanInfoID)+',
									'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
							--	print @cmd
								Exec (@cmd)
								If @@Error != 0  OR @@RowCount <= 0 
									GOTO RollbackTransaction
								If (@cmd is Null) OR (@cmd = "")
									GOTO RollbackTransaction

							END
						Else If (@EmployersLocationID is NULL  OR @EmployersLocationID = 0) and @AllLocationFlag = 1
							BEGIN
								Set @cmd = 'Declare Csr_ForEmployersLocationList Cursor Fast_Forward For Select EmployersLocationID from '+ltrim(@CampDBName)+'.dbo.EmployersLocation Where EmployersID = '+ltrim(@EmployersID)
								Exec (@cmd)
								Open Csr_ForEmployersLocationList
								Fetch Next from Csr_ForEmployersLocationList into @EmployersLocationID

								While @@Fetch_Status = 0
									BEGIN
										Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OESchedules (OESchedulesID,eeClassID,EmployersLocationID,EmployersID,BeginDate,EndDate,OEEmployerPlanInfoID,
											EmployerKey,AuditLogonID) Values ('+ltrim(@OESchedulesID)+','+ltrim(@eeClassID)+','+ltrim(@EmployersLocationID)+','+ltrim(@EmployersID)+',"'+ltrim(@BeginDate)+'","'+ltrim(@EndDate)+'", '+ltrim(@OEEmployerPlanInfoID)+',
											'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

										Exec (@cmd)
										If @@Error != 0  OR @@RowCount <= 0 
											GOTO RollbackTransaction
										If (@cmd is Null) OR (@cmd = "")
											GOTO RollbackTransaction
										Set @OESchedulesID = @OESchedulesID + 1
										Fetch Next from Csr_ForEmployersLocationList into @EmployersLocationID						
									END
									Close Csr_ForEmployersLocationList
									Deallocate Csr_ForEmployersLocationList
							END	
								GOTO CommitandComplete
				END
			Else If @AllProductsFlag = 1 and @OESchedulesID > 0
				BEGIN
					/**Set @cmd1= N''+' Select @NewOEScheduleProductsID = max(isnull(OEScheduleProductsID,0)) + 1 from '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts '
					Set @paramdef = N' @NewOEScheduleProductsID int Output '
					Exec sp_executesql @cmd1,@paramdef,@NewOEScheduleProductsID Output**/

					Set @cmd = 'Declare Csr_ForProductsList  Cursor For Select 	Distinct ProductsID from '+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions nyclo INNER JOIN '+ltrim(@CampDBName)+'.dbo.OESchedules oes
						ON oes.eeClassID = nyclo.eeClassID and oes.EmployersID = nyclo.EmployersID and oes.OESchedulesID = '+ltrim(@OESchedulesID)
					Exec (@cmd)
					Open Csr_ForProductsList
					Fetch Next from Csr_ForProductsList into @ProductsID

					While @@Fetch_Status = 0
						BEGIN
								Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts(ProductsID,OESchedulesID,AuditLogonID)
									Values('+ltrim(@ProductsID)+','+ltrim(@OESchedulesID)+','+ltrim(@AuditLogonID)+')'
								Exec (@cmd)
								If @@Error != 0  OR @@RowCount <= 0 
									GOTO RollbackTransaction
								If (@cmd is Null) OR (@cmd = "")
									GOTO RollbackTransaction

								Set @NewOEScheduleProductsID = @NewOEScheduleProductsID + 1
								Fetch Next from Csr_ForProductsList into @ProductsID
						END
						Close Csr_ForProductsList
						Deallocate Csr_ForProductsList
						GOTO CommitandComplete
				END
		END
		
RollBackTransaction:
	If @@TranCount > 0
		ROLLBACK TRANSACTION OESchedule_Create
	Set @ReturnCode = 1
/**	 if CURSOR_STATUS('global', 'Csr_ForEmployersLocationList') <> -3 
       deallocate Csr_ForEmployersLocationList
	 if CURSOR_STATUS('global', 'Csr_ForProductsList') <> -3 
       deallocate Csr_ForProductsList**/
	Goto ReturnResult
CommitandComplete:
If @@TranCount > 0
	COMMIT TRANSACTION OESchedule_Create
	Set @ReturnCode = 0
ReturnResult:
--Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO     
Grant Execute on stp_I_OESchedules to configuser
GO
 
       
