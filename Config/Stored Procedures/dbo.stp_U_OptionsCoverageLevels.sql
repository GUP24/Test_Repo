SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_OptionsCoverageLevels    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_OptionsCoverageLevels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OptionsCoverageLevels]
GO


/****** Object:  Stored Procedure dbo.stp_U_OptionsCoverageLevels    Script Date: 05/01/2002 3:09:18 PM ******/

Create Procedure dbo.stp_U_OptionsCoverageLevels
		@eeCoverageLevelsID int,
		@OptionsID int,
		@ProductsID int,
		@EmployersID int,
		@CoverageName varchar(50),
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@CoverageDisplayOrder int ,
		@MinMonthHSAAmount decimal(18,2) = Null,
		@MaxMonthHSAAmount decimal(18,2) = Null,
		@EmployerHSAContribution decimal(18,2) = Null,
		@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/23/2002
	Created By		: Yogesh P
	Description		:  This Procedure updates the Existing CoverageLevel Definition.

	Modification Date	: 1/8/2003
	Modified By		: Yogesh
	Description		: Added CoverageDisplayOrder to the Update statement and verified whether the displayorder is unique for the Option.
		Removed NewHireDefaultCoverage logic. Removed transaction processing as operation is on a single table

	Modification Date	:  3/10/2009
	Modified By		: Subhash
	Description		: Added new fields for rel 9.05
**/

/** Test Variable Definition

DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 

Set @EmployerKey = "CNFGCL"
Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
--Declare @ProductsTableName varchar(50)
--Declare @DefaultCount int
--Declare @TransactionName varchar(50)
Declare @CoverageCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
--Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
			If @NYFlag = 0
				BEGIN
					Set @TableName = 'OptionsCoverageLevels'
--					Set @ProductsTableName = 'Products'
				END
			Else if @NYFlag = 1
				BEGIN
					Set @TableName = 'NextYearOptionsCvgLevels'
--					Set @ProductsTableName = 'NextYearProducts'
				END
			Else 
				BEGIN
					Set @ReturnCode = -1
					GOTO ReturnResult
				END

			/* Coverage Name unique within an Option */
			Set @cmd1 = N''+' Select @CoverageCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where
				OptionsID = '+ltrim(@OptionsID)+' and CoverageName = "'+ltrim(@CoverageName)+'" and eeCoverageLevelsID != '+ltrim(@eeCoverageLevelsID)
			Set @paramdef = N' @CoverageCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageCount Output
			
			If @CoverageCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			
			/** Checks for the Unique DisplayOrder **/
			Set @cmd1 = N''+' Select @CoverageCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Where OptionsID = '+ltrim(@OptionsID)+' and CoverageDisplayOrder  = '+ltrim(@CoverageDisplayOrder)+' and eeCoverageLevelsID != '+ltrim(@eeCoverageLevelsID)
			Set @paramdef = N' @CoverageCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageCount Output

			If @CoverageCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
--			BEGIN TRANSACTION	@TransactionName
			/** Updated statement for the CoverageDisplayOrder **/
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
			Set	CoverageName = "'+ltrim(@CoverageName)+'",EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
			CoverageDisplayOrder = '+ltrim(@CoverageDisplayOrder)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+', MinMonthHSAAmount='+isnull('"'+ltrim(@MinMonthHSAAmount)+'"',@Str1)+',MaxMonthHSAAmount='+isnull('"'+ltrim(@MaxMonthHSAAmount)+'"',@Str1)+',EmployerHSAContribution='+isnull('"'+ltrim(@EmployerHSAContribution)+'"',@Str1)+
			' Where	 eeCoverageLevelsID = '+ltrim(@eeCoverageLevelsID)+' and
			EmployersID = '+ltrim(@EmployersID)+' and OptionsID = '+ltrim(@OptionsID)

			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			/**If @IsDefault =  1
				BEGIN
					Set @cmd = ""

					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'
						Set 	NewHireDefaultCoverageID = '+ltrim(@eeCoverageLevelsID)+',
							AuditLogonID = '+ltrim(@AuditLogonID)+' 
							Where ProductsID = '+ltrim(@ProductsID)+' and
							EmployersID  =  '+ltrim(@EmployersID)

					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END
			Else If @IsDefault = 0
				BEGIN
					Set @cmd1 = N''+' Select @DefaultCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' WHere
								ProductsID = '+ltrim(@ProductsID)+' and NewHireDefaultCoverageID = '+ltrim(@eeCoverageLevelsID)
					Set @paramdef = N' @DefaultCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@DefaultCount Output

					If @DefaultCount > 0
						BEGIN
							Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'
								Set 	NewHireDefaultCoverageID = '+ltrim(@Str1)+',
									AuditLogonID = '+ltrim(@AuditLogonID)+' 
									Where ProductsID = '+ltrim(@ProductsID)+' and
									EmployersID  =  '+ltrim(@EmployersID)
							Exec (@cmd)
							If @@Error != 0 OR @@RowCount <= 0
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
						END							
				END**/
			
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
--	If @@Trancount > 0
--		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
--	If @@Trancount > 0
--		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
ReturnResult:
--Set XACT_ABORT OFF
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 


