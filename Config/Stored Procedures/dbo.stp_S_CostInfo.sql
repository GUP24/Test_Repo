SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_CostInfo    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CostInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CostInfo]
GO
/****** Object:  Stored Procedure dbo.stp_S_CostInfo    Script Date: 05/01/2002 3:08:17 PM ******/
CREATE Procedure dbo.stp_S_CostInfo
	@EmployersID int,
	@ProductsID int,
	@KeyCombinationID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/26/2002
	Created By		: Yogesh P
	Description		:This Procedure returns the complete Cost Definitions done for the Product.

	Modification Date	: 2/27/2003
	Modified By		: yogesh
	Description		: added the Product type  11 for Cost List
	
	Modification Date	: 3/1/2004
	Modified By		: yogesh
	Description		: added 5.5 changes

**/

/** Test Variable Definition
declare @EmployersID int
declare @ProductsID int
declare @KeyCombinationID int
declare @NYFlag tinyint
declare @CNFServerInfoID int

set @EmployersID = 1
set @ProductsID = 5
set @KeyCombinationID = 1
Set @CNFServerInfoID = 1
Set @NYFlag = 0
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Declare @eeTableKeysID int
Declare @SQLString varchar(500)
Declare @SQLConnect varchar(6500)
Declare @FinalSQL varchar(8000)
Declare @HeadingCount int
Declare @HeadingName varchar(50)
Declare @HeadingValueName varchar(50)
Declare @Text1 varchar(1500)
Declare @SQLString1 varchar (1000)
Declare @FinalText varchar(5000)
Declare @OrderBySQL varchar(500)
Declare @FVTableName varchar(50)
Declare @FVCTableName varchar(50)
Declare @TableKeysCount int
set @HeadingCount = 1
Set @OrderBySQL = ""

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @FVTableName = 'FormulaValues'
			Set @FVCTableName = 'FormulaValuesCosts'
		END
	Else if @NYFlag = 1
		BEGIN
			Set @FVTableName = 'NextYearFormulaValues'
			Set @FVCTableName = 'NextYearFormulaValCosts'
		END
	Else
		BEGIN
			Set @FVTableName = 'FormulaValues'
			Set @FVCTableName = 'FormulaValuesCosts'
		END

	Set @SQLString = 'Select DISTINCT fl.Formulavaluesid,fl.Productsid,fl.Employersid,'

	Set @cmd = 'Declare Csr_CostInfoSheet Cursor STATIC for
				Select  kc.eeTableKeysID from '+ltrim(@CampDBName)+'.dbo.KeyCombination kc INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeTableKeys eetk
				ON  kc.eeTableKeysID =  eetk.eeTableKeysID  Where KeyCombinationID = '+ltrim(@KeyCombinationID)+' Order By eetk.KeyProcessOrder'
	Exec (@cmd)
	Open Csr_CostInfoSheet
	Fetch Next from Csr_CostInfoSheet into @eeTableKeysID

	While @@Fetch_Status = 0
		BEGIN

		set @HeadingName = 'Key'+ cast(@HeadingCount as varchar(10))
		set @HeadingValueName = @HeadingName + 'Name'		
		if @HeadingCount = 1
			set @SQLConnect = ' (SELECT fk.KeyValue from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVTableName)+'  fk where fk.ProductsID =  '+ltrim(@ProductsID)+' and fk.EmployersID = '+ltrim(@EmployersID)+' and
						fk.KeyCombinationID = '+ltrim(@KeyCombinationID)+' and fk.eeTableKeysID = '+ltrim(@eeTableKeysID)+' and fk.Formulavaluesid = fl.formulavaluesid) as '+ltrim(@HeadingName)+' , '
		else
			set @SQLConnect =''+ltrim(@SQLConnect)+' (SELECT fk.KeyValue from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVTableName)+' fk where fk.ProductsID =  '+ltrim(@ProductsID)+' and fk.EmployersID = '+ltrim(@EmployersID)+' and
					fk.KeyCombinationID = '+ltrim(@KeyCombinationID)+' and fk.eeTableKeysID = '+ltrim(@eeTableKeysID)+' and fk.Formulavaluesid = fl.formulavaluesid) as '+ltrim(@HeadingName)+' , '

		iF @eeTableKeysID = 4
			BEGIN
				Set @cmd = ""
				Set @cmd1 = ""
				Set @paramdef = ""
		
				Set @cmd = 'Select @TableKeysCount = count(*) from '+ltrim(@CampDBName)+'.dbo.KeyCombination 
							Where eeTableKeysID = 2 and KeyCombinationID = '+ltrim(@KeyCombinationID)
				Set @cmd1 = N''+ltrim(@cmd)+''
				Set @paramdef  = N' @TableKeysCount int Output '
				Exec sp_executesql @cmd1, @paramdef, @TableKeysCount Output
					
				if @TableKeysCount > 0
					Select @Text1 = Query from CNF_CostQuery_SYS Where eeTableKeysID = @eeTableKeysID and DependencyID = 2 and NYFlag = @NYFlag and FunctionID = 2
				Else
					Select @Text1 = Query from CNF_CostQuery_SYS Where eeTableKeysID = @eeTableKeysID and DependencyID = 0 and NYFlag = @NYFlag and FunctionID = 2
			END
		/** 2/28/2003 START**/
		Else If @eeTableKeysID IN (15,16,17,18,19,20,21,22,23) -- The eeTableKeysiD will always be 15 and DependencyID will always be 2
			BEGIN
				Select @Text1 = Query from CNF_CostQuery_SYS Where eeTableKeysID = 15 and DependencyID = 2 and NYFlag = @NYFlag and FunctionID = 2
			END
		/** 2/28/2003 END**/
		Else
			/** 2/27/2003 START **/
			/** 2/28/2003 START **/
			Select @Text1 = Query from CNF_CostQuery_SYS Where eeTableKeysID = @eeTableKeysID and DependencyID = 0 and NYFlag = @NYFlag and FunctionID = 2
			/** 2/28/2003 END **/
			/** 2/27/2003 END**/
		Set @Text1 = replace(@Text1,"@EmployersID",ltrim(@EmployersID))
		Set @Text1 = replace(@Text1, "@CampDBName",ltrim(@CampDBName))
		Set @Text1 = replace(@Text1,"@ProductsID",ltrim(@ProductsID))
		Set @Text1 = replace(@Text1,"@KeyCombinationID",ltrim(@KeyCombinationID))
		Set @Text1 = replace(@Text1,"@eeTableKeysID",ltrim(@eeTableKeysID))
		Set @Text1 = replace(@Text1,"@HeadingValueName",ltrim(@HeadingValueName))		 
		If @HeadingCount = 1 
			set @FinalText = ltrim(@Text1)
		else
			set @FinalText = ltrim(@FinalText)+ ltrim(@Text1)

		Set @HeadingCount = @HeadingCount + 1

		if @OrderBySQL = ""
			Set @OrderBySQL = @OrderBySQL +' Order By  '+ltrim(@HeadingValueName)
		else
			Set @OrderBySQL = @OrderBySQL +' ,  '+ltrim(@HeadingValueName)


		Fetch Next from Csr_CostInfoSheet into @eeTableKeysID
	END		
	Close Csr_CostInfoSheet
	Deallocate Csr_CostInfoSheet
	
	Set @SQLConnect = ltrim(@SQLConnect) + ltrim(@FinalText)

	Set @SqlString1 = 'fvc.AnnualFactor,fvc.Premium,fvc.EmployeeCost,fvc.RatePer,fvc.Credits,
				Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVTableName)+' fvt INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVCTableName)+' fvct  ON fvc.FormulaValuesID = fvct.FormulaValuesID
				Where fvt.FormulaValuesID = fl.formulavaluesid) When 0 then 0 Else 1 End as NYFlag,
				(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = fvc.AuditlogonID)) as LastLogonName,fvc.DataChangeDate
				from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVTableName)+' fl , '+ltrim(@CampDBName)+'.dbo.'+ltrim(@FVCTableName)+' fvc  where fl.ProductsID =  '+ltrim(@ProductsID)+'
				 and fl.EmployersID = '+ltrim(@EmployersID)+' and fl.KeyCombinationID = '+ltrim(@KeyCombinationID)+' and fl.Formulavaluesid = fvc.Formulavaluesid and fvc.Employersid = fl.employersid  '

	Set @FinalSQL = ltrim(@SQLString) + ltrim(@SQLConnect) +ltrim(@SQLString1)+ltrim(@OrderBySQL)
	--print @FinalSQL
	Exec (@FinalSQL)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

