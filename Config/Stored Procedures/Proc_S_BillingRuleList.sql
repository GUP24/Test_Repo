SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_BillingRuleList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_BillingRuleList]
GO

Create Procedure stp_S_BillingRuleList
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/16/2003
	Created By		: Yogesh
	Description		: This Procedure returns a list of billing rules defined for the client

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = ' Select BillingRuleID,BillingRuleName,
		Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.BillingRuleValue Where BillingRuleID = br.BillingRuleID and 
			(FromDay  = 1 OR ToDay = 31)) When 0 then 0 Else
			 Case (Select sum(toDay - FromDay) +  count(*) from '+ltrim(@CampDBName)+'.dbo.BillingRuleValue Where
			BillingRuleID = br.BillingRuleID) When 31 then 1 Else 0  End End as BillingRuleCount
		from '+ltrim(@CampDBName)+'.dbo.BillingRule br Order By BillingRuleName '
	
	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_BillingRuleList to configuser
GO
