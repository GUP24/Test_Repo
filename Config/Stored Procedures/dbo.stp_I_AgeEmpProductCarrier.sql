SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeEmpProductCarrier    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_AgeEmpProductCarrier]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_AgeEmpProductCarrier]
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeEmpProductCarrier    Script Date: 05/01/2002 3:06:55 PM ******/
Create Procedure dbo.stp_I_AgeEmpProductCarrier
	@AgeEmpProdID int = Null,
	@ProductsID int ,
	@EmployersID int,
	@CarriersID int,
	@AgeField1ID int = 0,
	@AgeField2ID int = 0,
	@AgeField3ID int = 0,
	@LaterofFlag tinyint = 0,
	@BeforeFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@AgeCalculationFlag tinyint = 0,
	@ReturnCode int Output,
	@NewID int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date	:  3/24/2002
	Created By		: Yogesh P
	Description		:  This Procedure inserts a new record in the AgeEmpProductCarrier table

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		:  added 5.5 related changes to the stored procedure. if the agecalculationflag = 0 and there is no record 
						with agecalculationflag = 1 then it inserts one more recordwith agecalculationflag = 1
/* The code that handled the simultaneous configuration of CY and NY has been removed. This Procedure will handle only one case at a time
	-- 11/14/2002*/
	
**/

