SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeEmpProductCarrier    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_AgeEmpProductCarrier]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_AgeEmpProductCarrier]
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeEmpProductCarrier    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure dbo.stp_U_AgeEmpProductCarrier
		@AgeEmpProdID int,
		@ProductsID int,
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
		@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/24/2002
	Created By		: Yogesh P
	Description		: This Procedure updates an existing record in the AgeEmpProductCarrier table

	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		: added new fields as a part of 5.5 release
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

Set @AgeEmpProdID = 23
Set @ProductsID = 108
Set @EmployersID = 2
Set @CarriersID = 1
Set @AgeField1ID = 1
Set @BeforeFlag = 0
Set @LaterofFlag = 0
Set @EmployerKey = "Tested"
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @AgeProductCount int
Declare @TableName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				Set @TableName = 'AgeEmpProductCarrier'
			Else if @NYFlag = 1
				Set @TableName = 'NextYearAgeEmpProductCarrier'
			Else
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END
				
			Set @cmd1 =N''+'Select @AgeProductCount = count(*) from  '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
				EmployersID = '+ltrim(@EmployersID)+' and ProductsID = '+ltrim(@ProductsID)+' and CarriersID = '+ltrim(@CarriersID)+' and AgeCalculationFlag = '+ltrim(@AgeCalculationFlag)+'  and AgeEmpProdID != '+ltrim(@AgeEmpProdID)			
			Set @paramdef =N' @AgeProductCount int Output'
			Exec sp_executesql @cmd1, @paramdef, @AgeProductCount Output

			If @AgeProductCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	AgeField1ID = '+isnull(ltrim(str(@AgeField1ID)),0)+',AgeField2ID = '+isnull(ltrim(str(@AgeField2ID)),0)+',
			AgeField3ID = '+isnull(ltrim(str(@AgeField3ID)),0)+',LaterofFlag = '+isnull(ltrim(str(@LaterofFlag)),0)+',
			BeforeFlag = '+isnull(ltrim(str(@BeforeFlag)),0)+',	EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+',AgeCalculationFlag = '+isnull(ltrim(str(@AgeCalculationFlag)),0)+'	
			Where	AgeEmpProdID = '+ltrim(@AgeEmpProdID)
--					print @cmd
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
 
