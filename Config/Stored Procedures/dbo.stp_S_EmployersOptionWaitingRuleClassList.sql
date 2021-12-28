SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_S_EmployersOptionWaitingRuleClassList
	@OptionsID int,
	@NYFlag tinyint= 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2009
	Created By		:  Subhash
	Description		: This Procedure returns a List of eligible classes for a specific Products

	Modification Date	:  
	Modified By		: 
	Description		: 
**/

/** Test Variable Definition
Declare @OptionsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @OptionsID = 8827
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(8000)
Declare @TableName varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @eeProductTypeID int
Declare @EmployersID int
Declare @ProductTableName varchar(50)
Declare @OptionsTableName varchar(50)
Declare @DependencyProductTable varchar(50)
Declare @OptID nvarchar(100)
Declare @ProductsID int

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
	begin
		Set @TableName = 'ClassesOptions'
		Set @ProductTableName = 'Products'
		Set @OptionsTableName = 'Options'
		Set @DependencyProductTable = 'DependencyProducts'
	end
	Else If @NYFlag = 1
	begin
		Set @TableName = 'NextYearClassesOptions'
		Set @ProductTableName = 'NextYearProducts'
		Set @OptionsTableName = 'NextYearOptions'
		Set @DependencyProductTable = 'NextYearDependencyProducts'
	end
	Else
	begin
		Set @TableName = 'ClassesOptions'
		Set @ProductTableName = 'Products'
		Set @OptionsTableName = 'Options'
		Set @DependencyProductTable = 'DependencyProducts'
	end


	Set @cmd1 = N''+' Select @eeProductTypeID  = p.eeProductTypeID, @ProductsID = p.ProductsID, @EmployersID = p.EmployersID 
					from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' p 
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o ON p.ProductsID = o.ProductsID 
					Where OptionsID = '+ltrim(@OptionsID)

	Set @paramdef = N' @eeProductTypeID int Output, @ProductsID int Output, @EmployersID int Output '
	Exec sp_executesql @cmd1,@paramdef,@eeProductTypeID Output, @ProductsID output, @EmployersID Output

	If (@eeProductTypeID = 14) --hsa
		Set @cmd = ' Select Distinct clo.eeClassID,convert(varchar(50),clo.eeClassID)'+'+"-"+'+'cl.ClassName as ClassName 
					from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' clo 
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes  cl ON cl.EmployersID = clo.EmployersID and cl.eeClassID = clo.eeClassID 
					Where clo.OptionsID in 
						(select distinct o.optionsid from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o 
						Inner Join '+ltrim(@CampDBName)+'.dbo.'+ltrim(@DependencyProductTable) +' p on p.DependencyOptionsID = o.OptionsID 
						Where o.HighDeductibleFlag = 1 and p.PrimaryOptionsID = '+ltrim(@Optionsid)+')
					Order By clo.eeClassID'
	Else
		Set @cmd = 'Select Distinct clo.eeClassID,convert(varchar(50),clo.eeClassID)'+'+"-"+'+'cl.ClassName as ClassName 
				from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' clo 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes  cl ON cl.EmployersID = clo.EmployersID and cl.eeClassID = clo.eeClassID 
				Where clo.OptionsID = '+ltrim(@OptionsID)+'
				Order By clo.eeClassID'
	--SELECT @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 


