SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_OptionsCoverageLevels    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_OptionsCoverageLevels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_OptionsCoverageLevels]
GO


/****** Object:  Stored Procedure dbo.stp_I_OptionsCoverageLevels    Script Date: 05/01/2002 3:06:56 PM ******/

CREATE Procedure dbo.stp_I_OptionsCoverageLevels
	@eeCoverageLevelsID int,
	@OptionsID int,
	@ProductsID int,
	@EmployersID int,
	@CoverageName varchar(50),
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint = 0,
	@CoverageDisplayOrder int,
	@MinMonthHSAAmount decimal(18,2) = Null,
	@MaxMonthHSAAmount decimal(18,2) = Null,
	@EmployerHSAContribution decimal(18,2) = Null,
	@ReturnCode int Output

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/23/2002
	Created By		: Yogesh P
	Description		: This procedure inserts a new record in the OptionsCoverageLevels table

	Modification Date	: 1/2/2003
	Modified By		: yOGESH p
	Description		: The procedure checks whether the Coverage Tier is already configured for the current option. 
		if it finds a record it exits the process of creating a new one.
		
	Modification Date	: 1/8/2003
	Modified By		:  Yogesh
	Description		:  Added CoverageDisplayOrder to the statement. The NewHireDefaultCoverage Logic is no longer required as the field is 
									not present in the table. Transaction processing is no longer required as there is only a single table operation

	Modification Date	:  3/10/2009
	Modified By		: Subhash
	Description		: Added new fields for rel 9.05
**/

/** Test Variable Definition
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint 
DECLARE	@ReturnCode int 
DECLARE	@NewID int


Set @AuditLogonID = 2
Set @CNFServerInfoID = 1
Set @NYFlag = 2
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
--Declare @ProductsTableName varchar(50)
Declare @TableName varchar(50)
--Declare @TransactionName varchar(50)
Declare @CoverageCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
--Set @TransactionName = object_name(@@ProcID)
BEGIN
	SET NOCOUNT ON
--	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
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
				OptionsID = '+ltrim(@OptionsID)+' and CoverageName = "'+ltrim(@CoverageName)+'"'
			Set @paramdef = N' @CoverageCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageCount Output
			
			If @CoverageCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			/** Added Output Keyword to the statement **/
			Set @cmd1 = N''+' Select @CoverageCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' 
				Where OptionsID = '+ltrim(@OptionsID)+' and eeCoverageLevelsID = '+ltrim(@eeCoverageLevelsID)
			Set @paramdef = N' @CoverageCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageCount Output
			
			If @CoverageCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
			/** Chefcks for the Unique DisplayOrder **/
			Set @cmd1 = N''+' Select @CoverageCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Where OptionsID = '+ltrim(@OptionsID)+' and CoverageDisplayOrder  = '+ltrim(@CoverageDisplayOrder)
			Set @paramdef = N' @CoverageCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@CoverageCount Output
			
			If @CoverageCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			
			/* Start of Transaction */
			/** Transaction not required as processing only on one table **/
--			BEGIN TRANSACTION  @TransactionName
			/** Added CoverageDisplayOrder for the  Insert Statement **/
			
			/** On 02/12/2003 **/
			/** (eeCoverageLevelsID,OptionsID,EmployersID,CoverageName,@CoverageDisplayOrder, **/
			
			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
					(eeCoverageLevelsID,OptionsID,EmployersID,CoverageName,CoverageDisplayOrder,
					EmployerKey,AuditLogonID, MinMonthHSAAmount, MaxMonthHSAAmount, EmployerHSAContribution)
					Values	('+ltrim(@eeCoverageLevelsID)+','+ltrim(@OptionsID)+',
					'+ltrim(@EmployersID)+',"'+ltrim(@CoverageName)+'",'+ltrim(@CoverageDisplayOrder)+',
					'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+',
					'+isnull('"'+ltrim(@MinMonthHSAAmount)+'"',@Str1)+','+isnull('"'+ltrim(@MaxMonthHSAAmount)+'"',@Str1)+','+isnull('"'+ltrim(@EmployerHSAContribution)+'"',@Str1)+' )'

				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0 
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

	/** Not In Use **/
	/**			If @IsDefault = 1
					BEGIN
						Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'
								Set 	NewHireDefaultCoverageID = '+ltrim(@eeCoverageLevelsID)+',
									AuditLogonID = '+ltrim(@AuditLogonID)+'
								Where ProductsID = '+ltrim(@ProductsID)+' and
									EmployersID = '+ltrim(@EmployersID)
						Exec (@cmd)

						If @@Error != 0  OR @@RowCount <= 0 
							GOTO RollbackTransaction
						If (@cmd is Null) OR (@cmd = "")
							GOTO RollbackTransaction

					END				**/

				Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END			

RollBackTransaction:
--	if @@Trancount > 0
--		ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
--	if @@Trancount > 0
--		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
	GOTO ReturnResult
	ReturnResult:
--	Set XACT_ABORT OFF
--	Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

 
