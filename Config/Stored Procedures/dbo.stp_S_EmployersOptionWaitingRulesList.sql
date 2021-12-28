SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_S_EmployersOptionWaitingRulesList
	@EmployersID int,
	@NYFlag tinyint,
	@CNFServerInfoID int,
	@TypeFlag tinyint
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/01/2009
	Created By		: Subhash
	Description		: This Procedure returns a list of Option Waiting Rules defined for the Product and Event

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
Declare @OptionsTableName varchar(50)
Declare @EmpOptWRTableName varchar(50)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	If @NYFlag = 0
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
			Set @EmpOptWRTableName = 'EmployersOptionWaitingRule'
		END
	Else If @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearEmployersWaitingRule'
			Set @ProductsTableName = 'NextYearProducts'
			Set @OptionsTableName = 'NextYearOptions'
			Set @EmpOptWRTableName = 'NextYearEmployersOptionWaitingRule'
		END
	Else
		BEGIN
			Set @TableName = 'EmployersWaitingRule'
			Set @ProductsTableName = 'Products'
			Set @OptionsTableName = 'Options'
			Set @EmpOptWRTableName = 'EmployersOptionWaitingRule'
		END

	if (@TypeFlag = 1) -- return existing rule details
		Set @cmd = 'Select Distinct ewr.eeEventID,ee.EmployersEventName,ewr.ProductID,p.ProductName, eow.OptionsID, o.OptionName,  eow.EmployersOptionWaitingRuleID as EmployerWaitingRuleID, 
				(Select UseClassFlag from '+ltrim(@CampDBName)+'.dbo.eeEvents Where eeEventsID = ewr.eeEventID) as UseClassFlag
				from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ewr
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON ewr.ProductID = p.ProductsID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON ewr.eeEventID = ee.eeEventsID and ee.EmployersID = ewr.EmployersID
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@EmpOptWRTableName)+' eow ON eow.EmployerWaitingRuleID = ewr.EmployerWaitingRuleID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o ON eow.OptionsID = o.OptionsID 
				Where ewr.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName,ee.EmployersEventName, o.OptionName '
	else -- return new rules those can be configured
		Set @cmd = 'Select Distinct ewr.eeEventID,ee.EmployersEventName,ewr.ProductID,p.ProductName, o.OptionsID, o.OptionName,  eow.EmployersOptionWaitingRuleID as EmployerWaitingRuleID, 
				(Select UseClassFlag from '+ltrim(@CampDBName)+'.dbo.eeEvents Where eeEventsID = ewr.eeEventID) as UseClassFlag
				from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' ewr
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON ewr.ProductID = p.ProductsID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee ON ewr.eeEventID = ee.eeEventsID and ee.EmployersID = ewr.EmployersID
					INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@OptionsTableName)+' o ON p.ProductsID = o.ProductsID 				
					LEFT JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@EmpOptWRTableName)+' eow ON eow.EmployerWaitingRuleID = ewr.EmployerWaitingRuleID and eow.OptionsID = o.OptionsID
				Where ewr.EmployersID = '+ltrim(@EmployersID)+' 
					and eow.EmployersOptionWaitingRuleID is NULL  
				Order By p.ProductName,ee.EmployersEventName, o.OptionName '
--	print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

