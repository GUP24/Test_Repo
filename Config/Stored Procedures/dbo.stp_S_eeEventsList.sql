SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure stage.stp_S_eeEventsList
	@ParamID int = 0,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 3/21/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of System Defined Events List

	Modification Date	: 4/23/2004 
	Modified By		: yogesh
	Description		: all events available for configuration
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @WhereClause varchar(100)
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	Set @cmd = 'Select ee.eeEventsID, ee.EventName,ee.NavigationBarLabel,EventDefinitionFlag,EventRelationFlag,
			Case EventDefinitionFlag When 1 then "Family Event" When 2 then "Company Event" 
			When 3 then "System Event" When 4 then "Automatic Event" Else "General Event" End as EventDefinitionText,
			Case EventRelationFlag When 2 then "For Manager" When 1 then "For Person" Else "General" End as EventRelationText,
			ee.SupportFutureDatesFlag, ee.SupportGracePeriodRule  
			from '+ltrim(@CampDBName)+'.dbo.eeEvents ee Where ee.EventDefinitionFlag  !=  0  Order by ee.EventName'
	--PRINT @CMD
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

