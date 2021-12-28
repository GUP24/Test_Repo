SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersWaitingRulesList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersWaitingRulesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersWaitingRulesList]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersWaitingRulesList    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stp_S_EmployersWaitingRulesList
	@EmployersID int,
	@NYFlag tinyint,
	@CNFServerInfoID int
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/30/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Waiting Rules defined for the Product and Event

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1700)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName = 'Products'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearEmployersWaitingRule'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName = 'Products'
		END
	Set @cmd = 'Select Distinct ewr.eeEventID,ee.EmployersEventName,ewr.ProductID,p.ProductName,
			(Select UseClassFlag from '+ltrim(@CampDBName)+'.dbo.eeEvents Where eeEventsID = ewr.eeEventID) as UseClassFlag
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ewr
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON ewr.ProductID = p.ProductsID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON ewr.eeEventID = ee.eeEventsID and
				ee.EmployersID = ewr.EmployersID
			Where ewr.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName,ee.EmployersEventName '
--	print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

