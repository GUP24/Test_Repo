SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersWaitingRuleDetails    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployersWaitingRuleDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployersWaitingRuleDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployersWaitingRuleDetails    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure stp_S_EmployersWaitingRuleDetails
	@ProductsID int,
	@eeEventsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/4/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a Employer WaitingRule

	Modification Date	:
	Modified By		:
	Description		:
**/
/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @TableName varchar(50)
Declare @ProductsTableName varchar(50)
BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0 
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName ='Products'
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

	Set @cmd = 'Select ewr.EmployerWaitingRuleID,ewr.eeEventID,ee.EmployersEventName,ewr.ProductID,
				p.ProductName,ewr.EmployersID,ewr.RangeClassIDFrom,
			(Select convert(varchar(50),ewr.RangeClassIDFrom)'+'+"-"+'+'ClassName from '+ltrim(@CampDBName)+'.dbo.Classes 
			Where eeClassID = ewr.RangeClassIDFrom and EmployersID = ewr.EmployersID) as RangeClassFromName,
			ewr.RangeClassIDTo,
			(Select convert(varchar(50),ewr.RangeClassIDTo)'+'+"-"+'+'ClassName from '+ltrim(@CampDBName)+'.dbo.Classes 
			Where eeClassID = ewr.RangeClassIDTo and EmployersID = ewr.EmployersID) as RangeClassToName,
			ewr.EffectiveWaitingRuleID,
			(Select Name from '+ltrim(@CampDBName)+'.dbo.eeWaitingRules 
			Where eeWaitingRulesID = ewr.EffectiveWaitingRuleID) as EffectiveWaitingRuleName,
			ewr.TerminateFlag,ewr.TerminateWaitingRuleID,
			(Select Name from '+ltrim(@CampDBName)+'.dbo.eeWaitingRules
			Where eeWaitingRulesID = ewr.TerminateWaitingRuleID) as TerminateWaitingRuleName,
			ewr.EmployerKey,ewr.AuditLogonID,IsSelected = 1,ewr.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = ewr.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ewr 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p
			ON ewr.ProductID = p.ProductsID and ewr.EmployersID = p.EmployersID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee
			ON ewr.eeEventID = ee.eeEventsID and ewr.EmployersID = ee.EmployersID
			Where ewr.ProductID = '+ltrim(@ProductsID)+' and ewr.eeEventID = '+ltrim(@eeEventsID)+'
			Order By ewr.DataChangeDate DESC'
	--print @cmd		
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

