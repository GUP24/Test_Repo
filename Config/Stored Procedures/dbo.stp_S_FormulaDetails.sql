SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_FormulaDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_FormulaDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_FormulaDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_FormulaDetails    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_FormulaDetails
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/26/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a Formula.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @ProductsID int
Declare @NYFLag tinyint 
Declare @CNFServerInfoID int

SET @ProductsID = 109
Set @NYFlag = 0
Set @CNFServerInfoID=  1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		BEGIN
			Set @TableName = 'Formula'
			Set @ProductsTableName = 'Products'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearFormula'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else If @NYFlag = 2
		BEGIN
			Set @TableName = 'Formula'
			Set @ProductsTableName = 'Products'
		END

	Set @cmd = 'Select f.ProductsID,p.ProductName,p.eeProductTypeID,kc.KeyCombinationID,kc.eeTableKeysID,eeTK.ColumnName,
			f.EmployerKey,f.DataChangeDate,f.AuditLogonID,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where 
			CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon where CNFLogonID = f.AuditlogonID)) as LastLogonName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearFormula Where ProductsID = f.ProductsID) as NYFlag
			    from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  f  
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+'  p ON f.ProductsID = p.ProductsID
			INNER JOIN  ('+ltrim(@CampDBName)+'.dbo.KeyCombination kc INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeTableKeys eeTK 
					ON kc.eeTableKeysID = eeTK.eeTableKeysID) ON kc.KeyCombinationID = f.KeyCombinationID
			    where f.ProductsID = '+ltrim(@ProductsID)+' Order by eetk.KeyProcessOrder'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
