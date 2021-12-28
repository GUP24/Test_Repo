SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_KeyCombinationList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_KeyCombinationList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_KeyCombinationList]
GO
/****** Object:  Stored Procedure dbo.stp_S_KeyCombinationList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_KeyCombinationList
	@CNFServerInfoID int,
	@ProductTypeID int  = NULL,
	@ProductsID int = 0,
	@NYFlag tinyint = 0
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/25/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the KeyCombinations defined in the System for an Employer. 

	Modification Date	: 11/21/2002
	Modified By		: Yogesh P
	Description		: This procedure will return the KeyCombination based on the Product Type.
	
	Modification Date	:  3/7/2002
	Modified By		: Yogesh P
	Description		: Changed to filter the OptionsLevels for the other than 11 product types
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3500)
Declare @WhereClause varchar(1000)
Declare @ProductsTableName varchar(50)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	/** 3/7/2003 START**/
	If (@ProductTypeID is NULL) or @ProductTypeID = 0
		Set @WhereClause =  ' '
	Else if @ProductTypeID in (2,4)
		Set @WhereClause = ' and  c.KeyCombinationID NOT IN ( Select Distinct KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.KeyCombination
			Where eeTableKeysID in (15,16,17,18,19,20,21,22,23)) '
	Else If @ProductTypeID in (1,3,5,6,7,8,9,10)
		Set @WhereClause = ' AND kc.eeTableKeysID !=  4 and  c.KeyCombinationID NOT IN ( Select Distinct KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.KeyCombination
			Where eeTableKeysID in (15,16,17,18,19,20,21,22,23))'
	/** 3/7/2003 END **/
	/** 2/28/2003 START **/
	Else If @ProductTypeID = 11
		BEGIN
			Set @WhereClause  = ' and  c.KeyCombinationID in ( Select Distinct KeyCombinationID from '+ltrim(@CampDBName)+'.dbo.KeyCombination
			Where eeTableKeysID in (15,16,17,18,19,20,21,22,23)) '
			
			If @NYFlag = 0
				Set @ProductsTableName = 'Products'
			Else If @NYFlag = 1
				Set @ProductsTableName = 'NextYearProducts'
			
			Set @WhereClause = @WhereClause + ' and ((Select convert(int,GeneralPurposeString) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' Where
			ProductsID = '+ltrim(@ProductsID)+') >= (Select count(*) from '+ltrim(@CampDBName)+'.dbo.KeyCombination Where KeyCombinationID  = c.KeyCombinationID and
			eeTableKeysID >= 15 and eeTableKeysID <= 23)) '
		END
	/** 2/28/2003 END**/
	Set @cmd = 'Select c.KeyCombinationID,kc.eeTableKeysID,eeTK.ColumnName,kc.DataChangeDate,
	(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
	where CNFLogonID = kc.AuditlogonID)) as LastLogonName,Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.KeyCombination 
	Where DataChangeDate = (Select Distinct max(DataChangeDate) from  '+ltrim(@CampDBName)+'.dbo.KeyCombination ) and 
	KeyCombinationID = c.KeyCombinationID and eeTableKeysID = kc.eeTableKeysID) When 0 then 0 else 1 end as "IsLastLogon"  
	from '+ltrim(@CampDBName)+'.dbo.Combination c,'+ltrim(@CampDBName)+'.dbo.KeyCombination kc, '+ltrim(@CampDBName)+'.dbo.eeTableKeys eeTK 
	where c.KeyCombinationID = kc.KeyCombinationID and eeTK.eeTableKeysID = kc.eeTableKeysID '  + ltrim(@WhereClause) + '  Order by c.KeyCombinationID,eeTK.KeyProcessOrder'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_KeyCombinationList  to configuser
GO
 
