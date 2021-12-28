SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OptionLevelsDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OptionLevelsDetails]
GO

Create Procedure dbo.stp_S_OptionLevelsDetails
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@LevelFlag tinyint,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 2/25/2002
	Created By		: Yogesh
	Description		: This Procedure returns the details of a specific Option Level and its associated sublevel configuration

	Modification Date	Modified By	Description	
	------------------------------------------------------------------------------------------------------------------------------------
	3/1/2004		SD		Added New Columns in Select
**/

/** Test Variable Definition
Declare	@EmployersID int
Declare	@ProductsID int
Declare	@OptionsID int
Declare	@LevelFlag tinyint
Declare	@NYFlag tinyint 
Declare	@CNFServerInfoID int

Set @EmployersID = 73
Set @ProductsID = 680
Set @OptionsID = 1784
Set @LevelFlag = 1
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @ProductTableName varchar(50)
Declare @OptionTableName varchar(50)
Declare @TableName varchar(50)
Declare @OptionsLevelsTableName varchar(50)
Declare @cmd1 nvarchar(1000),@paramdef nvarchar(100)
Declare @LevelTypeFlag tinyint
BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

		If @NYFlag = 0
			BEGIN
				Set @ProductTableName = 'Products' 
				Set @OptionTableName =  'Options'
				Set @TableName = 'OptionsLevelsText'
				Set @OptionsLevelsTableName  = 'OptionsLevels'
			END
		Else If @NYFlag = 1
			BEGIN
				Set @ProductTableName = 'NextYearProducts'
				Set @OptionTableName = 'NextYearOptions'
				Set @TableName = 'NextYearOptionsLevelsText'
				Set @OptionsLevelsTableName  = 'NextYearOptionsLevels'
			END

		Set @cmd1 = N''+' if Exists (Select * from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID =  '+ltrim(@EmployersID)+' and LevelTypeFlag = 1)
			Set @LevelTypeFlag = 1 Else	
			begin
				if Exists (Select * from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  Where ProductsID = '+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)+' and EmployersID =  '+ltrim(@EmployersID)+' and LevelTypeFlag = 2 )
					Set @LevelTypeFlag = 2 Else	Set @LevelTypeFlag = 0
			end '
		Set @paramdef = N' @LevelTypeFlag tinyint Output '
		Exec sp_executesql @cmd1,@paramdef,@LevelTypeFlag Output


	Set @cmd =  ' Select p.EmployersID,p.ProductsID,p.ProductName,o.OptionsID,o.OptionName,olt.LevelFlag,olt.LevelText,olt.LevelTypeFlag,olt.AuditLogonID,olt.EmployerKey as PlanBaff, olt.EOIProcessFlag, olt.EOIAmountFlag, olt.EOIPermittedAmount, olt.NewHireEOIPermittedAmount, 
	ol.OptionsLevelsID,ol.LevelName,ol.LevelDisplayOrder,ol.LevelProcessOrder,ol.MinimumVolume,ol.MaximumVolume,ol.MaxVolSalMultiple,ol.IncrementalAmount,'+ltrim(@LevelTypeFlag)+' as LevelStatus,
	ol.Employerkey as LevelBaff, ol.NewHireMinimumVolume, ol.NewHireMaximumVolume, 
	Case isnull(olt.LevelFlag,0) When 0 Then 0 Else 1 End as IsConfigured
	from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionTableName)+' o INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p
	ON o.ProductsID = p.ProductsID and o.EmployersID = p.EmployersID
	LEFT OUTER JOIN ('+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' olt INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsLevelsTableName)+' ol ON 
	olt.ProductsID = ol.ProductsID and olt.EmployersID = ol.EmployersID and olt.OptionsID = ol.OptionsID and olt.LevelFlag = ol.LevelFlag)
	ON o.ProductsID = olt.ProductsID and o.OptionsID = olt.OptionsID and o.EmployersID = olt.EmployersID and olt.LevelFlag = '+ltrim(@LevelFlag)+'
	Where o.ProductsID = '+ltrim(@ProductsID)+' and o.OptionsID= '+ltrim(@OptionsID)+' and o.EmployersID = '+ltrim(@EmployersID)+' 
	Order By p.ProductName,o.OptionName'


	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
