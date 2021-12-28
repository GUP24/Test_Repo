SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_WaitingRuleClassList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_WaitingRuleClassList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_WaitingRuleClassList]
GO


/****** Object:  Stored Procedure dbo.stp_S_WaitingRuleClassList    Script Date: 05/01/2002 3:08:19 PM ******/

Create Procedure dbo.stp_S_WaitingRuleClassList
	@ProductsID int,
	@NYFlag tinyint= 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/17/2002
	Created By		:  Yogesh P
	Description		: This Procedure returns a List of eligible classes for a specific Products

	Modification Date	:  3/11/2009
	Modified By		: Subhash
	Description		: HSA (eeProdtypeid 14) supported products selected for rel 9.05
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @ProductsID = 16
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @TableName varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)
Declare @eeProductTypeID int
Declare @EmployersID int
Declare @ProductTableName varchar(50)
Declare @OptionsTableName varchar(50)
Declare @ProdID nvarchar(100)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
	begin
		Set @TableName = 'ClassesOptions'
		Set @ProductTableName = 'Products'
		Set @OptionsTableName = 'Options'
	end
	Else If @NYFlag = 1
	begin
		Set @TableName = 'NextYearClassesOptions'
		Set @ProductTableName = 'NextYearProducts'
		Set @OptionsTableName = 'NextYearOptions'
	end
	Else
	begin
		Set @TableName = 'ClassesOptions'
		Set @ProductTableName = 'Products'
		Set @OptionsTableName = 'Options'
	end


	Set @cmd1 = N''+' Select @eeProductTypeID  = eeProductTypeID, @EmployersID = EmployersID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+' Where ProductsID = '+ltrim(@ProductsID)
	Set @paramdef = N' @eeProductTypeID int Output, @EmployersID int Output '
	Exec sp_executesql @cmd1,@paramdef,@eeProductTypeID Output, @EmployersID Output

	If (@eeProductTypeID = 14) --hsa
	begin
		set @ProdID = ''
		
		Set @cmd1 = N'' +' Select @ProdID = '+ltrim(@ProdID)+ '+","+ PRDID from 
					(select distinct cast(p.productsid as varchar(5)) PRDID from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o 
					Inner Join '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName) +' p on p.ProductsID = o.ProductsID 
					Where o.HighDeductibleFlag = 1 and p.EmployersID = '+ltrim(@Employersid)+' and p.eeProductTypeID = 2) T1'
		Set @paramdef = N' @ProdID varchar(100) Output'
		Exec sp_executesql @cmd1,@paramdef,@ProdID Output

		select @ProdID = Right(@ProdID, Len(@ProdID)-1)
		select @ProdID = '('+@ProdID+')'
	end
	Else
		Set @ProdID = '('+ltrim(@ProductsID)+')'

	Set @cmd = 'Select Distinct clo.eeClassID,convert(varchar(50),clo.eeClassID)'+'+"-"+'+'cl.ClassName as ClassName from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' clo 
			  INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes  cl ON cl.EmployersID = clo.EmployersID and cl.eeClassID = clo.eeClassID
			Where clo.ProductsID in '+ltrim(@ProdID)+' Order By clo.eeClassID'

	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 