/** Test Variable Definition
DECLARE	@AgeEmpProdID int
DECLARE	@ProductsID int 
DECLARE	@EmployersID int
DECLARE	@CarriersID int
DECLARE	@AgeField1ID int
DECLARE	@AgeField2ID int
DECLARE	@AgeField3ID int
DECLARE	@LaterofFlag tinyint
DECLARE	@BeforeFlag tinyint 
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int
DECLARE	@NewID int 
declare @AgeCalculationFlag tinyint
Set @ProductsID = 1105
Set @EmployersID = 37
Set @CarriersID = 9
Set @AgeField1ID = 7
Set @BeforeFlag = 0
Set @LaterofFlag = 0
Set @EmployerKey = "Test"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 0
set @AgeCalculationFLag = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @AgeProductCount int
Declare @NewAgeEmpProdID int
Declare @TableName varchar(50)
Declare @RecordCount int, @AgeReturnCode int, @AgeNewID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0
	
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'AgeEmpProductCarrier'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearAgeEmpProductCarrier'		
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = 0
					GOTO ReturnResult
				END
				
			Set @cmd1 =N''+'Select @AgeProductCount = count(*) from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
					EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+' and CarriersID = '+ltrim(@CarriersID)+' and AgeCalculationFlag = '+ltrim(@AgeCalculationFlag)			
			Set @paramdef =N' @AgeProductCount int Output'
			Exec sp_executesql @cmd1, @paramdef, @AgeProductCount Output

			If @AgeProductCount > 0
				BEGIN
					if @AgeCalculationFlag = 1 
						BEGIN
							Set @cmd1 = N''+' select @NewAgeEmpProdID = AgeEmpProdID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
							EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+' and CarriersID = '+ltrim(@CarriersID)+' and AgeCalculationFlag = 1'
							Set @paramdef = N' @NewAgeEmpProdID int Output '
							Exec sp_executesql @cmd1,@paramdef,@NewAgeEmpProdID Output

							Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
							Set	AgeField1ID = '+isnull(ltrim(str(@AgeField1ID)),0)+',AgeField2ID = '+isnull(ltrim(str(@AgeField2ID)),0)+',
							AgeField3ID = '+isnull(ltrim(str(@AgeField3ID)),0)+',LaterofFlag = '+isnull(ltrim(str(@LaterofFlag)),0)+',
							BeforeFlag = '+isnull(ltrim(str(@BeforeFlag)),0)+',	EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
							AuditLogonID = '+ltrim(@AuditLogonID)+',AgeCalculationFlag = '+isnull(ltrim(str(@AgeCalculationFlag)),0)+'	
							Where	AgeEmpProdID = '+ltrim(@NewAgeEmpProdID)
--							print @cmd
							Exec (@cmd)
							If @@Error != 0 OR @@RowCount <= 0
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction				
							goto CommitandComplete
						END
					Else
						BEGIN
							Set @ReturnCode = 2
							Set @NewID = 0
							GOTO ReturnResult
						END
				END

				Set @cmd1 = N''+' select @NewAgeEmpProdID = max(MaxID) from (select isnull(max(AgeEmpProdID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier 
					union select isnull(max(AgeEmpProdID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier) As MaxIDs'
				Set @paramdef = N' @NewAgeEmpProdID int Output '
				Exec sp_executesql @cmd1,@paramdef,@NewAgeEmpProdID Output

				If @NewAgeEmpProdID is NULL
					Set @NewAgeEmpProdID = 1

				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				(AgeEmpProdID,ProductsID,EmployersID,CarriersID,AgeField1ID,
				AgeField2ID,	AgeField3ID,LaterofFlag,BeforeFlag,EmployerKey,AuditLogonID,AgeCalculationFlag)
				Values	('+ltrim(@NewAgeEmpProdID)+',	'+ltrim(@ProductsID)+','+ltrim(@EmployersID)+',
				'+ltrim(@CarriersID)+','+isnull(str(ltrim(@AgeField1ID)),0)+','+isnull(str(ltrim(@AgeField2ID)),0)+',			
				'+isnull(str(ltrim(@AgeField3ID)),0)+','+isnull(str(ltrim(@LaterofFlag)),0)+','+isnull(str(ltrim(@BeforeFlag)),0)+',
				'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+','+ltrim(@AgeCalculationFlag)+' )'
				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0 
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				if @AgeCalculationFlag = 0
					BEGIN
						Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
							ProductsID = '+ltrim(@ProductsID)+' and CarriersID = '+ltrim(@CarriersID)+'  and AgeCalculationFlag = 1 '
						Set @paramdef = N' @RecordCount int Output '
						Exec sp_executesql @cmd1,@paramdef,@RecordCount Output
						
						if @RecordCount  = 0
							BEGIN

								Set @cmd1 = N''+' select @NewAgeEmpProdID = max(MaxID) from (select isnull(max(AgeEmpProdID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.AgeEmpProductCarrier 
									union select isnull(max(AgeEmpProdID),0) + 1 as MaxID from '+ltrim(@CampDBName)+'.dbo.NextYearAgeEmpProductCarrier) As MaxIDs'
								Set @paramdef = N' @NewAgeEmpProdID int Output '
								Exec sp_executesql @cmd1,@paramdef,@NewAgeEmpProdID Output

								If @NewAgeEmpProdID is NULL
									Set @NewAgeEmpProdID = 1
							
								Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
								(AgeEmpProdID,ProductsID,EmployersID,CarriersID,AgeField1ID,
								AgeField2ID,	AgeField3ID,LaterofFlag,BeforeFlag,EmployerKey,AuditLogonID,AgeCalculationFlag)
								Values	('+ltrim(@NewAgeEmpProdID)+',	'+ltrim(@ProductsID)+','+ltrim(@EmployersID)+',
								'+ltrim(@CarriersID)+','+isnull(str(ltrim(@AgeField1ID)),0)+','+isnull(str(ltrim(@AgeField2ID)),0)+',			
								'+isnull(str(ltrim(@AgeField3ID)),0)+','+isnull(str(ltrim(@LaterofFlag)),0)+','+isnull(str(ltrim(@BeforeFlag)),0)+',
								'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+',1)'
								Exec (@cmd)
								If @@Error != 0  OR @@RowCount <= 0 
									GOTO RollbackTransaction
								If (@cmd is Null) OR (@cmd = "")
									GOTO RollbackTransaction
							END
					END
							

				Goto CommitandComplete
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
		Set @NewID = @NewAgeEmpProdID
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

