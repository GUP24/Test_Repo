SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_BenefitCostDropDowns    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_BenefitCostDropDowns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_BenefitCostDropDowns]
GO
/****** Object:  Stored Procedure dbo.stp_S_BenefitCostDropDowns    Script Date: 05/01/2002 3:08:16 PM ******/
CREATE Procedure dbo.stp_S_BenefitCostDropDowns
	@EmployersID int,
	@ProductsID int,
	@KeyCombinationID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int,
	@eeTableKeysID int =NULL
	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By			: Yogesh P
	Description			: This Procedure returns the drops downs that are used in the configuration of Costs

	Modification Date	: 2/27/2003
	Modified By		: Yogesh
	Description		: The Procedure has been modified for the Product Type 11 DropDowns
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @ProductsID int
Declare @KeyCombinationID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @ProductsID = 8
Set @KeyCombinationID = 3
Set @NYFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)
Declare @cmd1 nvarchar(500)
Declare @paramdef  nvarchar(100)
Declare @FinalSQL varchar(8000)
Declare @Text varchar(5000)
/** 2/28/2003 START**/ Declare @CNFTableKeysID int /** 2/28/2003 END**/
Declare @DepID int

Set @Text = ""
Set @FinalSQL  = ""
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @eeTableKeysID is NULL
		Set @FinalSQL  = 'Select kc.eeTableKeysID as MainID,ID = NULL,eetk.ColumnName as IDName,
					(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormula 
					Where ProductsID = '+ltrim(@ProductsID)+' and KeyCombinationID = '+ltrim(@KeyCombinationID)+') as NYFlag
				from '+ltrim(@CampDBName)+'.dbo.KeyCombination kc INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeTableKeys eetk ON
						kc.eeTableKeysID =eetk.eeTableKeysID Where kc.KeyCombinationID = '+ltrim(@KeyCombinationID)+' Order By eetk.KeyProcessOrder'
	Else If @eeTableKeysID is NOT NULL
		BEGIN
			Set @cmd =""
			Set @paramdef = ""
			Set @cmd1 = ""
			Set @DepID = NULL
			/** 2/28/2003 START**/
			Set @CNFTableKeysID = @eeTableKeysID
			/** 2/28/2003 END**/
			If @eeTableKeysID = 2
				BEGIN
					Set @cmd = 'Select @DepID = eeTableKeysID from '+ltrim(@CampDBName)+'.dbo.KeyCombination Where KeyCombinationID = '+ltrim(@KeyCombinationID)+'
								 and eeTableKeysID = 3'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Set @paramdef = N' @DepID int Output'
					Exec sp_executesql @cmd1,@paramdef,@DepID  Output
				END
			Else If @eeTableKeysID = 6
				BEGIN
					Set @cmd = 'Select @DepID = eeTableKeysID from '+ltrim(@CampDBName)+'.dbo.KeyCombination Where KeyCombinationID = '+ltrim(@KeyCombinationID)+'
								 and eeTableKeysID = 2'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Set @paramdef = N' @DepID int Output'
					Exec sp_executesql @cmd1,@paramdef,@DepID  Output
				END
			Else If @eeTableKeysID = 4
				BEGIN
					Set @cmd = 'Select @DepID = eeTableKeysID from '+ltrim(@CampDBName)+'.dbo.KeyCombination Where KeyCombinationID = '+ltrim(@KeyCombinationID)+'
								 and eeTableKeysID = 2'
					Set @cmd1 = N''+ltrim(@cmd)+''
					Set @paramdef = N' @DepID int Output'
					Exec sp_executesql @cmd1,@paramdef,@DepID  Output
				END
			/**  2/27/2003 START **/
			Else If @eeTableKeysID in (15,16,17,18,19,20,21,22,23)
				BEGIN
					/** 2/28/2003 START**/ 
					Set @CNFTableKeysID = 15
					/** 2/28/2003 END**/ 
					Set @DepID = 2
				END
			/** 2/27/2003 END **/
			
			Select @Text = Query from CNF_CostQuery_SYS Where eeTableKeysID = /** 2/28/2003 START**/ @CNFTableKeysID /** 2/28/2003 END**/ and DependencyID = isnull(@DepID,0) and
							NYFlag = @NYFlag  and FunctionID = 1


			If @Text is NOT NULL
				BEGIN
					Set @Text = replace(@Text,"@EmployersID",ltrim(@EmployersID))
					Set @Text = replace(@Text, "@CampDBName",ltrim(@CampDBName))
					Set @Text = replace(@Text,"@ProductsID",ltrim(@ProductsID))
					/** 2/28/2003 START**/
					Set @Text = replace(@Text,"@eeTableKeysID",ltrim(@eeTableKeysID))
					/** 2/28/2003 END**/
					Set @FinalSQL = @FinalSQL + @Text

				END
		END
	
		If  Not ((@FinalSQL is NULL) OR (@FinalSQL  = ""))
			Exec (@FinalSQL)
		SET NOCOUNT OFF
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

