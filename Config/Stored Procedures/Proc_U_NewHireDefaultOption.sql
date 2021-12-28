SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_NewHireDefaultOption]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_NewHireDefaultOption]
GO

/**********************************************NOT IN USE**********************************************/
/**Create Procedure stp_U_NewHireDefaultOption
	@OptionsID int,
	@ProductsID int,
	@IsNewHireDefaultOption tinyint,
	@OptOutFlag tinyint,
	@AuditLogonID int,
	@NYFlag tinyint,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as


	*********COMMENT INFORMATION*******
	Creation Date 		: 7/8/2002
	Created By			: Yogesh P
	Description			: This Procedure updates the NewHireDefaultOption for the values in the Products\NextYearProducts table

	Modification Date	:
	Modified By			:
	Description			:


 Test Variable Definition
End Test Variable Definition

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500),@paramdef nvarchar(100)
Declare @ProductTypeCount int, @PreNewHireDefaultOptionID int,@PreCovLevelsID int,@CovCount int
Declare @Str1 varchar(10)
Declare @TableName varchar(50),@CovTableName varchar(50)
Set @Str1 = 'Null'
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @OptOutFlag is null
		Set @OptOutFlag = 0
		
	If @NYFlag = 0
		BEGIN
			Set @TableName = 'Products'
			Set @CovTableName = 'OptionsCoverageLevels'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearProducts'
			Set @CovTableName = 'NextYearOptionsCvgLevels'
		END
	Else 
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
	Set @cmd1 = N''+' Select @ProductTypeCount = Case eeProductTypeID When 9 then 1 When 10 then 1 Else 0 End ,@PreNewHireDefaultOptionID = NewHireDefaultOptionID, @PreCovLevelsID = NewHireDefaultCoverageID  from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' Where ProductsID = '+ltrim(@ProductsID)+''
	Set @paramdef = N' @ProductTypeCount int Output, @PreNewHireDefaultOptionID int Output, @PreCovLevelsID int Output '
	Exec sp_executesql @cmd1,@paramdef,@ProductTypeCount Output,@PreNewHireDefaultOptionID Output,@PreCovLevelsID Output

	If @PreCovLevelsID is NOT NULL
		begin
			Set @cmd1 = N''+' Select @CovCount = count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@CovTableName)+' Where OptionsID =
			'+ltrim(@OptionsID)+' and eeCoverageLevelsID =  '+isnull('"'+ltrim(@PreCovLevelsID)+'"',@Str1)+''
	
	
		--'+ltrim(@PreCovLevelsID)+''
		Set @paramdef = N' @CovCount int Output '
		Exec sp_executesql @cmd1, @paramdef, @CovCount Output
	end
Else
	Set @CovCount = 0

	--Select @ProductypeCOunt
--	Select @OptOutFlag
	--Select @CovCount

	If @IsNewHireDefaultOption = 1
		If (@ProductTypeCount >=  0 AND @OptOutFlag = 1) OR (@PreCovLevelsID is NOT NULL and @CovCount = 0 and @ProductTypeCount = 0 AND @OptOutFlag = 0) OR (@PreCovLevelsID is NULL and @ProductTypeCount = 0 AND @OptOutFlag = 0)
				GOTO UpdateCovNull
		Else If (@ProductTypeCount = 0 and @PreCovLevelsID is NOT NULL and @CovCount = 1)
				GOTO UpdateOpt
		Else
			BEGIN
				Set @ReturnCode = -1
				GOTO ReturnResult
			END 
	Else If @IsNewHireDefaultOption = 0
		If @PreNewHireDefaultOptionID = @OptionsID
			GOTO UpdateOptCovNull
		Else
			BEGIN
				Set @ReturnCode = -1
				GOTO ReturnResult
			END 
			
UpdateCovNull:
	Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			Set NewHireDefaultOptionID = '+ltrim(@OptionsID)+',
			NewHireDefaultCoverageID = '+ltrim(@Str1)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where ProductsID = '+ltrim(@ProductsID)
	GOTO ExecuteStmt
UpdateOptCovNull:
	Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
				Set NewHireDefaultOptionID = '+ltrim(@Str1)+',
				NewHireDefaultCoverageID = '+ltrim(@Str1)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+'
				Where ProductsID = '+ltrim(@ProductsID)
	GOTO ExecuteStmt				
UpdateOpt:
	Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'
			Set NewHireDefaultOptionID = '+ltrim(@OptionsID)+',
			AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where ProductsID = '+ltrim(@ProductsID)
ExecuteStmt:
	Exec (@cmd)
	If @@Error != 0 OR @@RowCount <= 0
		Set @ReturnCode = 1
	Else
		Set @ReturnCode = 0
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_NewHireDefaultOption to configuser
GO
 
**/