SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_EmployersWaitingRuleDetails    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure stage.stp_S_EmployersOptionWaitingRuleDetails
	@eeEventsID int,
	@OptionsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/1/2009
	Created By		: Subhash
	Description		: This Procedure returns the details of a Employers Option Waiting Rule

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
Declare @EmpOptionWRTableName varchar(50)
Declare @OptionsTableName varchar(50)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0 
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName ='Products'
			Set @OptionsTableName = 'Options'
			Set @EmpOptionWRTableName = 'EmployersOptionWaitingRule'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearEmployersWaitingRule'
			Set @ProductsTableName = 'NextYearProducts'
			Set @OptionsTableName = 'NextYearOptions'
			Set @EmpOptionWRTableName = 'NextYearEmployersOptionWaitingRule'
		END
	Else 
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
			Set @EmpOptionWRTableName = 'EmployersOptionWaitingRule'
		END

	Set @cmd = 'Select eow.EmployersOptionWaitingRuleID as EmployerWaitingRuleID,ewr.eeEventID,ee.EmployersEventName,ewr.ProductID,
				p.ProductName,eow.EmployersID,eow.RangeClassIDFrom,
			(Select convert(varchar(50),eow.RangeClassIDFrom)'+'+"-"+'+'ClassName from '+ltrim(@CampDBName)+'.dbo.Classes 
			Where eeClassID = eow.RangeClassIDFrom and EmployersID = eow.EmployersID) as RangeClassFromName,
			eow.RangeClassIDTo,
			(Select convert(varchar(50),eow.RangeClassIDTo)'+'+"-"+'+'ClassName from '+ltrim(@CampDBName)+'.dbo.Classes 
			Where eeClassID = eow.RangeClassIDTo and EmployersID = eow.EmployersID) as RangeClassToName,
			eow.EffectiveWaitingRuleID,  
			(Select Name from '+ltrim(@CampDBName)+'.dbo.eeWaitingRules 
			Where eeWaitingRulesID = eow.EffectiveWaitingRuleID) as EffectiveWaitingRuleName,
			eow.OptionsID, o.OptionName, eow.EmployerKey,eow.AuditLogonID,IsSelected = 1,eow.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
			where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
			where CNFLogonID = eow.AuditlogonID)) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@EmpOptionWRTableName)+' eow 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ewr ON ewr.EmployerWaitingRuleID = eow.EmployerWaitingRuleID 
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON ewr.ProductID = p.ProductsID and ewr.EmployersID = p.EmployersID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON ewr.eeEventID = ee.eeEventsID and ewr.EmployersID = ee.EmployersID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o ON eow.OptionsID = o.OptionsID
			Where eow.OptionsID = '+ltrim(@OptionsID) + '
					and ewr.eeEventID='+ltrim(@eeEventsID)
			
--	print @cmd		
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

