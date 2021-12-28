SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_DefaultProductCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_DefaultProductCoverage]
GO
Create Procedure stp_M_DefaultProductCoverage
	@ProductsID int,
	@EmployersID int,
	@ProcessOrder int,
	@DefaultOptionsID int,
	@DefaultCoverageLevelsID int,
	@DefaultCoverageAmount decimal(18,8) = NULL,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@IsConfigured tinyint = 0,
	@NYFlag tinyint = 0,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/22/2003
	Created By		: Yogesh
	Description		: This procedure modifies the data present in the Table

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
Declare @ProductTableName varchar(50)
Declare @TableName varchar(50)
Declare @DefaultCoverageCount int
Declare @CoverageProcessOrder int
Declare @eeProductTypeID  int
Declare @Count int

Set @Str1 = 'Null'
Set @ReturnCode = 1


BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			If @NYFlag = 0
				BEGIN
					Set @ProductTableName = 'Products'
					Set @TableName = 'DefaultProductCoverage'
				END
			Else If @NYFlag = 1
				BEGIN
					Set @ProductTableName = 'NextYearProducts'
					Set @TableName = 'NextYearDefaultProductCoverage'
				END

			Set @cmd1 = N''+' Select @eeProductTypeID  = eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' Where ProductsID = '+ltrim(@ProductsID)
			Set @paramdef = N' @eeProductTypeID int Output '
			Exec sp_executesql @cmd1,@paramdef,@eeProductTypeID Output

			If @eeProductTypeID IN (1,3,5,6)
				Set @DefaultCoverageLevelsID = NULL
	
			If @eeProductTypeID in (2,4,11)
				Set @DefaultCoverageAmount = 0
	
			Set @cmd1 = N''+' Select @DefaultCoverageCount  = count(*),@CoverageProcessOrder = ProcessOrder  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and DefaultOptionsID = '+ltrim(@DefaultOptionsID)+'
			and EmployersID = '+ltrim(@EmployersID)+' Group By ProcessOrder '
			Set @paramdef = N' @DefaultCoverageCount int Output, @CoverageProcessOrder int Output '
			Exec sp_executesql @cmd1,@paramdef,@DefaultCoverageCount Output,@CoverageProcessOrder Output
	
			/** On 02/14/2003 **/
			If @DefaultCoverageCount is null 
		 		Set @DefaultCoverageCount = 0
		 	/**/
		 	
			If @DefaultCoverageCount > 0 and @IsConfigured = 2 
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			Else
				BEGIN
					If @CoverageProcessOrder != @ProcessOrder
						BEGIN
							Set @cmd1 = N''+' Select @Count = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+'
							and ProcessOrder = '+ltrim(@ProcessOrder)+' and DefaultOptionsID != '+ltrim(@DefaultOptionsID)
							Set @paramdef = N' @Count int Output'
							Exec sp_executesql @cmd1,@paramdef,@Count Output

							If @Count > 0
								BEGIN
									Set @ReturnCode = 3
									GOTO ReturnResult
								END
						END
				END
		
				
			If ((@IsConfigured = 2) and (@DefaultCoverageCount = 0))
				Begin
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+
				'(ProductsID,EmployersID,ProcessOrder,DefaultOptionsID,DefaultCoverageLevelsID,DefaultCoverageAmount,EmployerKey,AuditLogonID)
				Values('+ltrim(@ProductsID)+','+ltrim(@EmployersID)+','+ltrim(@ProcessOrder)+','+ltrim(@DefaultOptionsID)+
				','+isnull(ltrim(@DefaultCoverageLevelsID),@Str1)+','+isnull(ltrim(@DefaultCoverageAmount),0)+
				','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+')'
				End
			Else If ((@IsConfigured = 3) and (@DefaultCoverageCount > 0))
				Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Set ProcessOrder= '+ltrim(@ProcessOrder)+', DefaultCoverageLevelsID = '+isnull(ltrim(@DefaultCoverageLevelsID),@Str1)+',
				DefaultOptionsID = '+ltrim(@DefaultOptionsID)+',
				DefaultCoverageAmount = '+isnull(ltrim(@DefaultCoverageAmount),0)+',EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+' Where ProductsID = '+ltrim(@ProductsID)+' and EmployersID = '+ltrim(@EmployersID)+' 
				and DefaultOptionsID = '+ltrim(@DefaultOptionsID)
			Else If ((@IsConfigured = 4) and (@DefaultCoverageCount > 0))
				Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+' and DefaultOptionsID = '+ltrim(@DefaultOptionsID)+'
				 and EmployersID = '+ltrim(@EmployersID)
				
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
Grant Execute on stp_M_DefaultProductCoverage to configuser
GO       
